#!/usr/bin/env python3
"""Verify the Phase 2 billing formula for MediBook-24.

Run this from any directory after installing the Billing Service requirements:

    python3 scripts/verify-billing-formula.py

The script imports the Flask application without starting it, replaces only
the insurance-plan lookup with an in-memory fixture, and checks the eight cases
documented in the README.
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BILLING_DIR = ROOT / "services" / "billing-service"
sys.path.insert(0, str(BILLING_DIR))

import app as billing  # noqa: E402  (path inserted above)

PLANS = {
    "BASIC": {"coverage_percent": 50, "max_coverage": 200},
    "GOLD": {"coverage_percent": 80, "max_coverage": 500},
    "STAFF": {"coverage_percent": 100, "max_coverage": 300},
}

CASES = [
    # label, completed_visits, plan, consultation fee, expected values
    ("Gold, loyal", 5, "GOLD", 600, (60.0, 432.0, 44.0, 152.0)),
    ("Gold, below threshold", 2, "GOLD", 600, (0.0, 480.0, 44.0, 164.0)),
    ("Gold, loyal", 4, "GOLD", 300, (30.0, 216.0, 44.0, 98.0)),
    ("Basic", 0, "BASIC", 350, (0.0, 175.0, 44.0, 219.0)),
    ("Basic cap", 0, "BASIC", 600, (0.0, 200.0, 44.0, 444.0)),
    ("No plan", 0, None, 400, (0.0, 0.0, 44.0, 444.0)),
    ("Staff", 3, "STAFF", 250, (25.0, 225.0, 44.0, 44.0)),
    ("Staff cap", 3, "STAFF", 600, (60.0, 300.0, 44.0, 284.0)),
]


def fake_database_operation(_operation, plan_code):
    """Return the fixture plan without touching MySQL."""
    return PLANS.get(plan_code), None


def main():
    billing.database_operation = fake_database_operation
    failures = 0

    for label, visits, plan, fee, expected in CASES:
        patient = {
            "completed_visits": visits,
            "insurance_plan_code": plan,
        }
        result = billing.calculate_billing(patient, {"consultation_fee": fee})
        actual = (
            result["loyalty_discount"],
            result["insurance_covered"],
            result["booking_fee"],
            result["total"],
        )
        numeric = all(
            isinstance(result[field], (int, float))
            for field in (
                "consultation_fee",
                "loyalty_discount",
                "insurance_covered",
                "booking_fee",
                "total",
            )
        )

        ok = actual == expected and numeric
        print(
            ("PASS" if ok else "FAIL"),
            f"{label}: visits={visits} plan={plan or 'none'} fee={fee:.2f}",
            f"loyalty={actual[0]:.2f} insurance={actual[1]:.2f}",
            f"booking={actual[2]:.2f} total={actual[3]:.2f}",
            "money=JSON numbers" if numeric else "money=NOT numeric",
        )
        if not ok:
            failures += 1
            print(f"      expected loyalty/insurance/booking/total = {expected}")

    if failures:
        print(f"\n{failures} billing case(s) failed")
        return 1
    print("\nAll 8 billing cases pass; money values are JSON numbers.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
