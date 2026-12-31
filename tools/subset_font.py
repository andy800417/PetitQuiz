# -*- coding: utf-8 -*-
"""Build the small Traditional Chinese font shipped with the game.

Source file: tools/NotoSansCJKtc-Regular.otf (not committed; see README).
The subset is renamed so it does not use Noto's reserved font name.
"""

from pathlib import Path

from fontTools.ttLib import TTFont
from fontTools.subset import Options, Subsetter

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "tools" / "NotoSansCJKtc-Regular.otf"
OUTPUT = ROOT / "assets" / "fonts" / "NotoSansTC-Subset.otf"
FAMILY = "PetitQuiz Sans"


def collect_text() -> str:
    chunks = []
    for relative in ("scripts/main.gd", "scripts/quiz_bank.gd", "data/quiz.json"):
        chunks.append((ROOT / relative).read_text(encoding="utf-8"))
    chunks.append("".join(chr(code) for code in range(32, 127)))
    chunks.append("ＡＢＣＤ　·・—…「」『』（）")
    return "".join(chunks)


def rename(font: TTFont) -> None:
    table = font["name"]
    # name IDs: 1 family, 4 full, 6 PostScript, 16 typographic family.
    for name_id, value in ((1, FAMILY), (4, FAMILY), (6, "PetitQuizSans"), (16, FAMILY)):
        table.setName(value, name_id, 3, 1, 0x409)
        table.setName(value, name_id, 1, 0, 0)


def main() -> None:
    options = Options()
    options.layout_features = ["*"]
    options.hinting = False
    options.desubroutinize = True
    options.name_IDs = ["*"]
    options.name_legacy = True
    options.name_languages = ["*"]
    font = TTFont(SOURCE)
    subsetter = Subsetter(options=options)
    subsetter.populate(text=collect_text())
    subsetter.subset(font)
    rename(font)
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    font.save(OUTPUT)
    print(f"wrote {OUTPUT} ({OUTPUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
