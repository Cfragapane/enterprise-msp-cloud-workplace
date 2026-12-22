#!/usr/bin/env python3
"""
CSV vs. Database Reconciliation & Audit Log Script.
Compares HR onboarding CSV records against exported Active Directory / SQL user records
to detect missing accounts, department mismatches, or orphaned entries.
"""

import csv
import datetime
import sys

def load_records(filepath, key_field="UserPrincipalName"):
    records = {}
    with open(filepath, mode="r", encoding="utf-8-sig") as f:
        reader = csv.DictReader(f, delimiter=";")
        for row in reader:
            key = row[key_field].strip().lower()
            records[key] = row
    return records

def reconcile(hr_csv, db_csv, report_path="reconciliation_audit.log"):
    hr_data = load_records(hr_csv)
    db_data = load_records(db_csv)

    missing_in_db = set(hr_data.keys()) - set(db_data.keys())
    orphaned_in_db = set(db_data.keys()) - set(hr_data.keys())
    matched = set(hr_data.keys()) & set(db_data.keys())

    timestamp = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    lines = [
        f"=== Data Reconciliation Report ({timestamp}) ===",
        f"HR Records: {len(hr_data)} | DB/AD Records: {len(db_data)} | Matched: {len(matched)}",
        f"Missing in Target System ({len(missing_in_db)}): {', '.join(sorted(missing_in_db)) or 'None'}",
        f"Orphaned / Review Required ({len(orphaned_in_db)}): {', '.join(sorted(orphaned_in_db)) or 'None'}",
    ]

    for user in sorted(matched):
        if hr_data[user].get("Department") != db_data[user].get("Department"):
            lines.append(
                f"[MISMATCH] {user}: HR='{hr_data[user].get('Department')}' vs DB='{db_data[user].get('Department')}'"
            )

    report_text = "\n".join(lines)
    print(report_text)

    with open(report_path, mode="w", encoding="utf-8") as out:
        out.write(report_text + "\n")

if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("Usage: python3 csv_db_reconciliation.py <hr_export.csv> <ad_db_export.csv>")
        sys.exit(0)
    reconcile(sys.argv[1], sys.argv[2])
