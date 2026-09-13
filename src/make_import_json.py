"""Vyrobi runs/build/import_data.json pro nasazeni pres PnP PowerShell.

Tenka nadstavba nad make_import.py - dopocet odvozenych poli, validace proti
schematu i kontrola anonymizace se delaji tamtez, aby se prohlizecova
a powershellova cesta nemohly rozejit.
"""
import argparse
import io
import json
import sys
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_schema import check  # noqa: E402
from check_schema import read_csv  # noqa: E402
from make_import import hodnoty_radku, neanonymizovane_tokeny  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--schema", default="src/schema.json")
    ap.add_argument("--data", default="runs/anonym")
    ap.add_argument("--out", default="runs/build/import_data.json")
    ap.add_argument("--povolit-realna-data", action="store_true")
    a = ap.parse_args()

    datadir = Path(a.data)
    schema = json.loads(io.open(a.schema, encoding="utf-8").read())

    chyby, varovani = [], []
    check(schema, datadir, chyby, varovani)
    if chyby:
        for e in chyby:
            print("CHYBA: %s" % e)
        sys.exit("\nODMITNUTO: %s nesedi na schema (%d chyb)." % (datadir, len(chyby)))

    ted = datetime.now(timezone.utc).strftime("%Y-%m-%dT00:00:00Z")

    data, popis = [], []
    for lst in schema["lists"]:
        if not lst.get("csv"):
            continue
        rows = read_csv(datadir / lst["csv"])
        data.append({"list": lst["name"],
                     "rows": [hodnoty_radku(lst, r, ted) for r in rows]})
        popis.append("%s=%d" % (lst["name"], len(rows)))

    zbytky = neanonymizovane_tokeny(data, schema)
    if zbytky and not a.povolit_realna_data:
        sys.exit("ODMITNUTO: v %s jsou identifikujici udaje (%s).\n"
                 "Do ciziho tenantu smi jen anonymizovana data (NFR-4)."
                 % (datadir, ", ".join(zbytky)))

    out = Path(a.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    io.open(out, "w", encoding="utf-8", newline="\n").write(
        json.dumps(data, ensure_ascii=False, indent=1))
    print("%s (%.1f kB) - %s" % (out, out.stat().st_size / 1000.0, ", ".join(popis)))


if __name__ == "__main__":
    main()
