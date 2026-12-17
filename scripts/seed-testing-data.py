#!/usr/bin/env python3
"""Generate comprehensive Fake test data for MediBook and write TESTING.md.

Modes
-----
  --cleanup-sql   Print SQL that removes only the seeded fake data
                  (patients @medibook.test, doctors with SIM-* rooms and all
                  of their slots/appointments/invoices/notifications).
  --seed          Insert the fake data set and write the manual testing guide.

The seed set covers:
  * 10 extra doctors (rooms SIM-*) across 10 specialties with varied fees
  * 760 slots (past + future, AVAILABLE + BOOKED)
  * 70 patients (60 numbered user1..user60 + 10 named scenario accounts)
  * no insurance / BASIC / GOLD / STAFF plans
  * completed_visits below, at, and above the loyalty threshold (3)
  * CONFIRMED, COMPLETED, and CANCELLED appointments
  * ISSUED and CANCELLED invoices calculated with the Phase 2 billing rule
  * EMAIL + SMS notifications of type CONFIRMED, COMPLETED, CANCELLED, RESCHEDULED

All seeded passwords are "secret123" (override with TEST_PASSWORD).
"""

import argparse
import os
import sys
from collections import Counter, deque
from datetime import date, datetime, time, timedelta
from decimal import Decimal, ROUND_HALF_UP
from pathlib import Path

import mysql.connector
from werkzeug.security import generate_password_hash

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_OUTPUT = ROOT / "TESTING.md"
SEED_DOMAIN = "medibook.test"
SEED_ROOM_PREFIX = "SIM-"
SEED_PASSWORD = os.getenv("TEST_PASSWORD", "secret123")
BOOKING_FEE = Decimal("44.00")
LOYALTY_THRESHOLD = 3
LOYALTY_DISCOUNT_PERCENT = Decimal("10")
TWO_PLACES = Decimal("0.01")

DB_HOST = os.getenv("DB_HOST", "localhost")
DB_PORT = int(os.getenv("DB_PORT", "3306"))
DB_USER = os.getenv("DB_USER", "clinic_user")
DB_PASSWORD = os.getenv("DB_PASSWORD", "clinic_pass")
DB_NAME = os.getenv("DB_NAME", "clinic_system")

APP_URL = os.getenv("APP_URL", "http://localhost:8080/medibook/").rstrip("/")
PATIENT_URL = os.getenv("PATIENT_URL", "http://localhost:5004")
BILLING_URL = os.getenv("BILLING_URL", "http://localhost:5003")
DOCTOR_URL = os.getenv("DOCTOR_URL", "http://localhost:5002")
APPOINTMENT_URL = os.getenv("APPOINTMENT_URL", "http://localhost:5001")
NOTIFICATION_URL = os.getenv("NOTIFICATION_URL", "http://localhost:5005")

EXTRA_DOCTORS = [
    ("Dr. Youssef Hassan", "Orthopedics", "550.00", "SIM-A201"),
    ("Dr. Nour El-Sayed", "Neurology", "750.00", "SIM-A202"),
    ("Dr. Karim Mostafa", "Ophthalmology", "420.00", "SIM-B101"),
    ("Dr. Hana Ibrahim", "Psychiatry", "800.00", "SIM-B102"),
    ("Dr. Tarek Adel", "Gynecology", "500.00", "SIM-C101"),
    ("Dr. Rania Fouad", "Urology", "620.00", "SIM-C102"),
    ("Dr. Ahmed Samir", "Endocrinology", "480.00", "SIM-D101"),
    ("Dr. Mariam Nabil", "Rheumatology", "580.00", "SIM-D102"),
    ("Dr. Khaled Farid", "Gastroenterology", "650.00", "SIM-E101"),
    ("Dr. Dina Sherif", "Pulmonology", "450.00", "SIM-E102"),
]

NAMED_PATIENTS = [
    ("Self Pay New", "selfpay.new", None, 0,
     "No insurance, 0 visits: full fee + 44 booking fee"),
    ("Self Pay Loyal", "selfpay.loyal", None, 4,
     "No insurance, 4 visits: 10% loyalty discount + 44 booking fee"),
    ("Basic New", "basic.new", "BASIC", 0,
     "BASIC 50% capped at 200, no loyalty discount"),
    ("Basic Loyal", "basic.loyal", "BASIC", 3,
     "BASIC 50% capped at 200 + 10% loyalty discount"),
    ("Gold New", "gold.new", "GOLD", 0,
     "GOLD 80% capped at 500, no loyalty discount"),
    ("Gold Loyal", "gold.loyal", "GOLD", 4,
     "GOLD 80% capped at 500 + 10% loyalty discount"),
    ("Staff New", "staff.new", "STAFF", 0,
     "STAFF 100% capped at 300, no loyalty discount"),
    ("Staff Loyal", "staff.loyal", "STAFF", 5,
     "STAFF 100% capped at 300 + 10% loyalty discount"),
    ("Gold Cap Test", "gold.cap", "GOLD", 5,
     "GOLD with high fee: 80% insurance capped at 500"),
    ("Staff Cap Test", "staff.cap", "STAFF", 4,
     "STAFF with high fee: 100% insurance capped at 300"),
]

FIRST_NAMES = [
    "Ahmed", "Mona", "Yara", "Omar", "Salma", "Khaled", "Nour", "Tarek",
    "Layla", "Hassan", "Farida", "Mina", "Dina", "Ali", "Rana", "Kareem",
    "Heba", "Amr", "Mariam", "Youssef", "Sara", "Mahmoud", "Aya", "Hany",
    "Reem", "Adel", "Nada", "Sami", "Lina", "Fady",
]
LAST_NAMES = [
    "Hassan", "Mahmoud", "Ibrahim", "Fahmy", "Nabil", "Adel", "Samir",
    "Farid", "Mostafa", "El-Sayed", "Sherif", "Fouad", "Khalil", "Younis",
    "Salem", "Mansour", "Rashad", "Tawfik", "Gaber", "Hegazy", "Nassar",
    "Zaki", "Wahba", "Sobhy", "Lotfy", "Aziz", "Kamal", "Sabry", "Helal", "Riad",
]

REASONS = {
    "Orthopedics": ["Knee pain assessment", "Back pain follow-up", "Post-fracture check"],
    "Neurology": ["Migraine review", "Numbness evaluation", "Seizure follow-up"],
    "Ophthalmology": ["Eye examination", "Blurred vision", "Glaucoma screening"],
    "Psychiatry": ["Anxiety consultation", "Sleep assessment", "Therapy follow-up"],
    "Gynecology": ["Routine check-up", "Prenatal consultation", "Hormonal follow-up"],
    "Urology": ["Kidney stone follow-up", "Urinary symptoms", "Post-operative review"],
    "Endocrinology": ["Diabetes review", "Thyroid consultation", "Hormone panel"],
    "Rheumatology": ["Joint pain evaluation", "Arthritis follow-up", "Autoimmune review"],
    "Gastroenterology": ["Stomach pain", "Acid reflux follow-up", "Liver function review"],
    "Pulmonology": ["Asthma review", "Persistent cough", "Shortness of breath"],
}
DEFAULT_REASONS = [
    "General check-up", "Follow-up consultation", "Annual physical",
    "Lab results review", "Allergy consultation", "Second opinion",
]

FUTURE_OFFSETS = [1, 3, 5, 8, 12, 19, 26, 33, 40, 47]
PAST_OFFSETS = [3, 7, 10, 14, 17, 21, 28, 35, 42]
FUTURE_TIMES = ["09:00:00", "09:30:00", "11:00:00", "14:00:00"]
PAST_TIMES = ["09:00:00", "10:00:00", "13:00:00", "15:00:00"]


def money(value):
    return Decimal(str(value)).quantize(TWO_PLACES, rounding=ROUND_HALF_UP)


def cleanup_sql():
    fake_patients = (
        f"SELECT patient_id FROM patients WHERE email LIKE '%@{SEED_DOMAIN}'"
    )
    fake_doctors = (
        f"SELECT doctor_id FROM doctors WHERE room LIKE '{SEED_ROOM_PREFIX}%'"
    )
    fake_slots = (
        f"SELECT slot_id FROM slots WHERE doctor_id IN ({fake_doctors})"
    )
    fake_appointments = (
        f"SELECT appointment_id FROM appointments "
        f"WHERE patient_id IN ({fake_patients}) OR slot_id IN ({fake_slots})"
    )
    return "\n".join([
        f"USE `{DB_NAME}`;",
        f"DELETE FROM notification_log WHERE patient_id IN ({fake_patients}) "
        f"OR appointment_id IN ({fake_appointments});",
        f"DELETE FROM invoices WHERE patient_id IN ({fake_patients}) "
        f"OR appointment_id IN ({fake_appointments});",
        f"DELETE FROM appointments WHERE patient_id IN ({fake_patients}) "
        f"OR slot_id IN ({fake_slots});",
        f"DELETE FROM slots WHERE doctor_id IN ({fake_doctors});",
        f"DELETE FROM patients WHERE email LIKE '%@{SEED_DOMAIN}';",
        f"DELETE FROM doctors WHERE room LIKE '{SEED_ROOM_PREFIX}%';",
        # Make repeat seeds deterministic (user55 gets patient_id 55, seeded
        # doctors reuse the next IDs, etc.). MySQL keeps max(id)+1 when the
        # table still has rows, so existing non-seed rows are never collided.
        "ALTER TABLE notification_log AUTO_INCREMENT = 1;",
        "ALTER TABLE invoices AUTO_INCREMENT = 1;",
        "ALTER TABLE appointments AUTO_INCREMENT = 1;",
        "ALTER TABLE slots AUTO_INCREMENT = 1;",
        "ALTER TABLE patients AUTO_INCREMENT = 1;",
        "ALTER TABLE doctors AUTO_INCREMENT = 1;",
        "",
    ])


def db_connect():
    return mysql.connector.connect(
        host=DB_HOST,
        port=DB_PORT,
        user=DB_USER,
        password=DB_PASSWORD,
        database=DB_NAME,
        autocommit=False,
    )


def compute_invoice(fee, plan_code, completed_visits, plans):
    consultation = money(fee)
    loyalty = Decimal("0.00")
    if completed_visits >= LOYALTY_THRESHOLD:
        loyalty = money(consultation * LOYALTY_DISCOUNT_PERCENT / Decimal("100"))
    discounted = consultation - loyalty

    insurance = Decimal("0.00")
    if plan_code and plan_code in plans:
        coverage_percent, max_coverage = plans[plan_code]
        insurance = min(
            discounted * coverage_percent / Decimal("100"),
            max_coverage,
        )
        insurance = money(insurance)

    total = money(max(Decimal("0.00"), discounted - insurance) + BOOKING_FEE)
    return {
        "consultation_fee": consultation,
        "loyalty_discount": loyalty,
        "insurance_covered": insurance,
        "booking_fee": BOOKING_FEE,
        "total": total,
    }


def seed(output_path: Path):
    today = date.today()
    conn = db_connect()
    cur = conn.cursor(dictionary=True)

    # Refuse to duplicate if the fake data is still present.
    cur.execute(
        "SELECT COUNT(*) AS n FROM patients WHERE email LIKE %s",
        (f"%@{SEED_DOMAIN}",),
    )
    existing = cur.fetchone()["n"]
    if existing:
        print(
            f"Existing seeded data found ({existing} fake patients). "
            "Run cleanup first (the manager does this automatically).",
            file=sys.stderr,
        )
        return 1

    cur.execute(
        "SELECT plan_code, coverage_percent, max_coverage FROM insurance_plans"
    )
    plan_rows = cur.fetchall()
    plans = {
        row["plan_code"]: (
            money(row["coverage_percent"]),
            money(row["max_coverage"]),
        )
        for row in plan_rows
    }
    if not plans:
        print(
            "No insurance plans found. Initialize the database first "
            "(./manage-medibook.sh -> 3 -> 5).",
            file=sys.stderr,
        )
        return 1

    password_hash = generate_password_hash(SEED_PASSWORD)

    # ------------------------------------------------------------------
    # 1. Doctors (10 extra, marked by SIM-* rooms)
    # ------------------------------------------------------------------
    for name, specialty, fee, room in EXTRA_DOCTORS:
        cur.execute(
            "INSERT INTO doctors (name, specialty, consultation_fee, room) "
            "VALUES (%s, %s, %s, %s)",
            (name, specialty, Decimal(fee), room),
        )
    conn.commit()

    cur.execute(
        "SELECT doctor_id, name, specialty, consultation_fee, room "
        "FROM doctors ORDER BY doctor_id"
    )
    all_doctors = cur.fetchall()
    for doc in all_doctors:
        doc["consultation_fee"] = money(doc["consultation_fee"])
        doc["seeded"] = str(doc["room"]).startswith(SEED_ROOM_PREFIX)
    seed_doctors = [doc for doc in all_doctors if doc["seeded"]]
    if len(seed_doctors) < len(EXTRA_DOCTORS):
        raise RuntimeError("Seeded doctors were not created as expected")

    high_doc = max(seed_doctors, key=lambda d: d["consultation_fee"])
    mid_doc = seed_doctors[0]

    # ------------------------------------------------------------------
    # 2. Slots for the seeded doctors (past + future)
    # ------------------------------------------------------------------
    future_dates = [today + timedelta(days=offset) for offset in FUTURE_OFFSETS]
    past_dates = [today - timedelta(days=offset) for offset in PAST_OFFSETS]

    future_slots = {doc["doctor_id"]: deque() for doc in seed_doctors}
    past_slots = {doc["doctor_id"]: deque() for doc in seed_doctors}
    slot_status = {}

    slot_count = 0
    for doc in seed_doctors:
        did = doc["doctor_id"]
        for slot_date in past_dates:
            for start_time in PAST_TIMES:
                cur.execute(
                    "INSERT INTO slots (doctor_id, slot_date, start_time, status) "
                    "VALUES (%s, %s, %s, 'AVAILABLE')",
                    (did, slot_date.isoformat(), start_time),
                )
                past_slots[did].append({
                    "slot_id": cur.lastrowid,
                    "doctor_id": did,
                    "slot_date": slot_date.isoformat(),
                    "start_time": start_time,
                })
                slot_status[cur.lastrowid] = "AVAILABLE"
                slot_count += 1
        for slot_date in future_dates:
            for start_time in FUTURE_TIMES:
                cur.execute(
                    "INSERT INTO slots (doctor_id, slot_date, start_time, status) "
                    "VALUES (%s, %s, %s, 'AVAILABLE')",
                    (did, slot_date.isoformat(), start_time),
                )
                future_slots[did].append({
                    "slot_id": cur.lastrowid,
                    "doctor_id": did,
                    "slot_date": slot_date.isoformat(),
                    "start_time": start_time,
                })
                slot_status[cur.lastrowid] = "AVAILABLE"
                slot_count += 1
    conn.commit()

    # ------------------------------------------------------------------
    # 3. Patients
    # ------------------------------------------------------------------
    patients = []

    def add_patient(name, email, plan, visits, kind, scenario=""):
        phone_suffix = 10000000 + len(patients) + 1
        phone = f"010{phone_suffix}"
        cur.execute(
            "INSERT INTO patients "
            "(name, email, phone, password_hash, insurance_plan_code, completed_visits) "
            "VALUES (%s, %s, %s, %s, %s, %s)",
            (name, email, phone, password_hash, plan, visits),
        )
        patient = {
            "patient_id": cur.lastrowid,
            "name": name,
            "email": email,
            "phone": phone,
            "plan": plan,
            "visits": visits,
            "kind": kind,
            "scenario": scenario,
            "counts": Counter(),
            "appointments": [],
        }
        patients.append(patient)
        return patient

    plan_cycle = [None, "BASIC", "GOLD", "STAFF"]
    visits_by_mod = {0: 3, 1: 0, 2: 1, 3: 2, 4: 5}
    for i in range(1, 61):
        name = f"{FIRST_NAMES[(i - 1) % len(FIRST_NAMES)]} {LAST_NAMES[((i - 1) * 7) % len(LAST_NAMES)]}"
        email = f"user{i}@{SEED_DOMAIN}"
        plan = plan_cycle[(i - 1) % 4]
        visits = visits_by_mod[i % 5]
        scenario = ""
        if i == 55:
            scenario = "Featured example: GOLD plan, 3 completed visits (loyalty active)"
        add_patient(name, email, plan, visits, "numbered", scenario)

    for idx, (name, local, plan, visits, scenario) in enumerate(NAMED_PATIENTS):
        add_patient(
            name,
            f"{local}@{SEED_DOMAIN}",
            plan,
            visits,
            "named",
            scenario,
        )
    conn.commit()

    # ------------------------------------------------------------------
    # 4. Appointments, invoices, notifications
    # ------------------------------------------------------------------
    counts = {
        "appointments": Counter(),
        "invoices": Counter(),
        "notifications": Counter(),
        "slots": Counter(),
    }

    def take_slot(kind, preferred_doc_id):
        pool = past_slots if kind == "past" else future_slots
        if pool[preferred_doc_id]:
            return pool[preferred_doc_id].popleft()
        for doc in seed_doctors:
            did = doc["doctor_id"]
            if pool[did]:
                return pool[did].popleft()
        raise RuntimeError(f"Ran out of {kind} slots while seeding")

    def pick_reason(specialty, seed_index):
        options = REASONS.get(specialty, DEFAULT_REASONS)
        return options[seed_index % len(options)]

    def notify(appointment_id, patient, doctor, slot, status, total, created_at,
               updated_at, extra_rescheduled=False):
        email = patient["email"]
        phone = patient["phone"]
        doctor_name = doctor["name"]
        room = doctor["room"]
        slot_date = slot["slot_date"]
        start_time = slot["start_time"][:5]

        if status == "CONFIRMED":
            body = (
                f"Dear {patient['name']}, your appointment with {doctor_name} is on "
                f"{slot_date} at {start_time}, room {room}. Amount due: "
                f"{float(total):.2f} EGP."
            )
            sms = (
                f"MediBook-24: Appt #{appointment_id} confirmed {slot_date} "
                f"{start_time}. Pay {float(total):.2f}."
            )
            rows = [
                ("CONFIRMED", "EMAIL", body, created_at),
                ("CONFIRMED", "SMS", sms, created_at),
            ]
            if extra_rescheduled:
                resched_at = created_at - timedelta(hours=2)
                rows.append((
                    "RESCHEDULED",
                    "EMAIL",
                    f"Dear {patient['name']}, appointment #{appointment_id} with "
                    f"{doctor_name} has been RESCHEDULED to {slot_date} at {start_time}.",
                    resched_at,
                ))
                rows.append((
                    "RESCHEDULED",
                    "SMS",
                    f"MediBook-24: Appt #{appointment_id} rescheduled to "
                    f"{slot_date} {start_time}.",
                    resched_at,
                ))
        elif status == "CANCELLED":
            body = (
                f"Dear {patient['name']}, appointment #{appointment_id} with "
                f"{doctor_name} on {slot_date} at {start_time} has been CANCELLED."
            )
            sms = (
                f"MediBook-24: Appt #{appointment_id} cancelled "
                f"{slot_date} {start_time}."
            )
            rows = [
                ("CANCELLED", "EMAIL", body, updated_at),
                ("CANCELLED", "SMS", sms, updated_at),
            ]
        else:  # COMPLETED
            body = (
                f"Dear {patient['name']}, appointment #{appointment_id} with "
                f"{doctor_name} has been COMPLETED. Thank you for visiting MediBook-24."
            )
            sms = f"MediBook-24: Appt #{appointment_id} completed."
            rows = [
                ("COMPLETED", "EMAIL", body, updated_at),
                ("COMPLETED", "SMS", sms, updated_at),
            ]

        for notif_type, channel, message, sent_at in rows:
            cur.execute(
                "INSERT INTO notification_log "
                "(appointment_id, patient_id, channel, type, message, sent_at) "
                "VALUES (%s, %s, %s, %s, %s, %s)",
                (appointment_id, patient["patient_id"], channel, notif_type, message, sent_at),
            )
            counts["notifications"][f"{notif_type}/{channel}"] += 1

    def add_appointment(patient, doctor, status, kind, reason_seed,
                        extra_rescheduled=False):
        slot = take_slot(kind, doctor["doctor_id"])
        reason = pick_reason(doctor["specialty"], reason_seed)
        slot_date = date.fromisoformat(slot["slot_date"])
        start_time = slot["start_time"]

        if status == "COMPLETED":
            created_at = datetime.combine(slot_date - timedelta(days=4), time(10, 0))
            updated_at = datetime.combine(slot_date, time(16, 0))
            if slot_status[slot["slot_id"]] != "AVAILABLE":
                raise RuntimeError("Completed appointment slot is not available")
            slot_status[slot["slot_id"]] = "BOOKED"
        elif status == "CANCELLED":
            created_at = datetime.combine(today - timedelta(days=5), time(9, 30))
            updated_at = datetime.combine(today - timedelta(days=4), time(12, 0))
            # Cancelling releases the slot in the real service.
            slot_status[slot["slot_id"]] = "AVAILABLE"
        else:  # CONFIRMED
            created_at = datetime.combine(today - timedelta(days=2), time(9, 0))
            updated_at = created_at
            slot_status[slot["slot_id"]] = "BOOKED"

        cur.execute(
            "INSERT INTO appointments "
            "(patient_id, doctor_id, slot_id, reason, status, created_at, updated_at) "
            "VALUES (%s, %s, %s, %s, %s, %s, %s)",
            (
                patient["patient_id"], doctor["doctor_id"], slot["slot_id"],
                reason, status, created_at, updated_at,
            ),
        )
        appointment_id = cur.lastrowid

        invoice = compute_invoice(
            doctor["consultation_fee"], patient["plan"], patient["visits"], plans
        )
        invoice_status = "CANCELLED" if status == "CANCELLED" else "ISSUED"
        cur.execute(
            "INSERT INTO invoices "
            "(appointment_id, patient_id, consultation_fee, loyalty_discount, "
            "insurance_covered, booking_fee, total, status, created_at) "
            "VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s)",
            (
                appointment_id, patient["patient_id"], invoice["consultation_fee"],
                invoice["loyalty_discount"], invoice["insurance_covered"],
                invoice["booking_fee"], invoice["total"], invoice_status,
                created_at,
            ),
        )

        notify(
            appointment_id, patient, doctor, slot, status, invoice["total"],
            created_at, updated_at, extra_rescheduled=extra_rescheduled,
        )

        patient["counts"][status] += 1
        counts["appointments"][status] += 1
        counts["invoices"][invoice_status] += 1
        patient["appointments"].append({
            "appointment_id": appointment_id,
            "doctor_id": doctor["doctor_id"],
            "doctor_name": doctor["name"],
            "specialty": doctor["specialty"],
            "slot_id": slot["slot_id"],
            "slot_date": slot["slot_date"],
            "start_time": start_time,
            "reason": reason,
            "status": status,
            "invoice_status": invoice_status,
            "consultation_fee": invoice["consultation_fee"],
            "loyalty_discount": invoice["loyalty_discount"],
            "insurance_covered": invoice["insurance_covered"],
            "booking_fee": invoice["booking_fee"],
            "total": invoice["total"],
        })
        return {
            "patient": patient,
            "doctor": doctor,
            "slot": slot,
            "appointment_id": appointment_id,
            "status": status,
        }

    confirmed_for_dashboard = {doc["doctor_id"]: [] for doc in seed_doctors}
    threshold_demo = None

    for p_index, patient in enumerate(patients):
        # Completed history matching the patient's completed_visits.
        for k in range(patient["visits"]):
            doc = seed_doctors[(p_index * 3 + k * 2) % len(seed_doctors)]
            add_appointment(
                patient, doc, "COMPLETED", "past",
                reason_seed=p_index + k,
                extra_rescheduled=False,
            )

        # At least one confirmed upcoming visit for every patient.
        doc = seed_doctors[(p_index * 7 + 1) % len(seed_doctors)]
        info = add_appointment(
            patient, doc, "CONFIRMED", "future",
            reason_seed=p_index + 10,
            extra_rescheduled=(p_index % 4 == 0),
        )
        confirmed_for_dashboard[doc["doctor_id"]].append(info)

        # Key accounts and user55 get a second confirmed appointment with
        # another doctor, to have more than one manual action available.
        is_key = patient["kind"] == "named" or patient["email"] == f"user55@{SEED_DOMAIN}"
        if is_key:
            doc2 = seed_doctors[(p_index * 7 + 4) % len(seed_doctors)]
            info2 = add_appointment(
                patient, doc2, "CONFIRMED", "future",
                reason_seed=p_index + 20,
                extra_rescheduled=False,
            )
            confirmed_for_dashboard[doc2["doctor_id"]].append(info2)

        # Threshold demo: user3 (GOLD, 2 visits) has a confirmed visit; when
        # marked completed, visits become 3 and loyalty discount activates.
        if patient["email"] == f"user3@{SEED_DOMAIN}":
            threshold_demo = info

        # Many patients also have a cancelled appointment with a cancelled invoice.
        if p_index % 2 == 0 or is_key:
            doc3 = seed_doctors[(p_index * 5 + 2) % len(seed_doctors)]
            add_appointment(
                patient, doc3, "CANCELLED", "future",
                reason_seed=p_index + 30,
                extra_rescheduled=False,
            )

    conn.commit()

    # ------------------------------------------------------------------
    # 5. Persist slot statuses
    # ------------------------------------------------------------------
    booked_ids = [
        slot_id for slot_id, status in slot_status.items() if status == "BOOKED"
    ]
    if booked_ids:
        placeholders = ",".join(["%s"] * len(booked_ids))
        cur.execute(
            f"UPDATE slots SET status = 'BOOKED' WHERE slot_id IN ({placeholders})",
            booked_ids,
        )
        conn.commit()

    for status in slot_status.values():
        counts["slots"][status] += 1

    # ------------------------------------------------------------------
    # 6. Fetch final patients and write TESTING.md
    # ------------------------------------------------------------------
    cur.execute(
        "SELECT patient_id, name, email, insurance_plan_code, completed_visits "
        "FROM patients WHERE email LIKE %s ORDER BY patient_id",
        (f"%@{SEED_DOMAIN}",),
    )
    db_patients = {row["patient_id"]: row for row in cur.fetchall()}
    for patient in patients:
        row = db_patients[patient["patient_id"]]
        patient["plan"] = row["insurance_plan_code"]
        patient["visits"] = row["completed_visits"]

    guide = build_guide(
        today=today,
        patients=patients,
        all_doctors=all_doctors,
        seed_doctors=seed_doctors,
        plans=plans,
        counts=counts,
        slot_count=slot_count,
        high_doc=high_doc,
        mid_doc=mid_doc,
        confirmed_for_dashboard=confirmed_for_dashboard,
        threshold_demo=threshold_demo,
    )
    output_path.write_text(guide, encoding="utf-8")

    cur.close()
    conn.close()

    print("Seeded comprehensive test data:")
    print(f"  doctors added   : {len(seed_doctors)} (total in DB: {len(all_doctors)})")
    print(f"  slots created   : {slot_count}")
    print(f"  patients added  : {len(patients)}")
    print(
        "  appointments    : "
        + ", ".join(f"{k}={v}" for k, v in sorted(counts["appointments"].items()))
    )
    print(
        "  invoices        : "
        + ", ".join(f"{k}={v}" for k, v in sorted(counts["invoices"].items()))
    )
    print(
        "  notifications   : "
        + ", ".join(f"{k}={v}" for k, v in sorted(counts["notifications"].items()))
    )
    print(f"  manual guide    : {output_path}")
    return 0


def md_table(headers, rows):
    lines = [
        "| " + " | ".join(headers) + " |",
        "| " + " | ".join(["---"] * len(headers)) + " |",
    ]
    for row in rows:
        lines.append("| " + " | ".join(str(cell) for cell in row) + " |")
    return "\n".join(lines)


def fmt2(value):
    return f"{Decimal(value):.2f}"


def quote_row(patient, doctor, plans):
    quote = compute_invoice(
        doctor["consultation_fee"], patient["plan"], patient["visits"], plans
    )
    return quote


def build_guide(today, patients, all_doctors, seed_doctors, plans, counts,
                slot_count, high_doc, mid_doc, confirmed_for_dashboard,
                threshold_demo):
    numbered = [p for p in patients if p["kind"] == "numbered"]
    named = [p for p in patients if p["kind"] == "named"]
    by_email = {p["email"]: p for p in patients}
    user55 = by_email[f"user55@{SEED_DOMAIN}"]
    gold_loyal = by_email[f"gold.loyal@{SEED_DOMAIN}"]
    gold_new = by_email[f"gold.new@{SEED_DOMAIN}"]
    threshold_patient = by_email.get(f"user3@{SEED_DOMAIN}")

    def patient_table(rows):
        table = []
        for p in rows:
            loyalty = "YES" if p["visits"] >= LOYALTY_THRESHOLD else "no"
            table.append([
                p["patient_id"],
                p["name"],
                f"`{p['email']}`",
                f"`{SEED_PASSWORD}`",
                p["plan"] or "None",
                p["visits"],
                loyalty,
                p["counts"].get("COMPLETED", 0),
                p["counts"].get("CONFIRMED", 0),
                p["counts"].get("CANCELLED", 0),
            ])
        return md_table(
            ["ID", "Name", "Email", "Password", "Plan", "Visits", "Loyalty",
             "Completed", "Confirmed", "Cancelled"],
            table,
        )

    # Expected quotes for the named scenarios against the high-fee doctor.
    quote_rows = []
    for p in named:
        q = quote_row(p, high_doc, plans)
        quote_rows.append([
            p["name"],
            f"`{p['email']}`",
            p["plan"] or "None",
            p["visits"],
            fmt2(high_doc["consultation_fee"]),
            fmt2(q["loyalty_discount"]),
            fmt2(q["insurance_covered"]),
            fmt2(q["booking_fee"]),
            f"**{fmt2(q['total'])}**",
        ])
    quote_table = md_table(
        ["Scenario", "Email", "Plan", "Visits", "Fee", "Loyalty",
         "Insurance", "Booking fee", "Total EGP"],
        quote_rows,
    )

    # Expected quote examples for user55.
    user55_quotes = []
    for doc in (mid_doc, high_doc):
        q = quote_row(user55, doc, plans)
        user55_quotes.append(
            f"| {doc['name']} (ID {doc['doctor_id']}, {doc['specialty']}, "
            f"fee {fmt2(doc['consultation_fee'])}) | "
            f"{fmt2(q['loyalty_discount'])} | {fmt2(q['insurance_covered'])} | "
            f"{fmt2(q['booking_fee'])} | **{fmt2(q['total'])}** |"
        )
    user55_quote_table = "\n".join([
        "| Doctor | Loyalty discount | Insurance covered | Booking fee | Total EGP |",
        "| --- | --- | --- | --- | --- |",
        *user55_quotes,
    ])

    # User55 appointment/invoice details.
    user55_rows = []
    for appt in user55["appointments"]:
        user55_rows.append([
            appt["appointment_id"],
            appt["doctor_name"],
            appt["specialty"],
            appt["slot_date"],
            appt["start_time"][:5],
            appt["reason"],
            appt["status"],
            appt["invoice_status"],
            fmt2(appt["consultation_fee"]),
            fmt2(appt["loyalty_discount"]),
            fmt2(appt["insurance_covered"]),
            fmt2(appt["booking_fee"]),
            f"**{fmt2(appt['total'])}**",
        ])
    user55_table = md_table(
        ["Appt", "Doctor", "Specialty", "Date", "Time", "Reason", "Status",
         "Invoice", "Fee", "Loyalty", "Insurance", "Booking", "Total"],
        user55_rows,
    )

    # Gold loyal manual example.
    gl_quote = quote_row(gold_loyal, high_doc, plans)
    gl_mid_quote = quote_row(gold_loyal, mid_doc, plans)

    # Doctor dashboard table (seeded doctors with confirmed appointments).
    doc_rows = []
    for doc in seed_doctors:
        confirmed = confirmed_for_dashboard.get(doc["doctor_id"], [])
        next_date = ""
        sample_patient = ""
        if confirmed:
            # Pick the date with the most confirmed appointments for a useful demo.
            date_counts = Counter(item["slot"]["slot_date"] for item in confirmed)
            next_date = sorted(date_counts.items(), key=lambda x: (-x[1], x[0]))[0][0]
            sample = next(
                item for item in confirmed
                if item["slot"]["slot_date"] == next_date
            )
            sample_patient = (
                f"{sample['patient']['name']} (`{sample['patient']['email']}`)"
            )
            url = (
                f"`{APP_URL}/doctor-dashboard?doctorId={doc['doctor_id']}"
                f"&date={next_date}`"
            )
        else:
            url = f"`{APP_URL}/doctor-dashboard?doctorId={doc['doctor_id']}`"
        doc_rows.append([
            doc["doctor_id"],
            doc["name"],
            doc["specialty"],
            doc["room"],
            fmt2(doc["consultation_fee"]),
            len(confirmed),
            next_date or "any",
            url,
            sample_patient or "—",
        ])
    doc_table = md_table(
        ["ID", "Doctor", "Specialty", "Room", "Fee EGP", "Confirmed",
         "Sample date", "Dashboard URL", "Sample patient"],
        doc_rows,
    )

    all_doctor_rows = []
    for doc in all_doctors:
        all_doctor_rows.append([
            doc["doctor_id"],
            doc["name"],
            doc["specialty"],
            doc["room"],
            fmt2(doc["consultation_fee"]),
            "seeded" if doc["seeded"] else "sample (original 5)",
        ])
    all_doctor_table = md_table(
        ["ID", "Doctor", "Specialty", "Room", "Fee EGP", "Source"],
        all_doctor_rows,
    )

    threshold_text = ""
    if threshold_demo and threshold_patient:
        doc = threshold_demo["doctor"]
        slot = threshold_demo["slot"]
        threshold_text = f"""
### Loyalty threshold demo (mark completed in the dashboard)

- Patient: **{threshold_patient['name']}** — `{threshold_patient['email']}` / `{SEED_PASSWORD}`
  (ID {threshold_patient['patient_id']}, plan **{threshold_patient['plan']}**,
  currently **{threshold_patient['visits']}** completed visits)
- Confirmed appointment **#{threshold_demo['appointment_id']}** with
  **{doc['name']}** (doctor ID **{doc['doctor_id']}**), slot **{slot['slot_date']}**
  at **{slot['start_time'][:5]}**.
- Steps:
  1. Log in as `{threshold_patient['email']}` first (any patient session opens the dashboard).
  2. Open `{APP_URL}/doctor-dashboard?doctorId={doc['doctor_id']}&date={slot['slot_date']}`.
  3. Click **Mark completed** on appointment #{threshold_demo['appointment_id']}.
  4. Log in again as `{threshold_patient['email']}` (or re-check `/api/patients/{threshold_patient['patient_id']}`)
     and verify `completed_visits` changes from {threshold_patient['visits']} to {threshold_patient['visits'] + 1}.
  5. Generate a new quote with a GOLD doctor: the 10% loyalty discount should now appear.
"""
    else:
        threshold_text = "\n### Loyalty threshold demo\n\n(Not available in this seed.)\n"

    plan_counts = Counter(p["plan"] or "None" for p in patients)
    visit_counts = Counter(p["visits"] for p in patients)
    loyalty_count = sum(1 for p in patients if p["visits"] >= LOYALTY_THRESHOLD)

    now = datetime.now().strftime("%Y-%m-%d %H:%M")

    guide = f"""# MediBook — Manual Testing Guide & Seeded Test Data

_Generated by `scripts/seed-testing-data.py` on {now}._

This file is regenerated whenever you run **Testing → Generate & seed fake data**
in `./manage-medibook.sh` (or `./manage-medibook.sh seed`). It lists the exact
emails, passwords, patient IDs, doctor IDs, and expected billing numbers
currently in the database so you can copy them straight into the web app or API.

> **All seeded patients use the same password: `{SEED_PASSWORD}`**
> Seeded emails end with `@{SEED_DOMAIN}`.
> Seeded doctors have rooms starting with `{SEED_ROOM_PREFIX}`.
> Re-running the seed replaces only these seeded records; the original 5
> sample doctors, `noura/omar/salma@example.com` Postman patients, and other
> data are left alone.

---

## 1. Environment & quick links

| Item | Value |
| --- | --- |
| Web app login | `{APP_URL}/login.jsp` |
| Web app home after login | `{APP_URL}/doctors` |
| My visits / invoices | `{APP_URL}/my-appointments` |
| Doctor dashboard | `{APP_URL}/doctor-dashboard` |
| Patient Service | `{PATIENT_URL}` |
| Doctor & Schedule Service | `{DOCTOR_URL}` |
| Billing Service | `{BILLING_URL}` |
| Appointment Service | `{APPOINTMENT_URL}` |
| Notification Service | `{NOTIFICATION_URL}` |
| Database | `localhost:3306` / `{DB_NAME}` / `clinic_user` / `clinic_pass` (see `database/README.md`) |

**Important note about doctors:** this project has **no separate doctor login**.
The doctor dashboard uses the current patient session. To open it, first log in
as any seeded patient (for example `gold.loyal@{SEED_DOMAIN}` / `{SEED_PASSWORD}`),
then open the dashboard URL for the doctor ID and date listed in section 5.

---

## 2. Seeded data at a glance

| Entity | Counts |
| --- | --- |
| Doctors | {len(all_doctors)} total = {len(all_doctors) - len(seed_doctors)} original sample + {len(seed_doctors)} seeded (`{SEED_ROOM_PREFIX}*` rooms) |
| Seeded slots | {slot_count} total — AVAILABLE: {counts['slots'].get('AVAILABLE', 0)}, BOOKED: {counts['slots'].get('BOOKED', 0)} |
| Seeded patients | {len(patients)} = {len(numbered)} numbered (`user1`..`user60`) + {len(named)} named scenarios |
| Patients by plan | None: {plan_counts.get('None', 0)}, BASIC: {plan_counts.get('BASIC', 0)}, GOLD: {plan_counts.get('GOLD', 0)}, STAFF: {plan_counts.get('STAFF', 0)} |
| Completed-visit distribution | {", ".join(f"{v} visit(s): {c}" for v, c in sorted(visit_counts.items()))} |
| Loyalty-active patients | {loyalty_count} patients have 3+ completed visits (10% discount applies) |
| Appointments | CONFIRMED: {counts['appointments'].get('CONFIRMED', 0)}, COMPLETED: {counts['appointments'].get('COMPLETED', 0)}, CANCELLED: {counts['appointments'].get('CANCELLED', 0)} |
| Invoices | ISSUED: {counts['invoices'].get('ISSUED', 0)}, CANCELLED: {counts['invoices'].get('CANCELLED', 0)} |
| Notifications | {", ".join(f"{k}: {v}" for k, v in sorted(counts['notifications'].items()))} |

### Seeded slots

- Future dates (relative to {today.isoformat()}): {", ".join(str(today + timedelta(days=o)) for o in FUTURE_OFFSETS)} at {", ".join(t[:5] for t in FUTURE_TIMES)}
- Past dates (for completed history): {", ".join(str(today - timedelta(days=o)) for o in PAST_OFFSETS)} at {", ".join(t[:5] for t in PAST_TIMES)}
- Every seeded doctor has a full grid of past and future slots. Slots used by
  CONFIRMED/COMPLETED appointments are `BOOKED`; slots from CANCELLED
  appointments and all unused slots are `AVAILABLE`.

---

## 3. Manual test scenario 1 — login as GOLD (copy & paste)

**Copy this email and password into `{APP_URL}/login.jsp`:**

- Email: **`gold.loyal@{SEED_DOMAIN}`**
- Password: **`{SEED_PASSWORD}`**

Account details: **Gold Loyal** (patient ID {gold_loyal['patient_id']}), plan
**GOLD**, **{gold_loyal['visits']}** completed visits → 10% loyalty discount is active.

Suggested manual flow:

1. Log in with the credentials above.
2. Click **Doctors** → choose **{high_doc['name']}** ({high_doc['specialty']},
   fee **{fmt2(high_doc['consultation_fee'])} EGP**, room {high_doc['room']}) →
   choose any available slot.
3. The booking quote page should show:
   - Consultation fee: **{fmt2(high_doc['consultation_fee'])} EGP**
   - Loyalty discount: **-{fmt2(gl_quote['loyalty_discount'])} EGP**
   - Insurance covered: **-{fmt2(gl_quote['insurance_covered'])} EGP** (GOLD 80%, capped at 500)
   - Booking fee: **{fmt2(gl_quote['booking_fee'])} EGP**
   - Total to pay: **{fmt2(gl_quote['total'])} EGP**
4. With **{mid_doc['name']}** (fee {fmt2(mid_doc['consultation_fee'])} EGP) the
   expected total is **{fmt2(gl_mid_quote['total'])} EGP**
   (loyalty {fmt2(gl_mid_quote['loyalty_discount'])} + insurance
   {fmt2(gl_mid_quote['insurance_covered'])}).

Copy-paste API equivalent:

```bash
curl -s -X POST {PATIENT_URL}/api/patients/login \\
  -H 'Content-Type: application/json' \\
  -d '{{"email":"gold.loyal@{SEED_DOMAIN}","password":"{SEED_PASSWORD}"}}'

curl -s -X POST {BILLING_URL}/api/billing/quote \\
  -H 'Content-Type: application/json' \\
  -d '{{"patient_id":{gold_loyal['patient_id']},"doctor_id":{high_doc['doctor_id']}}}'
```

---

## 4. Manual test scenario 2 — login as user55 (GOLD tier + bills)

**Copy this email and password:**

- Email: **`user55@{SEED_DOMAIN}`**
- Password: **`{SEED_PASSWORD}`**

Account details: **{user55['name']}** (patient ID **{user55['patient_id']}**),
plan **GOLD**, **{user55['visits']}** completed visits → loyalty discount active.

Steps:

1. Log in at `{APP_URL}/login.jsp`.
2. Open **My visits** (`{APP_URL}/my-appointments`) to see his appointments,
   statuses, and invoice totals.
3. To test a new quote, open **Doctors**, choose one of the doctors below, and
   pick an available slot.

Expected quotes for user55:

{user55_quote_table}

User55's seeded appointments and invoices:

{user55_table}

Copy-paste API test for user55:

```bash
curl -s -X POST {BILLING_URL}/api/billing/quote \\
  -H 'Content-Type: application/json' \\
  -d '{{"patient_id":{user55['patient_id']},"doctor_id":{mid_doc['doctor_id']}}}'

curl -s "{APPOINTMENT_URL}/api/patients/{user55['patient_id']}/appointments"
curl -s "{BILLING_URL}/api/billing/invoices/{user55['appointments'][0]['appointment_id']}"
```

---

## 5. Manual test scenario 3 — doctor dashboard ("doctor credentials")

Reminder: there is no doctor password. Log in as a patient first, then open a
doctor dashboard URL below. The **Doctor desk** link in the navbar opens the
dashboard for the first doctor; use the URLs here to jump straight to a seeded
doctor and a date that has **CONFIRMED** appointments ready to mark completed.

- Step 1: log in as **`gold.loyal@{SEED_DOMAIN}`** / **`{SEED_PASSWORD}`**
  (or any patient).
- Step 2: copy one of the dashboard URLs below into the browser.
- Step 3: click **Mark completed** on a CONFIRMED appointment. The patient's
  loyalty counter increments and a COMPLETED notification is added.

{doc_table}

Full doctor list (original sample doctors + seeded doctors):

{all_doctor_table}
{threshold_text}
---

## 6. Manual test scenario 4 — every named billing scenario

All named accounts use password **`{SEED_PASSWORD}`**. Expected quotes below
use **{high_doc['name']}** (doctor ID **{high_doc['doctor_id']}**, fee
**{fmt2(high_doc['consultation_fee'])} EGP**, room {high_doc['room']}) so plan
caps (GOLD 500, STAFF 300, BASIC 200) are exercised.

{quote_table}

You can also log in with each email and verify the quote page matches these
numbers. For API tests:

```bash
curl -s -X POST {BILLING_URL}/api/billing/quote \\
  -H 'Content-Type: application/json' \\
  -d '{{"patient_id":{gold_new['patient_id']},"doctor_id":{high_doc['doctor_id']}}}'
```

### Named scenario accounts

{patient_table(named)}

---

## 7. All numbered accounts (`user1`..`user60`)

Password for every account: **`{SEED_PASSWORD}`**.

{patient_table(numbered)}

---

## 8. Postman collection & automated tests

The manager has a dedicated **Testing** section:

```bash
./manage-medibook.sh
# choose: 4) Testing
```

Or run the commands directly from the project root:

```bash
# 1) Postman collection (the manager cleans old noura/omar/salma test data first)
npx --yes newman run postman/medibook-24.postman_collection.json

# 2) Smoke test (uses the same Postman test accounts; run cleanup first if rerunning)
./scripts/smoke-test.sh

# 3) Offline billing formula check
services/billing-service/.venv/bin/python scripts/verify-billing-formula.py
```

Postman test accounts are separate from the seeded `@{SEED_DOMAIN}` accounts:
`noura@example.com` (self-pay), `omar@example.com` (BASIC), and
`salma@example.com` (GOLD), all with password `{SEED_PASSWORD}`. Use
**Testing → Clean up Postman / smoke-test data** (or let the Postman runner do
it automatically) before rerunning those tests.

### Useful manual API checks

```bash
# Health of all five services
for port in 5001 5002 5003 5004 5005; do
  curl -s "http://localhost:$port/health"; echo
done

# List seeded doctors
curl -s {DOCTOR_URL}/api/doctors | jq

# List user55's notifications (EMAIL + SMS)
curl -s "{NOTIFICATION_URL}/api/notifications?patient_id={user55['patient_id']}" | jq
```

---

## 9. Re-seeding and cleanup

```bash
# Re-seed via the manager (cleans old seeded rows first, then regenerates this file)
./manage-medibook.sh seed

# Or through the menu:
./manage-medibook.sh
#   4) Testing
#   4) Generate & seed comprehensive fake data + write TESTING.md
#   7) Clean up seeded fake data
```

The seed cleanup only removes:
- patients whose email ends in `@{SEED_DOMAIN}`
- doctors whose room starts with `{SEED_ROOM_PREFIX}`
- slots, appointments, invoices, and notifications belonging to those records

It never removes the original 5 sample doctors, the Postman test accounts, or
any data you created manually with other emails.
"""
    for p in patients:
        p.pop("appointments", None)
    return guide


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--cleanup-sql", action="store_true",
                       help="Print SQL that removes the seeded fake data")
    group.add_argument("--seed", action="store_true",
                       help="Insert seeded fake data and write TESTING.md")
    parser.add_argument("--output", default=str(DEFAULT_OUTPUT),
                        help="Output markdown path (default: TESTING.md)")
    args = parser.parse_args()

    if args.cleanup_sql:
        sys.stdout.write(cleanup_sql())
        return 0

    try:
        return seed(Path(args.output))
    except mysql.connector.Error as exc:
        print(f"Database error: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
