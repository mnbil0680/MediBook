# MediBook-24 — Phase 2 + 3 evidence

Date: 2026-12-14
Baseline commit: `dfbfe70` (`Lock down the API contract`)
Team: `T = 24` → clinic `MediBook-24`, booking fee `44.00 EGP`, loyalty
threshold `3` completed visits, loyalty discount flat `10%`.

The verification run used the repository code with an isolated MySQL instance
on port `3307` and a temporary Tomcat base on port `8090`, so the documented
deployment defaults (`3306` and `8080`) were not disturbed. The database was
recreated from `database/schema.sql` + `database/sample_data.sql` before the
smoke and Postman runs.

## Build and JSP compilation

```text
mvn -q -DskipTests package
BUILD SUCCESS

JspC (Jasper) precompiled every JSP:
Generation completed with [0] errors
```

Compiled JSPs include `book.jsp`, `confirmation.jsp`, `my-appointments.jsp`,
`reschedule.jsp`, `doctor.jsp`, and `error.jsp` in addition to the Phase 1 pages.

## Health checks

All five services answered `GET /health` with HTTP 200 and `"status": "UP"`:

```json
{"service":"appointment","status":"UP"}
{"service":"doctor","status":"UP"}
{"service":"billing","status":"UP"}
{"service":"patient","status":"UP"}
{"service":"notification","status":"UP"}
```

Full output: [`health-check.log`](health-check.log).

## Billing formula (8 verified cases)

`python3 scripts/verify-billing-formula.py` passed every documented case. Money
fields are Python/JSON numbers, never strings.

| Case | Visits | Plan | Fee | Loyalty | Insurance | Booking | Total |
|---|---:|---|---:|---:|---:|---:|---:|
| Gold, loyal | 5 | GOLD | 600.00 | 60.00 | 432.00 | 44.00 | **152.00** |
| Gold below threshold | 2 | GOLD | 600.00 | 0.00 | 480.00 | 44.00 | **164.00** |
| Gold, loyal | 4 | GOLD | 300.00 | 30.00 | 216.00 | 44.00 | **98.00** |
| Basic | 0 | BASIC | 350.00 | 0.00 | 175.00 | 44.00 | **219.00** |
| Basic cap | 0 | BASIC | 600.00 | 0.00 | 200.00 | 44.00 | **444.00** |
| No plan | 0 | none | 400.00 | 0.00 | 0.00 | 44.00 | **444.00** |
| Staff | 3 | STAFF | 250.00 | 25.00 | 225.00 | 44.00 | **44.00** |
| Staff cap | 3 | STAFF | 600.00 | 60.00 | 300.00 | 44.00 | **284.00** |

The loyalty discount is flat (10% when `completed_visits >= 3`, otherwise 0).
Insurance applies to the fee after loyalty and is capped by `max_coverage`. The
booking fee is added last and is never insured.

Full output: [`billing-formula.log`](billing-formula.log).

## Smoke test

`./scripts/smoke-test.sh` completed with **69 passed, 0 failed**. It covered:

- all five health endpoints;
- doctor and available-slot discovery;
- API registration/login for the three documented patients;
- numeric money for self-pay and GOLD quotes;
- rejection of booking without `reason` (400, standard envelope);
- booking, numeric invoice, and notification `SENT`;
- listing by `patient_id`, by `doctor_id + date`, and through the Patient proxy;
- rejection of an appointment query with no filter (400);
- `{"logged": 2}` and both EMAIL + SMS rows;
- F2 reschedule, old-slot release, completed visit, and invalid repeat transitions;
- cancellation, slot release, invoice `CANCELLED`, and a 409 repeat;
- 404/400/409 standard errors and an unsupported notification type;
- web login, `book.jsp` quote rendering, and `my-appointments.jsp` rendering.

Full output: [`health-check.log`](health-check.log) (the smoke run was saved here).

A dependency outage was also verified separately: with Patient Service stopped,
`POST /api/billing/quote` returned HTTP 503 with
`{"error":{"code":"SERVICE_UNAVAILABLE","message":"Patient Service is unavailable"}}`.
Output: [`503-response.log`](503-response.log).

The booking compensation path was verified with Billing Service stopped. Booking
returned HTTP 503, the inserted appointment remained `CANCELLED`, and the
reserved slot returned to `AVAILABLE`, so no orphan booking was left behind.
Output: [`booking-compensation.log`](booking-compensation.log).

## Postman / Newman

The updated collection was executed with Newman:

```text
requests:             51
test-scripts:         49
prerequest-scripts:    1
assertions:           99
failed:                0
```

The collection includes one request per Phase 2/3 endpoint (plus the retained
aliases), numeric-money assertions, reschedule, completion, and the new error
cases. Full output: [`postman-newman.log`](postman-newman.log).

## Notification fan-out

The Notification Service terminal printed one EMAIL and one SMS for each send.
Example from the completed Postman run:

```text
EMAIL TO: noura@example.com
Subject: [MediBook-24] Appointment #1 confirmed
Body: Dear Noura Self Pay, your appointment with Dr. Mona Khaled is on 2026-12-27 at 10:00, room A-101. Amount due: 644.00 EGP.
SMS TO: 01012345678 | MediBook-24: Appt #1 confirmed 2026-12-27 10:00. Pay 644.00 EGP.

EMAIL TO: noura@example.com
Subject: [MediBook-24] Appointment #1 rescheduled
Body: Dear Noura Self Pay, your appointment with Dr. Mona Khaled is on 2026-12-27 at 10:30, room A-101.
SMS TO: 01012345678 | MediBook-24: Appt #1 rescheduled 2026-12-27 10:30.

EMAIL TO: noura@example.com
Subject: [MediBook-24] Appointment #2 cancelled
Body: Dear Noura Self Pay, your appointment with Dr. Mona Khaled is on 2026-12-27 at 10:00, room A-101.
SMS TO: 01012345678 | MediBook-24: Appt #2 cancelled 2026-12-27 10:00.
```

For `CONFIRMED`, Billing was called and the total was included. For
`CANCELLED`, `COMPLETED`, and `RESCHEDULED`, step 4 is skipped and no invoice
amount is printed.

## Service ownership check

Appointment Service queries only the `appointments` table. For every list row
and for `GET /api/appointments/{id}`, it enriches the response by calling
Doctor & Schedule `GET /api/slots/{slot_id}`; the F1 `date` filter and sorting
are applied to those API results. There is no `JOIN slots` in the Appointment
Service, so the table-ownership rule is preserved.

## Web flow observations


| Check | Result |
|---|---|
| `POST /login` | 302 to `/doctors`, session stored |
| `GET /slots?doctorId=1` | 200, available slots rendered |
| `GET /quote?doctorId=1&slotId=3` | 200, `book.jsp` shows fee/loyalty/insurance/booking/total |
| `POST /book` with reason | 200, `confirmation.jsp` shows appointment number, CONFIRMED, total, EMAIL + SMS sent |
| `POST /book` without reason | 200 `book.jsp` with inline “reason is required” validation |
| `GET /my-appointments` | 200, CONFIRMED/COMPLETED/CANCELLED rows with totals |
| `POST /cancel` | 302, notice, slot AVAILABLE, invoice CANCELLED |
| `GET /doctor-dashboard?doctorId=1&date=2026-12-27` | 200, F1 day view |
| `POST /doctor/complete` | 302, patient `completed_visits` incremented |
| `GET /reschedule?appointmentId=…` | 200, only other AVAILABLE slots offered |
| `POST /reschedule` | 302, appointment moved, old slot released, invoice unchanged, RESCHEDULED notifications |
| `GET /quote?doctorId=1&slotId=4` when booked | 409 to `error.jsp` with `SLOT_NOT_AVAILABLE`, no stack trace |
| `GET /slots?doctorId=999` | 404 to `error.jsp` with `NOT_FOUND`, no stack trace |

## Notes / limitations

- Notification delivery is simulated: it prints to the service terminal and
  stores both rows in `notification_log`; no real email/SMS gateway is called.
- The web app uses server-side sessions; there is no token exchange between
  services.
- Completion is orchestrated across Appointment → Patient → Notification. It is
  not a distributed transaction; a Patient Service outage during completion
  returns 503 and the loyalty update must be retried.
- Payments are collected at the clinic; the invoice is not paid online.
