# MediBook-24 — Clinic Appointment System

**Course:** IS434 Service-Oriented Architecture  
**Project:** SOA Project — Clinic Appointment System  
**Team number:** T = 24  
**Clinic name:** MediBook-24  
**Repository:** https://github.com/mnbil0680/MediBook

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

The Appointment Service coordinates booking, cancellation, and completion by calling the other services.

---

## 4. Repository structure

```text
MediBook/
  README.md
  database/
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
    MediBook-24.postman_collection.json
  docs/
    architecture.svg
    evidence/
      health-check.log
      503-response.log
  scripts/
    smoke-test.sh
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

Or use the helper menu:

```bash
./manage-frontend.sh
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
| `APPOINTMENT_SERVICE_URL` | `http://localhost:5001` | web app, notification |
| `DOCTOR_SERVICE_URL` | `http://localhost:5002` | appointment, billing, web app |
| `BILLING_SERVICE_URL` | `http://localhost:5003` | appointment, patient |
| `PATIENT_SERVICE_URL` | `http://localhost:5004` | appointment, billing, web app |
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
| GET | `/api/billing/plans/{code}` | Billing 5003 | Insurance plan lookup |
| POST | `/api/billing/quote` | Billing 5003 | Price quote |
| POST | `/api/billing/invoices` | Billing 5003 | Create invoice |
| GET | `/api/billing/invoices/appointment/{id}` | Billing 5003 | Invoice by appointment |
| PUT | `/api/billing/invoices/appointment/{id}/cancel` | Billing 5003 | Cancel invoice |
| POST | `/api/appointments/book` | Appointment 5001 | Book appointment (orchestrated) |
| GET | `/api/appointments/{id}` | Appointment 5001 | Get appointment |
| GET | `/api/patients/{id}/appointments` | Appointment 5001 | List a patient’s appointments |
| PUT | `/api/appointments/{id}/cancel` | Appointment 5001 | Cancel appointment |
| POST | `/api/notifications/send` | Notification 5005 | Log EMAIL and SMS notifications for an appointment |
| GET | `/api/notifications?patient_id={id}` | Notification 5005 | List a patient’s notifications, newest first |
| GET | `/api/notifications/{id}` | Notification 5005 | Get one notification |
| GET | `/api/notifications/appointment/{id}` | Notification 5005 | Notifications for an appointment |

Notification sends require `appointment_id` and `type` (`CONFIRMED`, `CANCELLED`,
`COMPLETED`, or `RESCHEDULED`) and return `{"logged": 2}` after recording one row
for each channel. `patient_id` is required when listing notifications.

### Booking price formula

```text
loyalty_percent  = min(50, (completed_visits // 3) * 10)
loyalty_discount = consultation_fee * loyalty_percent / 100
insurance_covered = min(consultation_fee * coverage_percent / 100, max_coverage)
total = max(0, consultation_fee - loyalty_discount - insurance_covered) + 44.00
```

The `44.00` booking fee is added after insurance and is never covered.

---

## 8. Postman collection

Import [`postman/MediBook-24.postman_collection.json`](postman/MediBook-24.postman_collection.json).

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
3. **Patient** — register the three test patients and log in.
4. **Billing** — plan lookup, quote, and invoice lookup.
5. **Appointment** — book, read, and cancel a smoke-test appointment.
6. **Notification** — send and read notification log entries.
7. **Error Cases** — `400`, `404`, `409`, and a `503` test (stop the Patient Service first).

The collection asserts the standard error envelope and HTTP status codes.

---

## 9. Phase 1 acceptance evidence

- [x] All five Flask services start on ports `5001`–`5005`.
- [x] All five `/health` endpoints return JSON with `"status": "UP"`.
- [x] MySQL schema loads cleanly and sample doctors, slots, and plans exist.
- [x] Patients are created through the API; passwords are hashed and never returned.
- [x] No service reads another service’s tables.
- [x] Service URLs are read from configuration, not hard-coded in business logic.
- [x] JSP pages call Servlets only; Servlets call Flask with a 3-second timeout.
- [x] The Postman collection covers health, core flows, and error responses.
- [x] Every team member has commits in the repository history.

Health-check evidence is stored in [`docs/evidence/health-check.log`](docs/evidence/health-check.log). Regenerate it with:

```bash
./scripts/smoke-test.sh
```

### Confirmation of T = 24 values

All services use `TEAM_NUMBER=24`; the clinic is `MediBook-24`, the booking fee is `44.00 EGP`, the loyalty threshold is `3` completed visits, and the loyalty discount is `10%`. No other team’s values are used.

---

## 10. Known limitations and Phase 2 plan

- Notification delivery is a **stub**: messages are composed and stored in `notification_log` but no real email/SMS gateway is called.
- Authentication is session-based in the JSP app. There are no JWT or API tokens between services yet.
- The web UI currently covers registration, login, doctor browsing, and slot viewing. Full booking/cancel screens and invoice history are Phase 2 work.
- Appointment completion and the “increment completed visits” flow exist at the API level but are not yet exposed in the UI.
- Phase 2 will add payment simulation, appointment history, admin dashboards, and real notification delivery.
- The booking flow uses an atomic slot update (`AVAILABLE` → `BOOKED`) and compensating actions so a failed invoice or notification does not leave a booked slot without an appointment.

---

## 11. Submission checklist

- [x] GitHub repository link
- [x] README with team, `T = 24`, architecture, setup, and limitations
- [x] `database/schema.sql` and `database/sample_data.sql`
- [x] `database/clinic_user.sql` limited DB user
- [x] Postman collection `postman/MediBook-24.postman_collection.json`
- [x] Health-check evidence in `docs/evidence/health-check.log`
- [x] Confirmation that `T = 24` values are used
- [x] Five service skeletons with `config.py`, `/health`, and standard errors
- [x] JSP/Servlet web app skeleton on Tomcat `8080`
- [x] Manual run instructions for the full stack

The only submission item that must be added outside the repository is the Google Classroom submission note and, if required by the instructor, screenshots of the running services.
