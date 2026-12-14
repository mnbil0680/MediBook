#!/usr/bin/env bash
# =============================================================================
# MediBook-24 — Phase 2 + 3 smoke test
#
# Checks all five /health endpoints, creates the three test patients through
# the API, verifies numeric money and the Phase 2 billing rule, books an
# appointment (after proving a missing reason is rejected), lists it through
# both Appointment and Patient, exercises the reschedule and completion flows,
# cancels a second appointment, and checks the new JSP pages.
#
# Usage:
#   ./scripts/smoke-test.sh
#   TEST_503=1 ./scripts/smoke-test.sh   # stop Patient Service first
#
# The script is non-destructive apart from creating the three documented test
# patients, one completed appointment, and one cancelled appointment per run.
# =============================================================================

set -uo pipefail

APPOINTMENT_URL="${APPOINTMENT_URL:-http://localhost:5001}"
DOCTOR_URL="${DOCTOR_URL:-http://localhost:5002}"
BILLING_URL="${BILLING_URL:-http://localhost:5003}"
PATIENT_URL="${PATIENT_URL:-http://localhost:5004}"
NOTIFICATION_URL="${NOTIFICATION_URL:-http://localhost:5005}"
WEB_APP_URL="${WEB_APP_URL:-http://localhost:8080/medibook/}"
WEB_BASE="${WEB_APP_URL%/}"

PASSWORD="${TEST_PASSWORD:-secret123}"
TMP_DIR="${TMPDIR:-/tmp}/medibook-smoke.$$"
mkdir -p "$TMP_DIR"
trap 'rm -rf "$TMP_DIR"' EXIT

PASS=0
FAIL=0
HTTP_STATUS=""
HTTP_BODY=""

pass() { PASS=$((PASS + 1)); printf '  PASS  %s\n' "$*"; }
fail() { FAIL=$((FAIL + 1)); printf '  FAIL  %s\n' "$*" >&2; }
skip() { printf '  SKIP  %s\n' "$*"; }
section() { printf '\n== %s ==\n' "$*"; }

http() {
    local method="$1" url="$2" data="${3-}"
    local body_file="$TMP_DIR/body"

    if [ -n "$data" ]; then
        HTTP_STATUS="$(curl -sS -o "$body_file" -w '%{http_code}' \
            -X "$method" -H 'Content-Type: application/json' \
            --max-time 10 -d "$data" "$url" 2>"$TMP_DIR/curl.err")" || true
    else
        HTTP_STATUS="$(curl -sS -o "$body_file" -w '%{http_code}' \
            -X "$method" --max-time 10 "$url" 2>"$TMP_DIR/curl.err")" || true
    fi

    HTTP_BODY="$(cat "$body_file" 2>/dev/null || true)"
}

expect_status() {
    local expected="$1" label="$2"
    if [ "$HTTP_STATUS" = "$expected" ]; then
        pass "$label (HTTP $HTTP_STATUS)"
        return 0
    fi
    fail "$label — expected HTTP $expected, got $HTTP_STATUS"
    [ -n "$HTTP_BODY" ] && printf '        body: %s\n' "$HTTP_BODY" >&2
    return 1
}

json() { printf '%s' "$HTTP_BODY" | jq -r "$1" 2>/dev/null; }

# Succeeds only when the response body satisfies the jq expression.
# Extra arguments are passed to jq before the filter (for example --argjson).
json_is() {
    printf '%s' "$HTTP_BODY" | jq -e "$@" >/dev/null 2>&1
}

# ---------------------------------------------------------------------------
section "1. Health endpoints"
# ---------------------------------------------------------------------------
check_health() {
    local name="$1" url="$2" expected_service="$3"
    http GET "$url/health"
    expect_status 200 "$name /health" || return
    local service status
    service="$(json '.service')"
    status="$(json '.status')"
    if [ "$service" = "$expected_service" ] && [ "$status" = "UP" ]; then
        pass "$name reports service=$service status=$status"
    else
        fail "$name payload mismatch: service=$service status=$status"
    fi
}

check_health "Appointment" "$APPOINTMENT_URL" "appointment"
check_health "Doctor" "$DOCTOR_URL" "doctor"
check_health "Billing" "$BILLING_URL" "billing"
check_health "Patient" "$PATIENT_URL" "patient"
check_health "Notification" "$NOTIFICATION_URL" "notification"

# ---------------------------------------------------------------------------
section "2. Doctor and slot data"
# ---------------------------------------------------------------------------
http GET "$DOCTOR_URL/api/doctors"
expect_status 200 "List doctors"
DOCTOR_COUNT="$(json 'length')"
if [ "${DOCTOR_COUNT:-0}" -ge 5 ] 2>/dev/null; then
    pass "Sample data has at least 5 doctors ($DOCTOR_COUNT)"
else
    fail "Expected at least 5 doctors, got ${DOCTOR_COUNT:-unknown}"
fi

DOCTOR_ID=""
DOCTOR_FEE=""
SLOT_ID=""
for candidate in $(printf '%s' "$HTTP_BODY" | jq -r '.[].doctor_id' 2>/dev/null); do
    http GET "$DOCTOR_URL/api/doctors/$candidate/slots"
    if [ "$HTTP_STATUS" = "200" ]; then
        candidate_slot="$(json '.[0].slot_id // empty')"
        if [ -n "$candidate_slot" ]; then
            DOCTOR_ID="$candidate"
            SLOT_ID="$candidate_slot"
            http GET "$DOCTOR_URL/api/doctors/$candidate"
            DOCTOR_FEE="$(json '.consultation_fee // empty')"
            break
        fi
    fi
done

if [ -n "$DOCTOR_ID" ] && [ -n "$SLOT_ID" ]; then
    pass "Found available slot $SLOT_ID for doctor $DOCTOR_ID (fee $DOCTOR_FEE)"
else
    fail "No available slot found — load database/sample_data.sql"
fi

# ---------------------------------------------------------------------------
section "3. Test patients (created through the API, never SQL)"
# ---------------------------------------------------------------------------
PATIENT_ID=""
SELF_PAY_ID=""
BASIC_ID=""
GOLD_ID=""

ensure_patient() {
    local label="$1" name="$2" email="$3" plan="$4"
    local payload
    payload="$(jq -n \
        --arg name "$name" --arg email "$email" --arg phone "01012345678" \
        --arg password "$PASSWORD" --arg plan "$plan" \
        '{name:$name,email:$email,phone:$phone,password:$password}
         + (if $plan != "" then {insurance_plan_code:$plan} else {} end)')"

    http POST "$PATIENT_URL/api/patients/register" "$payload"
    if [ "$HTTP_STATUS" = "201" ]; then
        pass "Registered $label patient"
    elif [ "$HTTP_STATUS" = "409" ]; then
        pass "$label patient already registered (409)"
    else
        fail "Could not register $label patient (HTTP $HTTP_STATUS)"
        return 1
    fi

    http POST "$PATIENT_URL/api/patients/login" \
        "$(jq -n --arg email "$email" --arg password "$PASSWORD" \
            '{email:$email,password:$password}')"
    if ! expect_status 200 "Login $label patient"; then
        return 1
    fi
    local id
    id="$(json '.patient_id')"
    if [ -n "$id" ] && [ "$id" != "null" ]; then
        PATIENT_ID="$id"
        case "$email" in
            noura@example.com) SELF_PAY_ID="$id" ;;
            omar@example.com) BASIC_ID="$id" ;;
            salma@example.com) GOLD_ID="$id" ;;
        esac
        pass "$label patient_id=$PATIENT_ID"
    else
        fail "Login for $label did not return patient_id"
        return 1
    fi
}

ensure_patient "self-pay" "Noura Self Pay" "noura@example.com" ""
ensure_patient "BASIC" "Omar Basic" "omar@example.com" "BASIC"
ensure_patient "GOLD" "Salma Gold" "salma@example.com" "GOLD"

# ---------------------------------------------------------------------------
section "4. Billing: numeric money and the Phase 2 formula"
# ---------------------------------------------------------------------------
http GET "$BILLING_URL/api/billing/plans/BASIC"
expect_status 200 "Get BASIC insurance plan"
COVERAGE="$(json '.coverage_percent')"
if json_is '.coverage_percent == 50 and (.coverage_percent | type) == "number"'; then
    pass "BASIC coverage is numeric 50% ($COVERAGE)"
else
    fail "BASIC coverage expected numeric 50, got ${COVERAGE:-unknown}"
fi

if [ -n "$SELF_PAY_ID" ] && [ -n "$DOCTOR_ID" ]; then
    http POST "$BILLING_URL/api/billing/quote" \
        "$(jq -n --argjson p "$SELF_PAY_ID" --argjson d "$DOCTOR_ID" \
            '{patient_id:$p,doctor_id:$d}')"
    expect_status 200 "Billing quote for self-pay patient"
    if json_is --argjson fee "${DOCTOR_FEE:-0}" \
        '.booking_fee == 44 and (.booking_fee | type) == "number"
         and (.total | type) == "number"
         and .loyalty_discount == 0 and .insurance_covered == 0
         and .total == ($fee + 44)'; then
        pass "Self-pay total = fee + 44, all money fields are JSON numbers"
    else
        fail "Self-pay quote formula/numeric check failed: $HTTP_BODY"
    fi
fi

if [ -n "$GOLD_ID" ] && [ -n "$DOCTOR_ID" ]; then
    http POST "$BILLING_URL/api/billing/quote" \
        "$(jq -n --argjson p "$GOLD_ID" --argjson d "$DOCTOR_ID" \
            '{patient_id:$p,doctor_id:$d}')"
    expect_status 200 "Billing quote for GOLD patient"
    if json_is '.booking_fee == 44 and (.booking_fee | type) == "number"
        and (.total | type) == "number"
        and (.insurance_covered | type) == "number"'; then
        pass "GOLD quote returns numeric booking_fee, insurance and total"
    else
        fail "GOLD quote numeric check failed: $HTTP_BODY"
    fi
fi

# ---------------------------------------------------------------------------
section "5. Booking: strict reason validation and confirmation payload"
# ---------------------------------------------------------------------------
APPOINTMENT_ID=""
APPOINTMENT_DATE=""
if [ -n "$PATIENT_ID" ] && [ -n "$DOCTOR_ID" ] && [ -n "$SLOT_ID" ]; then
    http POST "$APPOINTMENT_URL/api/appointments/book" \
        "$(jq -n --argjson p "$PATIENT_ID" --argjson d "$DOCTOR_ID" \
            --argjson s "$SLOT_ID" \
            '{patient_id:$p,doctor_id:$d,slot_id:$s}')"
    expect_status 400 "Missing reason is rejected"

    if json_is '.error.code == "VALIDATION_ERROR"'; then
        pass "Missing reason uses the standard error envelope"
    else
        fail "Missing reason body is not the standard error envelope"
    fi

    http POST "$APPOINTMENT_URL/api/appointments/book" \
        "$(jq -n --argjson p "$PATIENT_ID" --argjson d "$DOCTOR_ID" \
            --argjson s "$SLOT_ID" \
            '{patient_id:$p,doctor_id:$d,slot_id:$s,reason:"Phase 2/3 smoke test"}')"
    if expect_status 201 "Book appointment with reason"; then
        APPOINTMENT_ID="$(json '.appointment_id')"
        APPOINTMENT_DATE="$(json '.slot.slot_date // empty')"
        STATUS="$(json '.status')"
        FEE="$(json '.invoice.booking_fee')"
        NOTIFICATION="$(json '.notification')"
        pass "appointment_id=$APPOINTMENT_ID status=$STATUS invoice_fee=$FEE notification=$NOTIFICATION"
        if json_is '.invoice.booking_fee == 44
            and (.invoice.total | type) == "number"
            and .notification == "SENT"'; then
            pass "Booking response has numeric money and notification SENT"
        else
            fail "Booking response numeric/notification check failed"
        fi

        http GET "$APPOINTMENT_URL/api/appointments/$APPOINTMENT_ID"
        expect_status 200 "Get appointment"
    fi
else
    fail "Skipping booking test because patient/doctor/slot is missing"
fi

# ---------------------------------------------------------------------------
section "6. Appointment queries and Patient proxy"
# ---------------------------------------------------------------------------
if [ -n "$APPOINTMENT_ID" ]; then
    http GET "$APPOINTMENT_URL/api/appointments?patient_id=$PATIENT_ID"
    expect_status 200 "List appointments by patient_id"
    if json_is --arg a "$APPOINTMENT_ID" \
        'any(.appointment_id == ($a | tonumber))'; then
        pass "Patient query contains appointment $APPOINTMENT_ID"
    else
        fail "Patient query does not contain appointment $APPOINTMENT_ID"
    fi

    if [ -n "$APPOINTMENT_DATE" ]; then
        http GET "$APPOINTMENT_URL/api/appointments?doctor_id=$DOCTOR_ID&date=$APPOINTMENT_DATE"
        expect_status 200 "List appointments by doctor_id and date"
    fi

    http GET "$PATIENT_URL/api/patients/$PATIENT_ID/appointments"
    expect_status 200 "Patient Service appointment proxy"
    if json_is --arg a "$APPOINTMENT_ID" \
        'any(.appointment_id == ($a | tonumber))'; then
        pass "Patient proxy contains appointment $APPOINTMENT_ID"
    else
        fail "Patient proxy does not contain appointment $APPOINTMENT_ID"
    fi

    http GET "$APPOINTMENT_URL/api/appointments"
    expect_status 400 "Appointment list without a filter is rejected"
fi

# ---------------------------------------------------------------------------
section "7. Notifications: EMAIL + SMS fan-out and invoice"
# ---------------------------------------------------------------------------
if [ -n "$APPOINTMENT_ID" ]; then
    http POST "$NOTIFICATION_URL/api/notifications/send" \
        "$(jq -n --argjson a "$APPOINTMENT_ID" \
            '{appointment_id:$a,type:"CONFIRMED"}')"
    expect_status 201 "Send CONFIRMED notification"
    if json_is '.logged == 2'; then
        pass "Notification logged exactly one EMAIL and one SMS row"
    else
        fail "Notification did not return {\"logged\": 2}"
    fi

    http GET "$NOTIFICATION_URL/api/notifications/appointment/$APPOINTMENT_ID"
    expect_status 200 "List notifications for appointment"
    if json_is 'map(.channel) | index("EMAIL") != null and index("SMS") != null'; then
        pass "Notification log contains both EMAIL and SMS channels"
    else
        fail "Notification log does not contain both channels"
    fi

    http GET "$BILLING_URL/api/billing/invoices/$APPOINTMENT_ID"
    expect_status 200 "Get invoice using the spec path"
    if json_is '.total == .consultation_fee - .loyalty_discount - .insurance_covered + .booking_fee
        and (.total | type) == "number"'; then
        pass "Invoice total matches fee - loyalty - insurance + booking and is numeric"
    else
        fail "Invoice total formula/numeric check failed: $HTTP_BODY"
    fi
fi

# ---------------------------------------------------------------------------
section "8. F2 reschedule and F1 completion"
# ---------------------------------------------------------------------------
NEW_SLOT_ID=""
if [ -n "$APPOINTMENT_ID" ]; then
    http GET "$DOCTOR_URL/api/doctors/$DOCTOR_ID/slots"
    NEW_SLOT_ID="$(printf '%s' "$HTTP_BODY" | jq -r \
        --arg s "$SLOT_ID" 'map(select(.slot_id != ($s | tonumber))) | .[0].slot_id // empty' 2>/dev/null)"
    if [ -n "$NEW_SLOT_ID" ]; then
        http PUT "$APPOINTMENT_URL/api/appointments/$APPOINTMENT_ID/reschedule" \
            "$(jq -n --argjson s "$NEW_SLOT_ID" '{new_slot_id:$s}')"
        if expect_status 200 "Reschedule to another available slot"; then
            if json_is --arg s "$NEW_SLOT_ID" '.slot_id == ($s | tonumber)'; then
                pass "Appointment now uses new slot $NEW_SLOT_ID"
            else
                fail "Reschedule response has the wrong slot"
            fi
        fi

        http GET "$DOCTOR_URL/api/slots/$SLOT_ID"
        if json_is '.status == "AVAILABLE"'; then
            pass "Old slot $SLOT_ID was released"
        else
            fail "Old slot $SLOT_ID was not released"
        fi
    else
        skip "No second available slot for reschedule"
    fi

    http PUT "$APPOINTMENT_URL/api/appointments/$APPOINTMENT_ID/complete"
    if expect_status 200 "Complete appointment"; then
        if json_is '.status == "COMPLETED" and (.completed_visits | type) == "number"'; then
            pass "Completion returned COMPLETED and a numeric completed_visits"
        else
            fail "Completion payload is wrong: $HTTP_BODY"
        fi
    fi

    http PUT "$APPOINTMENT_URL/api/appointments/$APPOINTMENT_ID/complete"
    expect_status 409 "Completing twice is rejected"

    http PUT "$APPOINTMENT_URL/api/appointments/$APPOINTMENT_ID/cancel"
    expect_status 409 "Cancelling a completed appointment is rejected"
fi

# ---------------------------------------------------------------------------
section "9. Cancellation: release the slot and cancel the invoice"
# ---------------------------------------------------------------------------
CANCEL_ID=""
if [ -n "$PATIENT_ID" ] && [ -n "$DOCTOR_ID" ] && [ -n "$SLOT_ID" ]; then
    http POST "$APPOINTMENT_URL/api/appointments/book" \
        "$(jq -n --argjson p "$PATIENT_ID" --argjson d "$DOCTOR_ID" \
            --argjson s "$SLOT_ID" \
            '{patient_id:$p,doctor_id:$d,slot_id:$s,reason:"Cancel smoke test"}')"
    if expect_status 201 "Book appointment for cancellation"; then
        CANCEL_ID="$(json '.appointment_id')"

        http PUT "$APPOINTMENT_URL/api/appointments/$CANCEL_ID/cancel"
        expect_status 200 "Cancel appointment"

        http GET "$DOCTOR_URL/api/slots/$SLOT_ID"
        if json_is '.status == "AVAILABLE"'; then
            pass "Cancelled slot $SLOT_ID is AVAILABLE again"
        else
            fail "Cancelled slot $SLOT_ID was not released"
        fi

        http GET "$BILLING_URL/api/billing/invoices/$CANCEL_ID"
        if json_is '.status == "CANCELLED"'; then
            pass "Invoice for cancelled appointment is CANCELLED"
        else
            fail "Invoice was not cancelled"
        fi

        http PUT "$APPOINTMENT_URL/api/appointments/$CANCEL_ID/cancel"
        expect_status 409 "Second cancellation is rejected"
    fi
fi

# ---------------------------------------------------------------------------
section "10. Standard error responses"
# ---------------------------------------------------------------------------
http GET "$DOCTOR_URL/api/doctors/999999"
expect_status 404 "404 unknown doctor"
if [ "$(json '.error.code')" = "NOT_FOUND" ]; then
    pass "404 uses standard error envelope"
else
    fail "404 body is not the standard error envelope"
fi

http POST "$PATIENT_URL/api/patients/register" \
    '{"email":"bad@example.com","phone":"01012345678","password":"secret123"}'
expect_status 400 "400 missing registration name"
if [ "$(json '.error.code')" = "VALIDATION_ERROR" ]; then
    pass "400 uses standard error envelope"
else
    fail "400 body is not the standard error envelope"
fi

http POST "$PATIENT_URL/api/patients/register" \
    '{"name":"Noura Duplicate","email":"noura@example.com","phone":"01012345678","password":"secret123"}'
expect_status 409 "409 duplicate email"
if [ "$(json '.error.code')" = "EMAIL_EXISTS" ]; then
    pass "409 uses standard error envelope"
else
    fail "409 body is not the standard error envelope"
fi

if [ -n "$APPOINTMENT_ID" ]; then
    http POST "$NOTIFICATION_URL/api/notifications/send" \
        "$(jq -n --argjson a "$APPOINTMENT_ID" '{appointment_id:$a,type:"NOPE"}')"
    expect_status 400 "400 unsupported notification type"
fi

if [ "${TEST_503:-0}" = "1" ]; then
    if [ -n "$PATIENT_ID" ] && [ -n "$DOCTOR_ID" ]; then
        http POST "$BILLING_URL/api/billing/quote" \
            "$(jq -n --argjson p "$PATIENT_ID" --argjson d "$DOCTOR_ID" \
                '{patient_id:$p,doctor_id:$d}')"
        expect_status 503 "503 unavailable dependency (Patient Service stopped)"
        if [ "$(json '.error.code')" = "SERVICE_UNAVAILABLE" ]; then
            pass "503 uses standard error envelope"
        else
            fail "503 body is not the standard error envelope"
        fi
    fi
else
    skip "503 example (set TEST_503=1 after stopping Patient Service)"
fi

# ---------------------------------------------------------------------------
section "11. Web app: JSP pages through Servlets"
# ---------------------------------------------------------------------------
if curl -fsS --max-time 5 "$WEB_BASE/login.jsp" >/dev/null 2>&1; then
    pass "Tomcat web app responds at $WEB_BASE/"

    COOKIE_JAR="$TMP_DIR/cookies.txt"
    LOGIN_STATUS="$(curl -sS -o /dev/null -w '%{http_code}' \
        -c "$COOKIE_JAR" -b "$COOKIE_JAR" \
        -X POST "$WEB_BASE/login" \
        --data-urlencode 'email=salma@example.com' \
        --data-urlencode "password=$PASSWORD" \
        --max-time 10 || true)"
    if [ "$LOGIN_STATUS" = "302" ]; then
        pass "Web login redirects to the doctor list"
    else
        fail "Web login expected 302, got $LOGIN_STATUS"
    fi

    if [ -n "$DOCTOR_ID" ] && [ -n "$SLOT_ID" ]; then
        QUOTE_STATUS="$(curl -sS -o "$TMP_DIR/quote.html" -w '%{http_code}' \
            -b "$COOKIE_JAR" \
            "$WEB_BASE/quote?doctorId=$DOCTOR_ID&slotId=$SLOT_ID" \
            --max-time 10 || true)"
        if [ "$QUOTE_STATUS" = "200" ] && grep -q 'Total to pay' "$TMP_DIR/quote.html"; then
            pass "book.jsp quote page renders the price breakdown"
        else
            fail "book.jsp quote page did not render (HTTP $QUOTE_STATUS)"
        fi
    fi

    VISITS_STATUS="$(curl -sS -o /dev/null -w '%{http_code}' \
        -b "$COOKIE_JAR" "$WEB_BASE/my-appointments" --max-time 10 || true)"
    if [ "$VISITS_STATUS" = "200" ]; then
        pass "my-appointments.jsp renders for the signed-in patient"
    else
        fail "my-appointments.jsp expected 200, got $VISITS_STATUS"
    fi
else
    skip "web app not reachable at $WEB_BASE (build/deploy it to test JSP pages)"
fi

# ---------------------------------------------------------------------------
printf '\n=============================================\n'
printf ' Result: %d passed, %d failed\n' "$PASS" "$FAIL"
printf '=============================================\n'
[ "$FAIL" -eq 0 ]
