#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
IS434 SOA - MediBook project check
Team 24  |  Script ID: T24-6E23

Run it from any folder, while all 5 services, MySQL and Tomcat are running:
    python check_team_24.py

Uses only the Python standard library (no pip install needed).
"""
import json
import os
import random
import sys
import threading
import time
import urllib.error
import urllib.request
from decimal import Decimal, ROUND_HALF_UP

TEAM = 24
SCRIPT_ID = "T24-6E23"
CLINIC = "MediBook-%d" % TEAM
BOOKING_FEE = Decimal(20 + TEAM)
THRESHOLD = 3 + (TEAM % 3)

HOST = os.environ.get("MEDIBOOK_HOST", "localhost")
URL = {
    "appointment": "http://%s:5001" % HOST,
    "doctor": "http://%s:5002" % HOST,
    "billing": "http://%s:5003" % HOST,
    "patient": "http://%s:5004" % HOST,
    "notification": "http://%s:5005" % HOST,
}

FIRST = ["Laila", "Yara", "Mariam", "Hassan", "Habiba", "Tarek", "Adham", "Malak", "Rana", "Nour"]
LAST = ["Hassan", "Mahmoud", "Rizk", "Fathy", "Sabry", "Mansour", "Zaki", "Hamdy"]
REASONS = ["Tooth ache", "Back pain", "Fever", "Allergy", "Ear infection", "Follow-up visit"]

RUN = "%04x" % random.randint(0, 0xFFFF)
rnd = random.Random()

if os.name == "nt":
    os.system("")  # turn on colours in the Windows console
G, R, Y, B, X = "\033[92m", "\033[91m", "\033[93m", "\033[1m", "\033[0m"

results = []  # (section, name, ok, detail)
section = [""]


def head(title):
    section[0] = title
    print("\n" + B + "== " + title + " ==" + X)


def check(name, ok, detail=""):
    results.append((section[0], name, bool(ok), detail))
    tag = (G + "[PASS]" + X) if ok else (R + "[FAIL]" + X)
    print("  %s %s%s" % (tag, name, ("" if ok or not detail else "  -> " + detail)))
    return bool(ok)


def call(method, service, path, body=None, timeout=8):
    """Returns (status, json_or_None, raw_text). status 0 = could not connect."""
    data = None
    headers = {"Accept": "application/json"}
    if body is not None:
        data = json.dumps(body).encode("utf-8")
        headers["Content-Type"] = "application/json"
    req = urllib.request.Request(URL[service] + path, data=data, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            raw = r.read().decode("utf-8", "replace")
            status = r.status
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8", "replace")
        status = e.code
    except Exception as e:  # connection refused, timeout ...
        return 0, None, str(e)
    try:
        return status, json.loads(raw), raw
    except ValueError:
        return status, None, raw


def money(v):
    try:
        return Decimal(str(v)).quantize(Decimal("0.01"), ROUND_HALF_UP)
    except Exception:
        return None


def same(a, b):
    a, b = money(a), money(b)
    return a is not None and b is not None and abs(a - b) <= Decimal("0.01")


def err_code(js):
    try:
        return js["error"]["code"]
    except Exception:
        return None


def good_error(status, js, want_status, want_code):
    return status == want_status and err_code(js) == want_code and isinstance(js["error"].get("message"), str)


def short(status, js, raw):
    if status == 0:
        return "no connection"
    return "HTTP %s %s" % (status, (raw or "")[:120].replace("\n", " "))


def expected_quote(fee, plan, visits):
    fee = money(fee)
    disc = (fee * Decimal("0.10")).quantize(Decimal("0.01"), ROUND_HALF_UP) if visits >= THRESHOLD else Decimal("0.00")
    after = fee - disc
    ins = Decimal("0.00")
    if plan:
        ins = (after * money(plan["coverage_percent"]) / 100).quantize(Decimal("0.01"), ROUND_HALF_UP)
        ins = min(ins, money(plan["max_coverage"]))
    total = after - ins + BOOKING_FEE
    return {"loyalty_discount": disc, "insurance_covered": ins, "booking_fee": BOOKING_FEE, "total": total}


def compare_quote(label, js, exp):
    if not isinstance(js, dict):
        return check(label, False, "no JSON body")
    bad = [k for k in exp if not same(js.get(k), exp[k])]
    detail = ", ".join("%s: got %s, expected %s" % (k, js.get(k), exp[k]) for k in bad)
    return check(label, not bad, detail)


def new_patient(role, plan):
    fn, ln = rnd.choice(FIRST), rnd.choice(LAST)
    body = {
        "name": "%s %s" % (fn, ln),
        "email": "t%d.%s.%s@medibook-test.com" % (TEAM, role, RUN),
        "phone": "010" + "".join(str(rnd.randint(0, 9)) for _ in range(8)),
        "password": "Pass%s!" % RUN,
    }
    if plan:
        body["insurance_plan_code"] = plan
    return body


def main():
    print(B + "MediBook check - Team %d  (%s, booking fee %s EGP, loyalty threshold %d)" % (TEAM, CLINIC, BOOKING_FEE, THRESHOLD) + X)
    print("Script ID: %s   Run: %s   Time: %s" % (SCRIPT_ID, RUN, time.strftime("%Y-%m-%d %H:%M:%S")))

    # ------------------------------------------------------------------ 1
    head("1. Health checks")
    up = {}
    for name in URL:
        s, js, raw = call("GET", name, "/health")
        ok = s == 200 and isinstance(js, dict) and str(js.get("status", "")).upper() == "UP"
        up[name] = s != 0
        check("%s service /health (port %s)" % (name, URL[name].rsplit(":", 1)[1]), ok, short(s, js, raw))
    if not all(up.values()):
        print(Y + "\n  Some services are not running. Start them and run the script again." + X)

    # ------------------------------------------------------------------ 2
    head("2. Doctors and slots")
    s, docs, raw = call("GET", "doctor", "/api/doctors")
    check("GET /api/doctors returns a list", s == 200 and isinstance(docs, list) and len(docs) > 0, short(s, docs, raw))
    docs = docs if isinstance(docs, list) else []
    s, js, raw = call("GET", "doctor", "/api/doctors/987654")
    check("Unknown doctor -> 404 NOT_FOUND (error format)", good_error(s, js, 404, "NOT_FOUND"), short(s, js, raw))

    doctor, free = None, []
    for d in docs:
        s, sl, _ = call("GET", "doctor", "/api/doctors/%s/slots" % d.get("doctor_id"))
        if s == 200 and isinstance(sl, list):
            av = [x for x in sl if str(x.get("status", "AVAILABLE")).upper() == "AVAILABLE"]
            if len(av) >= 2 and (doctor is None or len(av) > len(free)):
                doctor, free = d, av
    if not check("Found a doctor with at least 2 free slots", doctor is not None,
                 "free some slots (or add more) and run again"):
        return finish()
    did = doctor["doctor_id"]
    fee = doctor.get("consultation_fee")
    print("  using %s (fee %s), slots %s" % (doctor.get("name"), fee, [x.get("slot_id") for x in free]))
    ok_fmt = all(isinstance(x.get("start_time"), str) and len(x["start_time"]) == 5 and len(str(x.get("slot_date"))) == 10 for x in free)
    check("Slot JSON uses YYYY-MM-DD and HH:MM", ok_fmt, str(free[0]))

    # ------------------------------------------------------------------ 3
    head("3. Patients: register, validation, login")
    plans = {}
    for code in ("BASIC", "GOLD"):
        s, js, raw = call("GET", "billing", "/api/billing/plans/" + code)
        if check("GET /api/billing/plans/%s" % code, s == 200 and isinstance(js, dict) and "coverage_percent" in js, short(s, js, raw)):
            plans[code] = js
    s, js, raw = call("GET", "billing", "/api/billing/plans/NOPE%s" % RUN)
    check("Unknown plan -> 404 NOT_FOUND", good_error(s, js, 404, "NOT_FOUND"), short(s, js, raw))

    pats = {}
    for role, plan in (("none", None), ("basic", "BASIC"), ("gold", "GOLD")):
        body = new_patient(role, plan)
        s, js, raw = call("POST", "patient", "/api/patients/register", body)
        ok = s == 201 and isinstance(js, dict) and js.get("patient_id")
        check("Register patient with plan %s -> 201" % (plan or "none"), ok, short(s, js, raw))
        if ok:
            check("  response has no password / password_hash", "password" not in raw.lower(), raw[:120])
            pats[role] = dict(body, patient_id=js["patient_id"])
    if len(pats) < 3:
        return finish()

    bad = dict(new_patient("bad", None), phone="12345")
    s, js, raw = call("POST", "patient", "/api/patients/register", bad)
    check("Invalid phone -> 400 VALIDATION_ERROR", good_error(s, js, 400, "VALIDATION_ERROR"), short(s, js, raw))
    bad = dict(new_patient("bad2", None), insurance_plan_code="NOPE")
    s, js, raw = call("POST", "patient", "/api/patients/register", bad)
    check("Unknown insurance plan -> 400", s == 400, short(s, js, raw))
    dup = dict(new_patient("dup", None), email=pats["none"]["email"])
    s, js, raw = call("POST", "patient", "/api/patients/register", dup)
    check("Same email again -> 409 EMAIL_EXISTS", good_error(s, js, 409, "EMAIL_EXISTS"), short(s, js, raw))
    s, js, raw = call("POST", "patient", "/api/patients/login", {"email": pats["gold"]["email"], "password": pats["gold"]["password"]})
    check("Login with correct password -> 200", s == 200 and isinstance(js, dict) and js.get("patient_id") == pats["gold"]["patient_id"], short(s, js, raw))
    s, js, raw = call("POST", "patient", "/api/patients/login", {"email": pats["gold"]["email"], "password": "wrong-" + RUN})
    check("Login with wrong password -> 401 INVALID_CREDENTIALS", good_error(s, js, 401, "INVALID_CREDENTIALS"), short(s, js, raw))

    # ------------------------------------------------------------------ 4
    head("4. Billing quote with Team %d parameters" % TEAM)
    for role, plan in (("none", None), ("basic", "BASIC"), ("gold", "GOLD")):
        s, js, raw = call("POST", "billing", "/api/billing/quote", {"patient_id": pats[role]["patient_id"], "doctor_id": did})
        if s != 200:
            check("Quote, plan %s" % (plan or "none"), False, short(s, js, raw))
            continue
        compare_quote("Quote, plan %s, 0 visits" % (plan or "none"), js, expected_quote(fee, plans.get(plan), 0))

    gold = pats["gold"]["patient_id"]
    for _ in range(THRESHOLD - 1):
        call("PUT", "patient", "/api/patients/%s/visits" % gold)
    s, js, raw = call("POST", "billing", "/api/billing/quote", {"patient_id": gold, "doctor_id": did})
    compare_quote("Quote with %d visits (one below threshold): no loyalty discount" % (THRESHOLD - 1), js, expected_quote(fee, plans.get("GOLD"), THRESHOLD - 1))
    call("PUT", "patient", "/api/patients/%s/visits" % gold)
    s, js, raw = call("POST", "billing", "/api/billing/quote", {"patient_id": gold, "doctor_id": did})
    compare_quote("Quote with %d visits (= threshold): 10%% loyalty discount" % THRESHOLD, js, expected_quote(fee, plans.get("GOLD"), THRESHOLD))
    s, js, raw = call("GET", "patient", "/api/patients/%s" % gold)
    check("Profile shows completed_visits = %d" % THRESHOLD, s == 200 and isinstance(js, dict) and js.get("completed_visits") == THRESHOLD, short(s, js, raw))

    # ------------------------------------------------------------------ 5
    head("5. Booking flow")
    slot_a, slot_b = free[0]["slot_id"], free[1]["slot_id"]
    s, js, raw = call("POST", "appointment", "/api/appointments/book", {"patient_id": gold, "doctor_id": did})
    check("Book with missing fields -> 400 VALIDATION_ERROR", good_error(s, js, 400, "VALIDATION_ERROR"), short(s, js, raw))

    exp = expected_quote(fee, plans.get("GOLD"), THRESHOLD)
    s, bk, raw = call("POST", "appointment", "/api/appointments/book",
                      {"patient_id": gold, "doctor_id": did, "slot_id": slot_a, "reason": rnd.choice(REASONS)}, timeout=15)
    booked = s == 201 and isinstance(bk, dict) and bk.get("appointment_id")
    check("Book slot %s -> 201" % slot_a, booked, short(s, bk, raw))
    appt = None
    if booked:
        appt = bk["appointment_id"]
        check("  status CONFIRMED", bk.get("status") == "CONFIRMED", str(bk.get("status")))
        inv = bk.get("invoice") or {}
        check("  invoice total = %s" % exp["total"], same(inv.get("total"), exp["total"]), "got %s" % inv.get("total"))
        check("  notification SENT", bk.get("notification") == "SENT", str(bk.get("notification")))
        s, js, raw = call("GET", "doctor", "/api/slots/%s" % slot_a)
        check("  slot %s is now BOOKED" % slot_a, s == 200 and isinstance(js, dict) and js.get("status") == "BOOKED", short(s, js, raw))
        s, js, raw = call("GET", "billing", "/api/billing/invoices/%s" % appt)
        check("  invoice saved in Billing", s == 200 and isinstance(js, dict) and same(js.get("total"), exp["total"]), short(s, js, raw))
        s, js, raw = call("GET", "notification", "/api/notifications?patient_id=%s" % gold)
        msgs = js if isinstance(js, list) else []
        mine = [m for m in msgs if str(m.get("appointment_id")) == str(appt)]
        check("  2 notification rows logged (EMAIL + SMS)", len(mine) >= 2, "found %d" % len(mine))
        text = " ".join(str(m.get("message", "")) for m in mine)
        check("  messages use clinic name %s" % CLINIC, CLINIC in text, text[:120])
        s, js, raw = call("GET", "appointment", "/api/appointments/%s" % appt)
        check("  GET /api/appointments/%s" % appt, s == 200, short(s, js, raw))

    s, js, raw = call("POST", "appointment", "/api/appointments/book",
                      {"patient_id": pats["basic"]["patient_id"], "doctor_id": did, "slot_id": slot_a, "reason": rnd.choice(REASONS)}, timeout=15)
    check("Book the same slot again -> 409 SLOT_NOT_AVAILABLE", good_error(s, js, 409, "SLOT_NOT_AVAILABLE"), short(s, js, raw))

    # two bookings of slot B at the same moment
    out = []

    def worker(pid):
        out.append(call("POST", "appointment", "/api/appointments/book",
                        {"patient_id": pid, "doctor_id": did, "slot_id": slot_b, "reason": rnd.choice(REASONS)}, timeout=15))
    th = [threading.Thread(target=worker, args=(pats[r]["patient_id"],)) for r in ("none", "basic")]
    [t.start() for t in th]
    [t.join() for t in th]
    wins = [o for o in out if o[0] == 201]
    loses = [o for o in out if o[0] == 409]
    check("Two bookings of slot %s at the same moment: exactly one wins" % slot_b, len(wins) == 1 and len(loses) == 1,
          "statuses %s" % [o[0] for o in out])
    for w in wins:
        if isinstance(w[1], dict) and w[1].get("appointment_id"):
            call("PUT", "appointment", "/api/appointments/%s/cancel" % w[1]["appointment_id"])

    # ------------------------------------------------------------------ 6
    head("6. Cancel and complete")
    if appt:
        s, js, raw = call("PUT", "appointment", "/api/appointments/%s/cancel" % appt, timeout=15)
        check("Cancel appointment %s -> 200" % appt, s == 200, short(s, js, raw))
        s, js, raw = call("GET", "doctor", "/api/slots/%s" % slot_a)
        check("  slot %s is AVAILABLE again" % slot_a, s == 200 and isinstance(js, dict) and js.get("status") == "AVAILABLE", short(s, js, raw))
        s, js, raw = call("GET", "billing", "/api/billing/invoices/%s" % appt)
        check("  invoice is CANCELLED", s == 200 and isinstance(js, dict) and js.get("status") == "CANCELLED", short(s, js, raw))
        s, js, raw = call("PUT", "appointment", "/api/appointments/%s/cancel" % appt)
        check("Cancel it again -> 409 INVALID_STATUS", good_error(s, js, 409, "INVALID_STATUS"), short(s, js, raw))

    basic = pats["basic"]["patient_id"]
    s, bk, raw = call("POST", "appointment", "/api/appointments/book",
                      {"patient_id": basic, "doctor_id": did, "slot_id": slot_a, "reason": rnd.choice(REASONS)}, timeout=15)
    rebooked = s == 201 and isinstance(bk, dict) and bk.get("appointment_id")
    check("Cancelled slot %s can be booked again -> 201" % slot_a, rebooked, short(s, bk, raw))
    if rebooked:
        a2 = bk["appointment_id"]
        check("  BASIC patient total = %s" % expected_quote(fee, plans.get("BASIC"), 0)["total"],
              same((bk.get("invoice") or {}).get("total"), expected_quote(fee, plans.get("BASIC"), 0)["total"]),
              "got %s" % (bk.get("invoice") or {}).get("total"))
        s, js, raw = call("GET", "appointment", "/api/appointments?doctor_id=%s&date=%s" % (did, free[0].get("slot_date")))
        ids = [str(x.get("appointment_id")) for x in js] if isinstance(js, list) else []
        check("F1: GET /api/appointments?doctor_id=..&date=.. lists it", str(a2) in ids, short(s, js, raw))
        s, js, raw = call("PUT", "appointment", "/api/appointments/%s/complete" % a2, timeout=15)
        check("Complete appointment %s -> 200" % a2, s == 200, short(s, js, raw))
        s, js, raw = call("GET", "patient", "/api/patients/%s" % basic)
        check("  patient completed_visits went up to 1", s == 200 and isinstance(js, dict) and js.get("completed_visits") == 1, short(s, js, raw))
        s, js, raw = call("PUT", "appointment", "/api/appointments/%s/complete" % a2)
        check("Complete it again -> 409 INVALID_STATUS", good_error(s, js, 409, "INVALID_STATUS"), short(s, js, raw))
    s, js, raw = call("GET", "patient", "/api/patients/%s/appointments" % basic)
    check("GET /api/patients/{id}/appointments (calls Appointment)", s == 200 and "appointment" in raw.lower(), short(s, js, raw))
    s, js, raw = call("GET", "appointment", "/api/appointments")
    check("GET /api/appointments without patient_id -> 400", s == 400, short(s, js, raw))

    # ------------------------------------------------------------------ 7
    head("7. Service down (compensation + 503)")
    if "--no-down" in sys.argv:
        print("  skipped")
        return finish()
    try:
        ans = input(Y + "  Stop the BILLING service now (Ctrl+C in its window), then press Enter.  (type s + Enter to skip) " + X)
    except EOFError:
        ans = "s"
    if ans.strip().lower().startswith("s"):
        print("  skipped")
        return finish()
    s, js, raw = call("GET", "billing", "/health", timeout=3)
    if s != 0:
        print(Y + "  Billing is still running, so this part was not tested." + X)
        return finish()
    s, sl, _ = call("GET", "doctor", "/api/doctors/%s/slots" % did)
    av = [x for x in sl if x.get("status", "AVAILABLE") == "AVAILABLE"] if isinstance(sl, list) else []
    if not av:
        check("A free slot is available for this test", False)
        return finish()
    sid = av[0]["slot_id"]
    s, js, raw = call("POST", "appointment", "/api/appointments/book",
                      {"patient_id": pats["none"]["patient_id"], "doctor_id": did, "slot_id": sid, "reason": rnd.choice(REASONS)}, timeout=20)
    check("Book while Billing is down -> 503 SERVICE_UNAVAILABLE (JSON)", good_error(s, js, 503, "SERVICE_UNAVAILABLE"), short(s, js, raw))
    s, js, raw = call("GET", "doctor", "/api/slots/%s" % sid)
    check("  compensation: slot %s was released (AVAILABLE)" % sid, s == 200 and isinstance(js, dict) and js.get("status") == "AVAILABLE", short(s, js, raw))
    s, js, raw = call("POST", "patient", "/api/patients/register", new_patient("down", "GOLD"))
    check("Register with a plan while Billing is down -> 503", s == 503, short(s, js, raw))
    print(Y + "  You can start the Billing service again now." + X)
    return finish()


def finish():
    total = len(results)
    passed = sum(1 for r in results if r[2])
    print("\n" + B + "== Summary: Team %d ==" % TEAM + X)
    secs = []
    for r in results:
        if r[0] not in secs:
            secs.append(r[0])
    for sname in secs:
        rs = [r for r in results if r[0] == sname]
        p = sum(1 for r in rs if r[2])
        col = G if p == len(rs) else (Y if p else R)
        print("  %s%-40s %2d / %-2d%s" % (col, sname, p, len(rs), X))
    print(B + "  TOTAL %d / %d passed   |   Script ID %s   |   Run %s" % (passed, total, SCRIPT_ID, RUN) + X)
    fails = [r for r in results if not r[2]]
    if fails:
        print("\n  Failed checks:")
        for r in fails:
            print("   - %s%s" % (r[1].strip(), (": " + r[3]) if r[3] else ""))
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main() or 0)
    except KeyboardInterrupt:
        print("\nStopped.")
        finish()
