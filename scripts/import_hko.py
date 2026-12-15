#!/usr/bin/env python3
"""Import a previously downloaded HKO annual text table; no runtime network."""
import datetime
import json
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
rows = {}
for line in Path(sys.argv[1]).read_text(encoding="utf-8-sig").splitlines():
    match = re.match(r"(\d{4})年(\d+)月(\d+)日\s+(\S+)\s+星期\S(?:\s+(\S+))?", line)
    if match:
        year, month, day = map(int, match.group(1, 2, 3))
        date = datetime.date(year, month, day)
        term = match.group(5)
        if term:
            term = term.translate(str.maketrans("驚蟄穀滿種處", "惊蛰谷满种处"))
        rows[date.isoformat()] = {"lunar": match.group(4), "solarTerm": term}
assert len(rows) == 365 and sum(bool(r["solarTerm"]) for r in rows.values()) == 24
payload = {
    "year": 2026,
    "timeZone": "Asia/Shanghai",
    "source": "https://www.hko.gov.hk/tc/gts/time/calendar/text/files/T2026c.txt",
    "retrieved": datetime.date.today().isoformat(),
    "days": rows,
}
(root / "Resources/hko-2026.json").write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n")
print("Imported 365 lunar reference dates and 24 solar terms")
