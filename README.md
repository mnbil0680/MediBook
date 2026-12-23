<p align="center">
  <img src="screenshots/medibook.webp" alt="MediBook-24 banner — Find the right clinic specialist in minutes" width="100%">
</p>

<h1 align="center">MediBook-24 — Clinic Appointment System</h1>

<p align="center">
  <strong>IS434 Service-Oriented Architecture</strong> · SOA Project — Clinic Appointment System<br>
  <strong>Team T = 24</strong> · <strong>Clinic:</strong> MediBook-24 · <strong>Booking fee:</strong> 44.00 EGP
</p>

<p align="center">
  <a href="https://github.com/mnbil0680/MediBook"><img src="https://img.shields.io/badge/GitHub-Repository-181717?style=for-the-badge&amp;logo=github&amp;logoColor=white" alt="GitHub repository"></a>
  <a href="https://gitdiagram.com/mnbil0680/medibook/"><img src="https://img.shields.io/badge/GitDiagram-Interactive%20Architecture-6C47FF?style=for-the-badge&amp;logo=diagramsdotnet&amp;logoColor=white" alt="Interactive architecture diagram on GitDiagram"></a>
  <a href="docs/architecture.svg"><img src="https://img.shields.io/badge/Architecture-SVG%20Diagram-0B7285?style=for-the-badge&amp;logo=svg&amp;logoColor=white" alt="Local architecture diagram SVG"></a>
</p>

## Tech Stack

<p align="center">
  <img src="https://img.shields.io/badge/Python-3.10%2B-3776AB?style=for-the-badge&amp;logo=python&amp;logoColor=white" alt="Python 3.10+">
  <img src="https://img.shields.io/badge/Flask-3.1-000000?style=for-the-badge&amp;logo=flask&amp;logoColor=white" alt="Flask 3.1">
  <img src="https://img.shields.io/badge/MySQL-8.0-4479A1?style=for-the-badge&amp;logo=mysql&amp;logoColor=white" alt="MySQL 8.0">
  <img src="https://img.shields.io/badge/Java-17-ED8B00?style=for-the-badge&amp;logo=openjdk&amp;logoColor=white" alt="Java 17">
  <img src="https://img.shields.io/badge/JSP%20%2B%20Jakarta%20Servlets-6C757D?style=for-the-badge&amp;logo=openjdk&amp;logoColor=white" alt="JSP and Jakarta Servlets">
  <img src="https://img.shields.io/badge/Apache%20Tomcat-10.5-F8DC75?style=for-the-badge&amp;logo=apachetomcat&amp;logoColor=black" alt="Apache Tomcat 10.5">
  <img src="https://img.shields.io/badge/Maven-3.9-C71A36?style=for-the-badge&amp;logo=apachemaven&amp;logoColor=white" alt="Maven 3.9">
  <img src="https://img.shields.io/badge/HTML5-E34F26?style=for-the-badge&amp;logo=html5&amp;logoColor=white" alt="HTML5">
  <img src="https://img.shields.io/badge/CSS3-1572B6?style=for-the-badge&amp;logo=css&amp;logoColor=white" alt="CSS3">
  <img src="https://img.shields.io/badge/JavaScript-F7DF1E?style=for-the-badge&amp;logo=javascript&amp;logoColor=black" alt="JavaScript">
  <img src="https://img.shields.io/badge/REST%20%2F%20JSON-00A86B?style=for-the-badge&amp;logo=json&amp;logoColor=white" alt="REST APIs with JSON">
  <img src="https://img.shields.io/badge/DBeaver-Database%20Client-382923?style=for-the-badge&amp;logo=dbeaver&amp;logoColor=white" alt="DBeaver database client">
  <img src="https://img.shields.io/badge/Postman%20%2B%20Newman-API%20Testing-FF6C37?style=for-the-badge&amp;logo=postman&amp;logoColor=white" alt="Postman and Newman API testing">
</p>

## Screenshots

<p align="center"><em>Patient portal, booking flow, doctor dashboard, visit history, and the MySQL database.</em></p>

| | |
|:---:|:---:|
| <img src="screenshots/01-login.png" alt="MediBook-24 patient sign-in page" width="100%"> | <img src="screenshots/02-register.png" alt="MediBook-24 patient registration page" width="100%"> |
| **Sign in** | **Patient registration** |
| <img src="screenshots/03-doctors.png" alt="Doctor directory with specialty filters" width="100%"> | <img src="screenshots/04-slots.png" alt="Available appointment slots grouped by date" width="100%"> |
| **Doctor directory** | **Available slots** |
| <img src="screenshots/myvisits.png.jpg" alt="My visits page with invoice total and visit status" width="100%"> | <img src="screenshots/doctor-dashboard.png" alt="Doctor dashboard day view with F1 filtering and appointment completion" width="100%"> |
| **My visits** | **Doctor dashboard (F1)** |

<p align="center">
  <img src="screenshots/database.jpg" alt="MySQL clinic_system database in DBeaver showing the appointments table" width="85%">
</p>

<p align="center"><em>MySQL <code>clinic_system</code> database in DBeaver</em></p>

---

## 1. Team members

| Student ID | Name |
|---|---|
| 20230157 | زياد على العزب محمد |
| 20230365 | محمد ياسر اسماعيل السيد وهبى |
| 20230522 | عبد الله عادل عيد شعراوى |
| 20230598 | احمد محمد محمود احمد |
| 20231104 | عبد الله محمد فكرى صديق |
| 20231219 | محمد نبيل محمد ابو سريع قاسم |

Every student commits their own work to the team GitHub repository. The commit history shows who built what.

---

## 2. Team parameters for T = 24

| Parameter | Value for T = 24 |
|---|---|
| Clinic name | MediBook-24 |
| Booking fee | 20 + 24 = **44.00 EGP** |
| Loyalty threshold | 3 + (24 mod 3) = **3 completed visits** |
| Loyalty discount | **10%** |

These values are kept in **one constant** in each Flask service’s `config.py` and in the JSP app’s `config.properties` or constants class.

The booking fee is **never covered by insurance**.

---

## 3. Architecture

MediBook-24 is split into:

- **One Java JSP + Jakarta Servlet web application** on Apache Tomcat, port **8080**. It is the UI and API gateway.
- **Five Python Flask microservices**, each owning one business area and running on its own port.
- **One MySQL 8.0 database:** `clinic_system`.

Services communicate only through **REST APIs with JSON**. No service reads another service’s tables.

### Architecture diagram

[![Open the interactive architecture diagram on GitDiagram](https://img.shields.io/badge/GitDiagram-Open%20Interactive%20Diagram-6C47FF?style=for-the-badge&logo=diagramsdotnet&logoColor=white)](https://gitdiagram.com/mnbil0680/medibook/)

<p align="center">
  <a href="https://gitdiagram.com/mnbil0680/medibook/">
    <img src="docs/architecture.svg" alt="MediBook-24 architecture diagram" width="100%">
  </a>
</p>

Interactive repository diagram: <https://gitdiagram.com/mnbil0680/medibook/>

### Ports

| Part | Technology | Port |
|---|---|---|
| Web app (UI + API gateway) | Java JSP + Jakarta Servlets on Tomcat 10.x | 8080 |
| Appointment Service | Python / Flask | 5001 |
| Doctor & Schedule Service | Python / Flask + MySQL | 5002 |
| Billing Service | Python / Flask + MySQL | 5003 |
| Patient Service | Python / Flask + MySQL | 5004 |
| Notification Service | Python / Flask + MySQL | 5005 |
| Database | MySQL 8.0, database `clinic_system` | 3306 |

### Service responsibilities and table ownership

| Service | Owns tables |
|---|---|
| Doctor & Schedule (5002) | `doctors`, `slots` |
| Patient (5004) | `patients` |
| Appointment (5001) | `appointments` |
| Billing (5003) | `insurance_plans`, `invoices` |
| Notification (5005) | `notification_log` |

The Appointment Service coordinates booking, cancellation, completion, and rescheduling by calling the other services. Notification fans out to Appointment, Patient, Doctor & Schedule (twice, for the doctor and the slot), and Billing (for CONFIRMED messages only) before printing the simulated EMAIL and SMS.

---

## 4. Repository structure

```text
MediBook/
  README.md
  manage-medibook.sh          # full-stack manager (frontend, services, DB, testing)
  TESTING.md                  # generated manual testing guide + seeded credentials
  screenshots/                # README banner and application screenshots
  database/
    README.md
    schema.sql
    sample_data.sql
    clinic_user.sql
  services/
    appointment-service/       # Flask, port 5001
    doctor-schedule-service/   # Flask, port 5002
    billing-service/           # Flask, port 5003
    patient-service/           # Flask, port 5004
    notification-service/      # Flask, port 5005
  web-app/                     # JSP + Jakarta Servlets, Tomcat 8080
  postman/
    medibook-24.postman_collection.json
  docs/
    architecture.svg
    evidence/
      health-check.log
      503-response.log
      booking-compensation.log
      billing-formula.log
      postman-newman.log
      phase-2-3-evidence.md
  scripts/
    smoke-test.sh
    verify-billing-formula.py
    seed-testing-data.py
```

---

## 5. Database setup

One database is used: `clinic_system`. Each table is owned by exactly one service, no service reads another service’s tables, and foreign keys exist only inside a service boundary.

### Tables

| Table | Owning service |
|---|---|
| `doctors` | Doctor & Schedule Service |
| `slots` | Doctor & Schedule Service |
| `patients` | Patient Service |
| `appointments` | Appointment Service |
| `insurance_plans` | Billing Service |
| `invoices` | Billing Service |
| `notification_log` | Notification Service |

### Load the schema and sample data

```bash
mysql -u root -p < database/schema.sql
mysql -u root -p < database/sample_data.sql
mysql -u root -p < database/clinic_user.sql
```

Database credentials, CLI access, and DBeaver connection steps are documented in
[`database/README.md`](database/README.md).

The sample data provides:

- 5 doctors
- 20 available slots (4 per doctor)
- Insurance plans `BASIC`, `GOLD`, and `STAFF`

Patients are **not** inserted with SQL. They are created through `POST /api/patients/register` so that passwords are hashed by the Patient Service.

### Test patients

Create these through the API (also available as Postman requests):

| Patient | Insurance | Email | Password |
|---|---|---|---|
| Self-pay | none | `noura@example.com` | `secret123` |
| Basic insurance | `BASIC` | `omar@example.com` | `secret123` |
| Gold insurance | `GOLD` | `salma@example.com` | `secret123` |

### Limited database user

```sql
CREATE USER IF NOT EXISTS 'clinic_user'@'localhost' IDENTIFIED BY 'clinic_pass';
GRANT SELECT, INSERT, UPDATE ON clinic_system.* TO 'clinic_user'@'localhost';
FLUSH PRIVILEGES;
```

The application only needs `SELECT`, `INSERT`, and `UPDATE`. Passwords are stored with `werkzeug.security.generate_password_hash` and are never returned by any endpoint.

---

## 6. Running the project

### Prerequisites

- Python 3.10+
- MySQL 8.0
- Java 17+ and Maven 3.9+
- Apache Tomcat 10.x
- `curl` and `jq` (used by the smoke test)

### 1. Load the database

```bash
mysql -u root -p < database/schema.sql
mysql -u root -p < database/sample_data.sql
mysql -u root -p < database/clinic_user.sql
```

### 2. Start the five Flask services

Use one terminal per service. Example for the Appointment Service:

```bash
cd services/appointment-service
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python app.py
```

Repeat for `doctor-schedule-service`, `billing-service`, `patient-service`, and `notification-service`. Each service listens on its fixed port (`5001`–`5005`).

The default configuration connects to `clinic_user` / `clinic_pass` on
`localhost:3306`. To use different values, export the environment variables
shown below before starting a service.

### 3. Build and deploy the web app

```bash
cd web-app
mvn clean package
sudo cp target/medibook.war /var/lib/tomcat10/webapps/
sudo systemctl restart tomcat10
```

Or use the full-stack manager (frontend, Flask services, MySQL, DBeaver):

```bash
./manage-medibook.sh
```

Then open <http://localhost:8080/medibook/>.

### 4. Verify the services

```bash
curl http://localhost:5001/health
curl http://localhost:5002/health
curl http://localhost:5003/health
curl http://localhost:5004/health
curl http://localhost:5005/health
```

Or run the full smoke test:

```bash
./scripts/smoke-test.sh
```

### Configuration locations

| What | Where |
|---|---|
| Team number `T` and clinic parameters | each service’s `config.py` and `web-app/src/main/resources/config.properties` |
| Database host/user/password | each service’s `config.py` (environment variables override defaults) |
| Service-to-service URLs | each service’s `config.py` |
| Web app service URLs and timeout | `web-app/src/main/resources/config.properties` (`ServiceConfig.java` reads them) |

Important environment variables:

| Variable | Default | Used by |
|---|---|---|
| `TEAM_NUMBER` | `24` | all services and web app |
| `DB_HOST` | `localhost` | Flask services |
| `DB_PORT` | `3306` | Flask services |
| `DB_USER` | `clinic_user` | Flask services |
| `DB_PASSWORD` | `clinic_pass` | Flask services |
| `DB_NAME` | `clinic_system` | Flask services |
| `APPOINTMENT_SERVICE_URL` | `http://localhost:5001` | web app, notification, patient |
| `DOCTOR_SERVICE_URL` | `http://localhost:5002` | appointment, billing, notification, web app |
| `BILLING_SERVICE_URL` | `http://localhost:5003` | appointment, patient, notification |
| `PATIENT_SERVICE_URL` | `http://localhost:5004` | appointment, billing, notification, web app |
| `NOTIFICATION_SERVICE_URL` | `http://localhost:5005` | appointment |

---

## 7. API overview

Every service exposes `GET /health` returning:

```json
{"service": "billing", "status": "UP"}
```

Every error uses the same envelope:

```json
{"error": {"code": "SLOT_NOT_AVAILABLE", "message": "Slot 12 is already booked"}}
```

| Method | Endpoint | Service | Purpose |
|---|---|---|---|
| GET | `/health` | all | Health check |
| GET | `/api/doctors` | Doctor 5002 | List doctors, optional `?specialty=` |
| GET | `/api/doctors/{id}` | Doctor 5002 | Get one doctor |
| GET | `/api/doctors/{id}/slots` | Doctor 5002 | Available slots, optional `?date=` |
| GET | `/api/slots/{id}` | Doctor 5002 | Get one slot |
| PUT | `/api/slots/{id}/reserve` | Doctor 5002 | Atomically book a slot |
| PUT | `/api/slots/{id}/release` | Doctor 5002 | Release a booked slot |
| POST | `/api/patients/register` | Patient 5004 | Register patient |
| POST | `/api/patients/login` | Patient 5004 | Login patient |
| GET | `/api/patients/{id}` | Patient 5004 | Patient profile (never the password) |
| PUT | `/api/patients/{id}/visits` | Patient 5004 | Increment completed visits |
| GET | `/api/patients/{id}/appointments` | Patient 5004 | List a patient’s appointments (proxied from Appointment 5001) |
| GET | `/api/billing/plans/{code}` | Billing 5003 | Insurance plan lookup |
| POST | `/api/billing/quote` | Billing 5003 | Price quote |
| POST | `/api/billing/invoices` | Billing 5003 | Create invoice |
| GET | `/api/billing/invoices/{appointmentId}` | Billing 5003 | Invoice by appointment (spec path) |
| GET | `/api/billing/invoices/appointment/{appointmentId}` | Billing 5003 | Invoice by appointment (legacy alias) |
| PUT | `/api/billing/invoices/{appointmentId}/cancel` | Billing 5003 | Cancel invoice (spec path) |
| PUT | `/api/billing/invoices/appointment/{appointmentId}/cancel` | Billing 5003 | Cancel invoice (legacy alias) |
| POST | `/api/appointments/book` | Appointment 5001 | Book appointment (orchestrated) |
| GET | `/api/appointments/{id}` | Appointment 5001 | Get appointment |
| GET | `/api/appointments?patient_id={id}` | Appointment 5001 | List appointments for a patient |
| GET | `/api/appointments?doctor_id={id}&date=YYYY-MM-DD` | Appointment 5001 | F1 doctor day view |
| GET | `/api/patients/{id}/appointments` | Appointment 5001 | List a patient’s appointments |
| PUT | `/api/appointments/{id}/cancel` | Appointment 5001 | Cancel appointment |
| PUT | `/api/appointments/{id}/complete` | Appointment 5001 | Complete a visit and increment loyalty |
| PUT | `/api/appointments/{id}/reschedule` | Appointment 5001 | F2 move a confirmed appointment to a new slot |
| POST | `/api/notifications/send` | Notification 5005 | Log EMAIL and SMS notifications for an appointment |
| GET | `/api/notifications?patient_id={id}` | Notification 5005 | List a patient’s notifications, newest first |
| GET | `/api/notifications/{id}` | Notification 5005 | Get one notification |
| GET | `/api/notifications/appointment/{id}` | Notification 5005 | Notifications for an appointment |

Notification sends require `appointment_id` and `type` (`CONFIRMED`, `CANCELLED`,
`COMPLETED`, or `RESCHEDULED`) and return `{"logged": 2}` after recording one row
for each channel. `patient_id` is required when listing notifications.

For every send, Notification calls:

1. Appointment 5001 for `patient_id`, `doctor_id`, and `slot_id`.
2. Patient 5004 for the patient’s name, email, and phone.
3. Doctor & Schedule 5002 twice: the doctor (name, room) and the slot (date, time).
4. Billing 5003 for the invoice total **only when `type` is `CONFIRMED`**.

It then prints the simulated messages to its terminal, for example:

```text
EMAIL TO: salma@example.com
Subject: [MediBook-24] Appointment #15 confirmed
Body: Dear Salma, your appointment with Dr. Mona Khaled is on 2026-12-27 at 10:30, room A-101. Amount due: 152.00 EGP.
SMS TO: 01098765432 | MediBook-24: Appt #15 confirmed 2026-12-27 10:30. Pay 152.00 EGP.
```

### Web pages and servlets

| Page | Servlet | Purpose |
|---|---|---|
| `book.jsp` | `QuoteServlet` (`/quote`) | Shows the Billing quote before confirmation |
| `confirmation.jsp` | `BookServlet` (`/book`) | Creates the appointment and shows its number and total |
| `my-appointments.jsp` | `MyAppointmentsServlet` (`/my-appointments`) | Patient history via the Patient 5004 proxy; cancel and reschedule |
| `reschedule.jsp` | `RescheduleServlet` (`/reschedule`) | F2 choose a new available slot |
| `doctor.jsp` | `DoctorDashboardServlet` (`/doctor-dashboard`) | F1 doctor day view and Mark completed |
| `error.jsp` | container error pages | Friendly status/code/message; never a stack trace |

The JSPs never call Flask. Each page is loaded by a Servlet, which calls the REST services
with a 3-second timeout and forwards either the view model or a friendly error.

### Booking price formula

The Billing Service applies the Phase 2 rule exactly:

```text
loyalty_percent  = 10 if completed_visits >= 3 else 0
loyalty_discount = consultation_fee * loyalty_percent / 100
discounted_fee   = consultation_fee - loyalty_discount
insurance_covered = min(discounted_fee * coverage_percent / 100, max_coverage)
total = max(0, discounted_fee - insurance_covered) + 44.00
```

The 10% loyalty discount is **flat** once the threshold is reached; it does not grow
every three visits. Insurance applies to the fee **after** the loyalty discount and is
capped by `max_coverage`. The `44.00` booking fee is added last and is never insured.

All money leaves the Billing Service as JSON numbers, for example `152.00`, never as
the string `"152.00"`.

#### Verified examples

| Case | Consultation | Plan | Completed visits | Loyalty | Insurance | Booking | Total |
|---|---:|---|---:|---:|---:|---:|---:|
| Gold, loyal | 600.00 | GOLD (80%, cap 500) | 5 | 60.00 | 432.00 | 44.00 | **152.00** |
| Gold, new | 600.00 | GOLD | 2 | 0.00 | 480.00 | 44.00 | **164.00** |
| Gold, loyal | 300.00 | GOLD | 4 | 30.00 | 216.00 | 44.00 | **98.00** |
| Basic | 350.00 | BASIC (50%, cap 200) | 0 | 0.00 | 175.00 | 44.00 | **219.00** |
| Basic cap | 600.00 | BASIC | 0 | 0.00 | 200.00 | 44.00 | **444.00** |
| No plan | 400.00 | none | 0 | 0.00 | 0.00 | 44.00 | **444.00** |
| Staff | 250.00 | STAFF (100%, cap 300) | 3 | 25.00 | 225.00 | 44.00 | **44.00** |
| Staff cap | 600.00 | STAFF | 3 | 60.00 | 300.00 | 44.00 | **284.00** |

---

## 8. Postman collection

Import [`postman/medibook-24.postman_collection.json`](postman/medibook-24.postman_collection.json).

The collection uses these variables:

| Variable | Default |
|---|---|
| `doctor_url` | `http://localhost:5002` |
| `patient_url` | `http://localhost:5004` |
| `billing_url` | `http://localhost:5003` |
| `appointment_url` | `http://localhost:5001` |
| `notification_url` | `http://localhost:5005` |

Run the folders in order:

1. **Health** — all five services.
2. **Doctor & Schedule** — list doctors and slots.
3. **Patient** — register the three test patients, log in, and list a patient’s appointments through the Patient Service proxy.
4. **Billing** — plan lookup and numeric quote.
5. **Appointment** — book, read, list by patient, list by doctor/date, invoice lookup/cancel through the spec paths and aliases, reschedule, complete, and cancel a smoke-test appointment.
6. **Notification** — send (EMAIL + SMS fan-out) and read notification log entries.
7. **Error Cases** — `400` missing reason, `400` missing appointment filter, `404`, `409`, and a `503` test (stop the Patient Service first).

The collection asserts the standard error envelope, numeric money, and HTTP status codes.

---

## 9. Acceptance evidence (Phase 2 + 3)

- [x] All five Flask services start on ports `5001`–`5005`.
- [x] All five `/health` endpoints return JSON with `"status": "UP"`.
- [x] MySQL schema loads cleanly and sample doctors, slots, and plans exist.
- [x] Patients are created through the API; passwords are hashed and never returned.
- [x] No service reads another service’s tables.
- [x] Service URLs are read from configuration, not hard-coded in business logic.
- [x] JSP pages call Servlets only; Servlets call Flask with a 3-second timeout.
- [x] Billing uses the flat 10% loyalty rule and applies insurance after loyalty.
- [x] Billing returns money as JSON numbers (`152.00`, not `"152.00"`).
- [x] Booking requires a non-empty `reason`.
- [x] `book.jsp` + `QuoteServlet` show the quote and `confirmation.jsp` + `BookServlet` confirm it.
- [x] `my-appointments.jsp` lists history, cancels, and reschedules confirmed visits.
- [x] `doctor.jsp` provides the F1 day view and Mark completed, which increments visits and re-prices future quotes.
- [x] Notification fans out to Patient, Doctor twice, and Billing (CONFIRMED only) and prints EMAIL + SMS.
- [x] `error.jsp` renders backend failures with a friendly message and no stack trace.
- [x] The Postman collection covers every endpoint, numeric money, the new flows, and error responses.
- [x] Every team member has commits in the repository history.

Smoke/health evidence is stored in [`docs/evidence/health-check.log`](docs/evidence/health-check.log) and the full Phase 2/3 run in [`docs/evidence/phase-2-3-evidence.md`](docs/evidence/phase-2-3-evidence.md). Regenerate the API smoke test with:

```bash
./scripts/smoke-test.sh
python3 scripts/verify-billing-formula.py
```

The Postman collection can be executed headlessly with Newman:

```bash
newman run postman/medibook-24.postman_collection.json
```

Recorded results: 69 smoke checks passed, 8/8 billing cases passed, and
51 Postman requests / 99 assertions passed with 0 failures.

### Confirmation of T = 24 values

All services use `TEAM_NUMBER=24`; the clinic is `MediBook-24`, the booking fee is `44.00 EGP`, the loyalty threshold is `3` completed visits, and the loyalty discount is `10%`. No other team’s values are used.

---

## 10. Testing

The full-stack manager has a dedicated **Testing** section:

```bash
./manage-medibook.sh
# choose: 4) Testing
```

| Testing option | What it does |
|---|---|
| 1) Run Postman collection | Cleans old `noura/omar/salma@example.com` test data, then runs `postman/medibook-24.postman_collection.json` with Newman (`npx --yes newman` if Newman is not installed globally). |
| 2) Run API smoke test | Runs `scripts/smoke-test.sh` against all five services and the JSP pages. |
| 3) Verify billing formula | Runs the 8 documented billing cases offline. |
| 4) Generate & seed fake data | Inserts a comprehensive fake data set and regenerates [`TESTING.md`](TESTING.md). |
| 5) Clean up Postman/smoke-test data | Removes the `noura/omar/salma@example.com` test records and releases their slots. |
| 6) Show testing guide | Opens the generated [`TESTING.md`](TESTING.md). |
| 7) Clean up seeded fake data | Removes only the seeded `@medibook.test` patients, `SIM-*` doctors, and their related rows. |

Equivalent CLI shortcuts:

```bash
./manage-medibook.sh testing   # open the Testing menu
./manage-medibook.sh postman   # run the Postman collection with Newman
./manage-medibook.sh seed      # seed fake data and write TESTING.md
```

### Seeded fake data and manual guide

`./manage-medibook.sh seed` (or **Testing → 4**) calls
[`scripts/seed-testing-data.py`](scripts/seed-testing-data.py) and creates:

- **10 extra doctors** in rooms `SIM-*` across 10 specialties with fees from `420.00` to `800.00`.
- **760 slots** (past and future, `AVAILABLE` and `BOOKED`).
- **70 patients** (`user1@medibook.test` … `user60@medibook.test` + 10 named scenario accounts)
  using all plan types (`None`, `BASIC`, `GOLD`, `STAFF`) and visit counts below, at, and above the loyalty threshold.
- **CONFIRMED, COMPLETED, and CANCELLED appointments** (81 / 157 / 40) with matching
  `ISSUED` / `CANCELLED` invoices and `EMAIL` + `SMS` notification log rows.
- **`TESTING.md`** — regenerated with copy-paste credentials, patient/doctor IDs,
  expected billing numbers, doctor-dashboard URLs, and step-by-step manual scenarios.
  Every seeded password is `secret123`. The featured GOLD example is
  `user55@medibook.test` (patient ID 55, GOLD plan, 3 completed visits), and
  `gold.loyal@medibook.test` demonstrates the GOLD loyalty quote flow.
- Note: the web app has no separate doctor login; to open the doctor dashboard, log in
  as any seeded patient first, then open the `doctor-dashboard?doctorId=...&date=...`
  URL listed in `TESTING.md`.

Re-seeding cleans only the generated `@medibook.test` / `SIM-*` records before
inserting them again, so the original sample doctors and manually created data remain untouched.
The cleanup steps use the admin MySQL user through the manager's existing sudo/password flow.

---

## 11. Known limitations

- Notification delivery is **simulated**: messages are composed, printed to the Notification Service terminal, and stored in `notification_log`; no real email/SMS gateway is called.
- Authentication is session-based in the JSP app. There are no JWT or API tokens between services yet.
- Payments are not processed online; the invoice total is shown and stored for collection at the clinic.
- The doctor dashboard is an F1 day view, not a full clinician administration console.
- Rescheduling is the F2 bonus and only allows another slot with the same doctor; the invoice does not change.
- The booking flow uses an atomic slot update (`AVAILABLE` → `BOOKED`) and compensating actions so a failed invoice or notification does not leave a booked slot without an appointment.
- A cross-service completion is not a distributed transaction: if Patient 5004 is unavailable after the appointment is marked `COMPLETED`, the response is an error and the loyalty counter must be retried.

---

## 12. Submission checklist

- [x] GitHub repository link
- [x] README with team, `T = 24`, architecture, setup, and limitations
- [x] `database/schema.sql` and `database/sample_data.sql`
- [x] `database/clinic_user.sql` limited DB user
- [x] Postman collection `postman/medibook-24.postman_collection.json`
- [x] Health-check evidence in `docs/evidence/health-check.log`
- [x] Confirmation that `T = 24` values are used
- [x] Five services with `config.py`, `/health`, and standard errors
- [x] JSP/Servlet web app on Tomcat `8080`
- [x] Booking, confirmation, history, reschedule, doctor dashboard, and error pages
- [x] Notification fan-out with simulated EMAIL and SMS output
- [x] Manual run instructions for the full stack
- [x] Phase 2/3 evidence in `docs/evidence/phase-2-3-evidence.md`

The only submission item that must be added outside the repository is the Google Classroom submission note and, if required by the instructor, screenshots of the running services.
