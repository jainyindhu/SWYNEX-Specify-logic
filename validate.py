import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parent
INPUT = ROOT / "practice-data.csv"
OUT = ROOT / "validation-results.csv"


def evaluate(row):
    required = ("reset", "enable", "input_a", "input_b")
    if any(row.get(k, "") == "" for k in required):
        return "INVALID: missing input"
    values = []
    for key in required:
        value = row[key]
        if value not in ("0", "1"):
            return f"INVALID: {key} must be 0 or 1"
        values.append(int(value))
    reset, enable, a, b = values
    return str(int((not reset) and enable and a and b))


with INPUT.open(newline="", encoding="utf-8") as f:
    rows = list(csv.DictReader(f))
assert len(rows) == 16, f"Expected 16 input rows, found {len(rows)}"
checks = []
for row in rows:
    observed = evaluate(row)
    expected = row["expected_output"]
    checks.append({"test_id": row["case_id"], "test_case": "Provided truth-table row", "expected": expected,
                   "observed": observed, "pass_fail": "PASS" if observed == expected else "FAIL",
                   "evidence": f"{row['case_id']}: evaluate(reset,enable,input_a,input_b)={observed}"})

extra = [
    ("V01", "Normal enabled conjunction", {"reset":"0","enable":"1","input_a":"1","input_b":"1"}, "1"),
    ("V02", "Missing input_a", {"reset":"0","enable":"1","input_a":"","input_b":"1"}, "INVALID: missing input"),
    ("V03", "Constraint violation: input_a=2", {"reset":"0","enable":"1","input_a":"2","input_b":"1"}, "INVALID: input_a must be 0 or 1"),
]
for test_id, name, row, expected in extra:
    observed = evaluate(row)
    checks.append({"test_id": test_id, "test_case": name, "expected": expected, "observed": observed,
                   "pass_fail": "PASS" if observed == expected else "FAIL",
                   "evidence": f"evaluate({row}) -> {observed}"})

with OUT.open("w", newline="", encoding="utf-8") as f:
    writer = csv.DictWriter(f, fieldnames=["test_id","test_case","expected","observed","pass_fail","evidence"])
    writer.writeheader()
    writer.writerows(checks)
print(f"Validated {len(rows)} truth-table rows and {len(extra)} edge cases; {sum(x['pass_fail']=='PASS' for x in checks)}/{len(checks)} passed. Results: {OUT.name}")
