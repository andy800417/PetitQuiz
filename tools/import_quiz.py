# -*- coding: utf-8 -*-
"""Turn source/題庫.xlsx into data/quiz.json.

Each worksheet becomes one study section and one battle.
The mnemonic column on 部門代號 is kept for reading only.
"""

from __future__ import annotations

import json
from pathlib import Path

import openpyxl

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "source" / "題庫.xlsx"
OUTPUT = ROOT / "data" / "quiz.json"

# prompt / answer are column indexes. %s is replaced with the prompt cell.
SHEET_META = {
    "部門代號": {
        "id": "dept",
        "time_limit": 6,
        "directions": [
            {"prompt": 0, "answer": 1, "template": "代號「%s」是哪個部門？"},
            {"prompt": 1, "answer": 0, "template": "「%s」的部門代號是？"},
        ],
    },
    "重要年份": {
        "id": "years",
        "time_limit": 15,
        "directions": [
            {"prompt": 0, "answer": 1, "template": "%s 年發生了哪件事？"},
            {"prompt": 1, "answer": 0, "template": "「%s」是哪一年？"},
        ],
    },
    "女裝字彙": {
        "id": "apparel",
        "time_limit": 6,
        "directions": [
            {"prompt": 0, "answer": 1, "template": "「%s」的中文是？"},
            {"prompt": 1, "answer": 0, "template": "「%s」的法文是？"},
        ],
    },
}


def cell_text(value) -> str:
    if value is None:
        return ""
    if isinstance(value, float) and value.is_integer():
        return str(int(value))
    return str(value).strip()


def main() -> None:
    workbook = openpyxl.load_workbook(SOURCE, data_only=True)
    sheets = []
    for name in workbook.sheetnames:
        if name not in SHEET_META:
            raise SystemExit(f"未設定的工作頁：{name}")
        meta = SHEET_META[name]
        worksheet = workbook[name]
        rows_iter = worksheet.iter_rows(values_only=True)
        header = [cell_text(value) for value in next(rows_iter)]
        header = [value for value in header if value]
        rows = []
        for raw in rows_iter:
            values = [cell_text(value) for value in raw[: len(header)]]
            if not any(values):
                continue
            if len(values) < len(header):
                values.extend([""] * (len(header) - len(values)))
            rows.append(values)
        if len(rows) < 4:
            raise SystemExit(f"{name} 至少需要 4 列才能組成四選一")
        sheets.append(
            {
                "id": meta["id"],
                "title": name,
                "time_limit": meta["time_limit"],
                "columns": header,
                "rows": rows,
                "directions": meta["directions"],
            }
        )
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(json.dumps({"sheets": sheets}, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"wrote {OUTPUT}")
    for sheet in sheets:
        print(f"  {sheet['title']}: {len(sheet['rows'])} rows, {sheet['time_limit']}s")


if __name__ == "__main__":
    main()
