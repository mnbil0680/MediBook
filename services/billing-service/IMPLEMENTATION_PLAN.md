# Billing Service Execution Plan

## Goal

Implement `services/billing-service` as the billing owner on port `5003`, using the existing MySQL tables `insurance_plans` and `invoices`.

## Assumptions

- The service calls the Doctor Schedule Service to get consultation fees and the Patient Service to get insurance and visit-loyalty data.
- The loyalty rule is 10% per 5 completed visits, capped at 50%, unless a separate rule is added later.
- Insurance coverage is `consultation_fee * coverage_percent / 100`, capped by `max_coverage`.
- `booking_fee` is `0.00` unless a later specification defines a fee.
- `total = consultation_fee - loyalty_discount - insurance_covered`, never below `0.00`.

## Phase 1: Configuration and Database Layer

1. [x] Complete `config.py` with DB variables and dependency-service URLs.
2. [x] Complete `db.py` with `get_db_connection()`, decimal-safe serialization helpers, and no hard-coded credentials.
3. [x] Add SQL helpers for:
   - fetching an insurance plan;
   - fetching a patient;
   - fetching a doctor;
   - creating, finding, and cancelling an invoice.
4. [x] Update `requirements.txt` with Flask, requests, and mysql-connector-python.
5. [x] Complete `Dockerfile` for Python 3.11 and port `5003`.

## Phase 2: Shared API Behavior

1. [x] Add standard JSON error responses:
   - `VALIDATION_ERROR` for invalid input;
   - `NOT_FOUND` for missing IDs/plans/invoices;
   - `SLOT` conflicts are not owned by this service;
   - `SERVICE_UNAVAILABLE` for upstream dependencies;
   - `INTERNAL_ERROR` for unexpected failures.
2. [x] Handle 404, 405, and 500 consistently across all endpoints.
3. [x] Add `/health` returning `{"service":"billing","status":"UP"}`.

## Phase 3: Billing Endpoints

1. [x] `GET /api/billing/plans/<plan_code>`
   - Normalize plan codes to uppercase.
   - Return `plan_code`, `plan_name`, `coverage_percent`, and `max_coverage`.
   - Return 404 when missing.

2. [x] `POST /api/billing/quote`
   - Require positive integer `patient_id` and `doctor_id`.
   - Fetch patient and doctor data from upstream services.
   - Calculate loyalty discount, insurance coverage, booking fee, and total.
   - Do not insert or modify an invoice.

3. [x] `POST /api/billing/invoices`
   - Require positive integer `appointment_id`, `patient_id`, and `doctor_id`.
   - Verify the appointment ID is not already invoiced.
   - Fetch patient and doctor data.
   - Calculate and persist an `ISSUED` invoice.
   - Return the invoice fields consumed by the appointment service:
     `invoice_id`, `appointment_id`, `consultation_fee`, `loyalty_discount`, `insurance_covered`, `booking_fee`, `total`, `status`.

4. [x] `GET /api/billing/invoices/appointment/<appointment_id>`
   - Return the invoice for an appointment or 404.

5. [x] `PUT /api/billing/invoices/appointment/<appointment_id>/cancel`
   - Change `ISSUED` to `CANCELLED` atomically.
   - Return 404 for missing invoices and 409 for already-cancelled invoices.

## Phase 4: Transaction and Dependency Safety

1. [x] Use DB transactions with rollback for invoice creation and cancellation.
2. [x] Set three-second upstream HTTP timeouts.
3. [x] Map upstream 404 responses to `NOT_FOUND`.
4. [x] Map connection failures and non-expected upstream statuses to `SERVICE_UNAVAILABLE` or a clear upstream error.
5. [x] Use `Decimal` for all monetary calculations and round currency values to two decimal places.
6. [x] Prevent duplicate invoices with the existing unique `appointment_id` constraint and application-level handling.

## Phase 5: Container and Compose Integration

1. [x] Add the billing service to `docker-compose.yml` on port `5003`.
2. [x] Configure `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`, `DOCTOR_SERVICE_URL`, and `PATIENT_SERVICE_URL`.
3. [x] Add a container health check for `/health`.
4. [x] Add dependency startup ordering for MySQL and the required services.

## Phase 6: Verification

1. [ ] Start MySQL and seed the schema and insurance plans.
2. [ ] Start the service directly and verify `/health`.
3. [ ] Verify plan lookup for `BASIC`, `GOLD`, `STAFF`, and unknown codes.
4. [ ] Verify quotes with a patient with no insurance and with each insurance plan.
5. [ ] Verify invoice creation, duplicate creation, lookup, and cancellation.
6. [ ] Run an end-to-end appointment booking and confirm that the invoice response matches the appointment response.
7. [ ] Stop dependencies and verify `503` responses are structured and do not create partial invoices.

## Execution Order

1. `config.py`
2. `db.py`
3. `app.py`
4. `requirements.txt`
5. `Dockerfile`
6. `docker-compose.yml`
7. API and end-to-end verification
