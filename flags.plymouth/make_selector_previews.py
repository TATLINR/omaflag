#!/usr/bin/env python3
"""Build labelled previews for the Görünüm > Kilit aç image selector.

Omarchy's image picker derives visible labels from image file names and
title-cases them with an ASCII-only regex. That turns "İspanya" into
"İSpanya", "Türkiye" into "TüRkiye" and so on. To keep the labels exactly
right, the real text is drawn into the preview image itself and the picker is
opened without --show-labels. File names are ASCII slugs, used only for the
selection mapping.
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

WIDTH, HEIGHT = 1600, 900
BAND_TOP = 715
BAND_BOTTOM = 815
BG = (11, 12, 22)
TEXT = (244, 244, 248)
MUTED = (150, 152, 170)
ACCENT = (120, 190, 255)

FONT_CANDIDATES = [
    "/usr/share/fonts/noto/NotoSans-Bold.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/liberation/LiberationSans-Bold.ttf",
]


def font(size: int) -> ImageFont.FreeTypeFont:
    for path in FONT_CANDIDATES:
        if Path(path).is_file():
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def compose(source: Path, label: str, destination: Path) -> None:
    canvas = Image.new("RGB", (WIDTH, HEIGHT), BG)
    if source.is_file():
        image = Image.open(source).convert("RGBA")
        image.thumbnail((WIDTH, BAND_TOP), Image.Resampling.LANCZOS)
        canvas.paste(
            image.convert("RGB"),
            ((WIDTH - image.width) // 2, (BAND_TOP - image.height) // 2),
        )

    draw = ImageDraw.Draw(canvas, "RGBA")
    draw.rectangle((0, BAND_TOP, WIDTH, BAND_BOTTOM), fill=(11, 12, 22, 236))
    draw.rectangle((0, BAND_TOP, WIDTH, BAND_TOP + 2), fill=(*ACCENT, 120))

    f = font(42)
    box = draw.textbbox((0, 0), label, font=f)
    text_w = box[2] - box[0]
    x = (WIDTH - text_w) // 2
    y = BAND_TOP + (BAND_BOTTOM - BAND_TOP - (box[3] - box[1])) // 2 - box[1] + 2
    draw.text((x + 2, y + 2), label, font=f, fill=(0, 0, 0, 150))
    draw.text((x, y), label, font=f, fill=(*TEXT, 255))

    canvas.save(destination)


def main() -> int:
    if len(sys.argv) != 3:
        print("usage: make_selector_previews.py <manifest.tsv> <output-dir>", file=sys.stderr)
        return 2

    manifest = Path(sys.argv[1])
    output = Path(sys.argv[2])
    output.mkdir(parents=True, exist_ok=True)

    count = 0
    for line in manifest.read_text(encoding="utf-8").splitlines():
        if not line.strip():
            continue
        parts = line.split("\t")
        if len(parts) != 3:
            print(f"bad manifest row: {line!r}", file=sys.stderr)
            return 2
        slug, label, source = parts
        compose(Path(source), label, output / f"{slug}.png")
        count += 1

    print(f"selector previews: {count}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
