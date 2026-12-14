#!/usr/bin/env bash
# =============================================================================
# MediBook-24 — Phase 1 smoke test
#
# Checks all five /health endpoints, creates the three test patients through
# the API, browses doctors and slots, checks billing, books and cancels an
# appointment, logs a notification, and verifies standard error responses.
#
# Usage:
#   ./scripts/smoke-test.sh
#   TEST_503=1 ./scripts/smoke-test.sh   # stop Patient Service first
#
# The script is intentionally non-destructive apart from creating the three
# documented test patients and one appointment that it cancels at the end.
# =============================================================================

set -uo pipefail

APPOINTMENT_URL="${APPOINTMENT_URL:-http://localhost:5001}"
DOCTOR_URL="${DOCTOR_URL:-http://localhost:5002}"
BILLING_URL="${BILLING_URL:-http://localhost:5003}"
PATIENT_URL="${PATIENT_URL:-http://localhost:5004}"
NOTIFICATION_URL="${NOTIFICATION_URL:-http://localhost:5005}"
WEB_APP_URL="${WEB_APP_URL:-http://localhost:8080/medibook/}"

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
SLOT_ID=""
for candidate in $(printf '%s' "$HTTP_BODY" | jq -r '.[].doctor_id' 2>/dev/null); do
    http GET "$DOCTOR_URL/api/doctors/$candidate/slots"
    if [ "$HTTP_STATUS" = "200" ]; then
        candidate_slot="$(json '.[0].slot_id // empty')"
        if [ -n "$candidate_slot" ]; then
            DOCTOR_ID="$candidate"
            SLOT_ID="$candidate_slot"
            break
        fi
    fi
done

if [ -n "$DOCTOR_ID" ] && [ -n "$SLOT_ID" ]; then
    pass "Found available slot $SLOT_ID for doctor $DOCTOR_ID"
else
    fail "No available slot found — load database/sample_data.sql"
fi

# ---------------------------------------------------------------------------
section "3. Test patients (created through the API, never SQL)"
# ---------------------------------------------------------------------------
PATIENT_ID=""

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
section "4. Billing"
# ---------------------------------------------------------------------------
http GET "$BILLING_URL/api/billing/plans/BASIC"
expect_status 200 "Get BASIC insurance plan"
COVERAGE="$(json '.coverage_percent')"
if [ "$COVERAGE" = "50.00" ]; then
    pass "BASIC coverage is 50.00%"
else
    fail "BASIC coverage expected 50.00, got ${COVERAGE:-unknown}"
fi

if [ -n "$PATIENT_ID" ] && [ -n "$DOCTOR_ID" ]; then
    http POST "$BILLING_URL/api/billing/quote" \
        "$(jq -n --argjson p "$PATIENT_ID" --argjson d "$DOCTOR_ID" \
            '{patient_id:$p,doctor_id:$d}')"
    expect_status 200 "Billing quote"
    BOOKING_FEE="$(json '.booking_fee')"
    if [ "$BOOKING_FEE" = "44.00" ]; then
        pass "Booking fee is 44.00 for T = 24"
    else
        fail "Booking fee expected 44.00, got ${BOOKING_FEE:-unknown}"
    fi
fi

# ---------------------------------------------------------------------------
section "5. Appointment booking, invoice, notification, cancellation"
# ---------------------------------------------------------------------------
APPOINTMENT_ID=""
if [ -n "$PATIENT_ID" ] && [ -n "$DOCTOR_ID" ] && [ -n "$SLOT_ID" ]; then
    http POST "$APPOINTMENT_URL/api/appointments/book" \
        "$(jq -n --argjson p "$PATIENT_ID" --argjson d "$DOCTOR_ID" \
            --argjson s "$SLOT_ID" \
            '{patient_id:$p,doctor_id:$d,slot_id:$s,reason:"Phase 1 smoke test"}')"
    if expect_status 201 "Book appointment"; then
        APPOINTMENT_ID="$(json '.appointment_id')"
        STATUS="$(json '.status')"
        FEE="$(json '.invoice.booking_fee')"
        NOTIFICATION="$(json '.notification')"
        pass "appointment_id=$APPOINTMENT_ID status=$STATUS invoice_fee=$FEE notification=$NOTIFICATION"

        http GET "$APPOINTMENT_URL/api/appointments/$APPOINTMENT_ID"
        expect_status 200 "Get appointment"

        http POST "$NOTIFICATION_URL/api/notifications/send" \
            "$(jq -n --argjson a "$APPOINTMENT_ID" --argjson p "$PATIENT_ID" \
                '{appointment_id:$a,patient_id:$p,type:"CONFIRMED",channel:"EMAIL",message:"MediBook-24 smoke test"}')"
        expect_status 201 "Send notification"

        http GET "$NOTIFICATION_URL/api/notifications/appointment/$APPOINTMENT_ID"
        expect_status 200 "List notifications for appointment"
        COUNT="$(json 'length')"
        if [ "${COUNT:-0}" -ge 1 ] 2>/dev/null; then
            pass "Notification log contains $COUNT entr(y/ies)"
        else
            fail "Notification log is empty"
        fi

        http POST "$APPOINTMENT_URL/api/appointments/book" \
            "$(jq -n --argjson p "$PATIENT_ID" --argjson d "$DOCTOR_ID" \
                --argjson s "$SLOT_ID" \
                '{patient_id:$p,doctor_id:$d,slot_id:$s,reason:"duplicate"}')"
        expect_status 409 "Duplicate booking is rejected"

        http PUT "$APPOINTMENT_URL/api/appointments/$APPOINTMENT_ID/cancel"
        expect_status 200 "Cancel appointment"

        http PUT "$APPOINTMENT_URL/api/appointments/$APPOINTMENT_ID/cancel"
        expect_status 409 "Second cancellation is rejected"
    fi
else
    fail "Skipping booking test because patient/doctor/slot is missing"
fi

# ---------------------------------------------------------------------------
section "6. Standard error responses"
# ---------------------------------------------------------------------------
http POST "$PATIENT_URL/api/patients/register" \
    '{"email":"bad@example.com","phone":"01012345678","password":"secret123"}'
expect_status 400 "400 missing registration name"
if [ "$(json '.error.code')" = "VALIDATION_ERROR" ]; then
    pass "400 uses standard error envelope"
else
    fail "400 body is not the standard error envelope"
fi

http GET "$DOCTOR_URL/api/doctors/999999"
expect_status 404 "404 unknown doctor"
if [ "$(json '.error.code')" = "NOT_FOUND" ]; then
    pass "404 uses standard error envelope"
else
    fail "404 body is not the standard error envelope"
fi

http POST "$PATIENT_URL/api/patients/register" \
    '{"name":"Noura Duplicate","email":"noura@example.com","phone":"01012345678","password":"secret123"}'
expect_status 409 "409 duplicate email"
if [ "$(json '.error.code')" = "EMAIL_EXISTS" ]; then
    pass "409 uses standard error envelope"
else
    fail "409 body is not the standard error envelope"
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
    printf '  SKIP  503 example (set TEST_503=1 after stopping Patient Service)\n'
fi

# ---------------------------------------------------------------------------
section "7. Optional web app check"
# ---------------------------------------------------------------------------
if curl -fsS --max-time 5 "$WEB_APP_URL" >/dev/null 2>&1; then
    pass "Tomcat web app responds at $WEB_APP_URL"
else
    printf '  SKIP  web app not reachable at %s\n' "$WEB_APP_URL"
fi

# ---------------------------------------------------------------------------
printf '\n=============================================\n'
printf ' Result: %d passed, %d failed\n' "$PASS" "$FAIL"
printf '=============================================\n'
[ "$FAIL" -eq 0 ]
