#!/usr/bin/env python3
"""Generate an animated waving Turkish flag clipped to the Omarchy wordmark.

The output is a sequence of transparent PNG frames for the Plymouth unlock
screen, plus a GIF preview.  Run from this directory:

    python3 generate_frames.py
"""

from __future__ import annotations

import math
import subprocess
from pathlib import Path

from PIL import Image, ImageChops

HERE = Path(__file__).resolve().parent
SVG = HERE / "flag-of-turkey.svg"
WORDMARK = HERE / "wordmark.png"
FLAG_RASTER = HERE / "flag-of-turkey.png"

WIDTH, HEIGHT = 800, 188
FRAME_COUNT = 30
MARGIN = 40                 # extra red above/below the flag for the wave
EMBLEM_HEIGHT = 185         # crescent diameter in the final logo
EMBLEM_CENTER_X = 400
WAVELENGTH = 360.0
RED = (227, 10, 23)


def render_flag() -> Image.Image:
    subprocess.run(
        ["rsvg-convert", "-w", "1200", "-h", "800", str(SVG), "-o", str(FLAG_RASTER)],
        check=True,
    )
    return Image.open(FLAG_RASTER).convert("RGB")


def white_bbox(flag: Image.Image) -> tuple[int, int, int, int]:
    """Bounding box of the white crescent/star in the rendered flag."""
    pixels = flag.load()
    xs: list[int] = []
    ys: list[int] = []
    for y in range(flag.height):
        for x in range(flag.width):
            r, g, b = pixels[x, y]
            if r > 240 and g > 240 and b > 240:
                xs.append(x)
                ys.append(y)
    return min(xs), min(ys), max(xs) + 1, max(ys) + 1


def make_base(flag: Image.Image) -> Image.Image:
    left, top, right, bottom = white_bbox(flag)
    scale = EMBLEM_HEIGHT / (bottom - top)
    resized = flag.resize(
        (round(flag.width * scale), round(flag.height * scale)),
        Image.Resampling.LANCZOS,
    )
    canvas = Image.new("RGB", (WIDTH, HEIGHT + 2 * MARGIN), RED)
    emblem_cx = (left + right) / 2 * scale
    emblem_cy = (top + bottom) / 2 * scale
    ox = round(EMBLEM_CENTER_X - emblem_cx)
    oy = round((HEIGHT + 2 * MARGIN) / 2 - emblem_cy)
    canvas.paste(resized, (ox, oy))
    return canvas


def wave_offset(x: int, phase: float) -> float:
    u = x / (WIDTH - 1)
    amplitude = 3.0 + 10.0 * u
    primary = amplitude * math.sin(2 * math.pi * x / WAVELENGTH - phase)
    secondary = 1.5 * u * math.sin(2 * math.pi * x / (WAVELENGTH / 2) - 2 * phase)
    return primary + secondary


def shade_value(x: int, phase: float) -> int:
    theta = 2 * math.pi * x / WAVELENGTH - phase
    brightness = 0.90 + 0.08 * math.cos(theta) + 0.02 * math.cos(2 * theta + 1.1)
    return round(max(0.0, min(1.0, brightness)) * 255)


def main() -> None:
    flag = render_flag()
    base = make_base(flag)
    mask = Image.open(WORDMARK).convert("RGBA").getchannel("A")

    frames: list[Image.Image] = []
    for number in range(FRAME_COUNT):
        phase = 2 * math.pi * number / FRAME_COUNT
        frame = Image.new("RGB", (WIDTH, HEIGHT), RED)

        for x in range(WIDTH):
            y0 = MARGIN - wave_offset(x, phase)
            y0 = max(0, min(base.height - HEIGHT, y0))
            start = round(y0)
            frame.paste(base.crop((x, start, x + 1, start + HEIGHT)), (x, 0))

        shade = Image.new("L", (WIDTH, 1))
        shade_pixels = shade.load()
        for x in range(WIDTH):
            shade_pixels[x, 0] = shade_value(x, phase)
        shade = shade.resize((WIDTH, HEIGHT), Image.Resampling.BILINEAR)
        frame = ImageChops.multiply(
            frame, Image.merge("RGB", (shade, shade, shade))
        )

        frame = frame.convert("RGBA")
        frame.putalpha(mask)
        frames.append(frame)
        frame.save(HERE / f"logo-{number:02d}.png")

    frames[0].save(HERE / "logo.png")

    background = Image.new("RGBA", (WIDTH, HEIGHT), (11, 12, 22, 255))
    static = background.copy()
    static.alpha_composite(frames[0])
    static.convert("RGB").save(HERE / "preview-static.png")

    gif_frames = []
    for frame in frames:
        panel = background.copy()
        panel.alpha_composite(frame)
        gif_frames.append(panel.convert("RGB"))
    gif_frames[0].save(
        HERE / "preview-waving.gif",
        save_all=True,
        append_images=gif_frames[1:],
        duration=60,
        loop=0,
        optimize=True,
    )

    print(f"Wrote {FRAME_COUNT} frames, logo.png, preview-static.png and preview-waving.gif")
    print(f"Frame size: {WIDTH}x{HEIGHT}, loop: {FRAME_COUNT / 16.67:.2f}s at 16.7 fps")


if __name__ == "__main__":
    main()
