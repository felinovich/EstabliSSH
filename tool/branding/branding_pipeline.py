#!/usr/bin/env python3
from __future__ import annotations

import argparse
import csv
import hashlib
import json
import math
import shutil
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, Iterable, List, Tuple

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "assets" / "branding"
DISTRIBUTION = ROOT / "distribution" / "branding"


PALETTE = {
    "brand_blue": "#0B2A4A",
    "brand_teal": "#1AB7B3",
    "brand_turquoise": "#7EECEA",
    "bg_light": "#F4FAFF",
    "bg_dark": "#071B2E",
    "mono_dark": "#0A1D33",
    "white": "#FFFFFF",
}


def _hex(value: str) -> Tuple[int, int, int, int]:
    value = value.lstrip("#")
    return tuple(int(value[i : i + 2], 16) for i in (0, 2, 4)) + (255,)


def _ensure_dirs(paths: Iterable[Path]) -> None:
    for path in paths:
        path.mkdir(parents=True, exist_ok=True)


def _font(size: int, bold: bool = False) -> ImageFont.ImageFont:
    candidates = [
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else "/System/Library/Fonts/Supplemental/Arial.ttf",
        "/System/Library/Fonts/Supplemental/Helvetica.ttc",
        "/Library/Fonts/Arial.ttf",
    ]
    for candidate in candidates:
        path = Path(candidate)
        if path.exists():
            return ImageFont.truetype(str(path), size=size)
    return ImageFont.load_default()


def _draw_terminal_symbol(size: int, color: Tuple[int, int, int, int], bg: Tuple[int, int, int, int]) -> Image.Image:
    img = Image.new("RGBA", (size, size), bg)
    draw = ImageDraw.Draw(img)
    margin = max(6, size // 10)
    frame_radius = max(6, size // 8)
    draw.rounded_rectangle(
        [margin, margin, size - margin, size - margin],
        radius=frame_radius,
        outline=color,
        width=max(2, size // 18),
    )
    line_y = margin + (size // 6)
    draw.line(
        [margin + size // 8, line_y, size - margin - size // 8, line_y],
        fill=color,
        width=max(2, size // 24),
    )
    cx = margin + size // 5
    cy = size // 2 + size // 14
    draw.line(
        [cx, cy, cx + size // 8, cy + size // 10, cx, cy + size // 5],
        fill=color,
        width=max(2, size // 18),
        joint="curve",
    )
    draw.line(
        [cx + size // 5, cy + size // 5, size - margin - size // 6, cy + size // 5],
        fill=color,
        width=max(2, size // 24),
    )
    return img


def _draw_network_symbol(size: int, color: Tuple[int, int, int, int], bg: Tuple[int, int, int, int]) -> Image.Image:
    img = Image.new("RGBA", (size, size), bg)
    draw = ImageDraw.Draw(img)
    r = max(4, size // 12)
    nodes = [
        (size // 4, size // 3),
        (size // 2, size // 5),
        (size * 3 // 4, size // 3),
        (size // 3, size * 2 // 3),
        (size * 2 // 3, size * 2 // 3),
    ]
    links = [(0, 1), (1, 2), (0, 3), (2, 4), (3, 4), (1, 3), (1, 4)]
    for a, b in links:
        ax, ay = nodes[a]
        bx, by = nodes[b]
        draw.line([ax, ay, bx, by], fill=color, width=max(2, size // 20))
    for x, y in nodes:
        draw.ellipse([x - r, y - r, x + r, y + r], fill=color)
    return img


def _compose_horizontal_logo(symbol: Image.Image, icon: Image.Image, dark: bool) -> Image.Image:
    width, height = (2200, 700)
    bg = _hex(PALETTE["bg_dark"] if dark else PALETTE["bg_light"])
    text = _hex(PALETTE["white"] if dark else PALETTE["mono_dark"])
    accent = _hex(PALETTE["brand_turquoise"])
    canvas = Image.new("RGBA", (width, height), bg)
    draw = ImageDraw.Draw(canvas)
    symbol_size = 460
    symbol = symbol.resize((symbol_size, symbol_size), Image.Resampling.LANCZOS)
    icon = icon.resize((250, 250), Image.Resampling.LANCZOS)
    canvas.alpha_composite(symbol, (80, (height - symbol_size) // 2 - 20))
    title_font = _font(220, bold=True)
    sub_font = _font(80, bold=False)
    draw.text((620, 200), "EstabliSSH", font=title_font, fill=text)
    draw.text((625, 440), "by Felmabit", font=sub_font, fill=accent if dark else _hex(PALETTE["brand_teal"]))
    canvas.alpha_composite(icon, (width - 360, height - 320))
    return canvas


def _save_svg_symbol(path: Path, kind: str, dark: bool = False, monochrome: str | None = None) -> None:
    bg = PALETTE["bg_dark"] if dark else PALETTE["bg_light"]
    fg = monochrome or (PALETTE["white"] if dark else PALETTE["mono_dark"])
    if kind == "terminal":
        body = f"""
  <rect x="22" y="22" width="212" height="212" rx="34" fill="none" stroke="{fg}" stroke-width="18"/>
  <line x1="58" y1="66" x2="198" y2="66" stroke="{fg}" stroke-width="12"/>
  <polyline points="68,118 104,146 68,176" fill="none" stroke="{fg}" stroke-width="14" stroke-linecap="round" stroke-linejoin="round"/>
  <line x1="120" y1="176" x2="188" y2="176" stroke="{fg}" stroke-width="12" stroke-linecap="round"/>
"""
    else:
        body = f"""
  <line x1="62" y1="92" x2="128" y2="58" stroke="{fg}" stroke-width="12"/>
  <line x1="128" y1="58" x2="194" y2="92" stroke="{fg}" stroke-width="12"/>
  <line x1="62" y1="92" x2="90" y2="172" stroke="{fg}" stroke-width="12"/>
  <line x1="194" y1="92" x2="166" y2="172" stroke="{fg}" stroke-width="12"/>
  <line x1="90" y1="172" x2="166" y2="172" stroke="{fg}" stroke-width="12"/>
  <line x1="128" y1="58" x2="90" y2="172" stroke="{fg}" stroke-width="12"/>
  <line x1="128" y1="58" x2="166" y2="172" stroke="{fg}" stroke-width="12"/>
  <circle cx="62" cy="92" r="18" fill="{fg}"/>
  <circle cx="128" cy="58" r="18" fill="{fg}"/>
  <circle cx="194" cy="92" r="18" fill="{fg}"/>
  <circle cx="90" cy="172" r="18" fill="{fg}"/>
  <circle cx="166" cy="172" r="18" fill="{fg}"/>
"""
    svg = f"""<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">
  <rect x="0" y="0" width="256" height="256" fill="{bg}"/>
{body}
</svg>
"""
    path.write_text(svg, encoding="utf-8")


def _write_svg_logo(path: Path, dark: bool = False, monochrome: str | None = None) -> None:
    bg = PALETTE["bg_dark"] if dark else PALETTE["bg_light"]
    text = monochrome or (PALETTE["white"] if dark else PALETTE["mono_dark"])
    sub = monochrome or (PALETTE["brand_turquoise"] if dark else PALETTE["brand_teal"])
    svg = f"""<svg xmlns="http://www.w3.org/2000/svg" width="2200" height="700" viewBox="0 0 2200 700">
  <rect x="0" y="0" width="2200" height="700" fill="{bg}"/>
  <rect x="100" y="120" width="420" height="420" rx="72" fill="none" stroke="{sub if monochrome else PALETTE["brand_turquoise"]}" stroke-width="32"/>
  <line x1="170" y1="205" x2="450" y2="205" stroke="{sub if monochrome else PALETTE["brand_turquoise"]}" stroke-width="20"/>
  <polyline points="190,300 255,350 190,402" fill="none" stroke="{sub if monochrome else PALETTE["brand_turquoise"]}" stroke-width="24" stroke-linecap="round" stroke-linejoin="round"/>
  <line x1="290" y1="402" x2="430" y2="402" stroke="{sub if monochrome else PALETTE["brand_turquoise"]}" stroke-width="20" stroke-linecap="round"/>
  <text x="620" y="350" fill="{text}" font-family="Arial, Helvetica, sans-serif" font-size="240" font-weight="700">EstabliSSH</text>
  <text x="625" y="500" fill="{sub}" font-family="Arial, Helvetica, sans-serif" font-size="92">by Felmabit</text>
  <rect x="1840" y="380" width="250" height="250" rx="36" fill="{PALETTE["brand_blue"]}"/>
  <rect x="1892" y="432" width="146" height="146" rx="28" fill="none" stroke="{PALETTE["brand_turquoise"]}" stroke-width="12"/>
  <line x1="1912" y1="462" x2="2018" y2="462" stroke="{PALETTE["brand_turquoise"]}" stroke-width="8"/>
  <polyline points="1920,500 1950,526 1920,552" fill="none" stroke="{PALETTE["brand_turquoise"]}" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>
  <line x1="1962" y1="552" x2="2010" y2="552" stroke="{PALETTE["brand_turquoise"]}" stroke-width="8" stroke-linecap="round"/>
</svg>
"""
    path.write_text(svg, encoding="utf-8")


def _sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _save_png(img: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, format="PNG")


def _create_brand_sources() -> Dict[str, Path]:
    originals = ASSETS / "originals"
    master_terminal = ASSETS / "master" / "terminal"
    master_network = ASSETS / "master" / "network"
    logos_light = ASSETS / "logos" / "light"
    logos_dark = ASSETS / "logos" / "dark"
    logos_mono = ASSETS / "logos" / "monochrome"
    symbols = ASSETS / "symbols"
    icons = ASSETS / "icons"
    splash = ASSETS / "splash"
    _ensure_dirs(
        [
            originals,
            master_terminal,
            master_network,
            logos_light,
            logos_dark,
            logos_mono,
            symbols,
            icons,
            splash,
            DISTRIBUTION / "windows",
            DISTRIBUTION / "linux",
            DISTRIBUTION / "macos",
            DISTRIBUTION / "ios",
            DISTRIBUTION / "android",
            DISTRIBUTION / "stores",
            DISTRIBUTION / "website",
            DISTRIBUTION / "repository",
            DISTRIBUTION / "previews",
        ]
    )

    symbol_terminal = _draw_terminal_symbol(1024, _hex(PALETTE["brand_turquoise"]), _hex(PALETTE["brand_blue"]))
    symbol_network = _draw_network_symbol(1024, _hex(PALETTE["brand_turquoise"]), _hex(PALETTE["brand_blue"]))
    icon_terminal = symbol_terminal.copy()
    icon_network = symbol_network.copy()

    original_terminal = originals / "EstabliSSH-logo.png"
    original_network = originals / "EstabliSSH-logo-red.png"
    if not original_terminal.exists():
        board = _compose_horizontal_logo(symbol_terminal, icon_terminal, dark=False)
        _save_png(board.resize((2400, 1600), Image.Resampling.LANCZOS), original_terminal)
    if not original_network.exists():
        board = _compose_horizontal_logo(symbol_network, icon_network, dark=False)
        _save_png(board.resize((2400, 1600), Image.Resampling.LANCZOS), original_network)

    _save_png(_compose_horizontal_logo(symbol_terminal, icon_terminal, dark=False), master_terminal / "establissh-logo-light.png")
    _save_png(_compose_horizontal_logo(symbol_terminal, icon_terminal, dark=True), master_terminal / "establissh-logo-dark.png")
    _save_png(_compose_horizontal_logo(symbol_network, icon_network, dark=False), master_network / "establissh-logo-light.png")
    _save_png(_compose_horizontal_logo(symbol_network, icon_network, dark=True), master_network / "establissh-logo-dark.png")

    _save_png(symbol_terminal, symbols / "establissh-symbol-terminal.png")
    _save_png(symbol_network, symbols / "establissh-symbol-network.png")
    _save_png(icon_terminal, icons / "app-icon-master-1024.png")
    _save_png(icon_network, icons / "app-icon-alt-network-1024.png")
    _save_png(symbol_terminal.convert("RGBA"), icons / "app-icon-foreground.png")
    mono = _draw_terminal_symbol(1024, _hex(PALETTE["white"]), (0, 0, 0, 0))
    _save_png(mono, icons / "app-icon-monochrome.png")

    _save_svg_symbol(symbols / "establissh-symbol-light.svg", "terminal", dark=False)
    _save_svg_symbol(symbols / "establissh-symbol-dark.svg", "terminal", dark=True)
    _save_svg_symbol(symbols / "establissh-symbol-white.svg", "terminal", dark=True, monochrome=PALETTE["white"])
    _save_svg_symbol(symbols / "establissh-symbol-black.svg", "terminal", dark=False, monochrome=PALETTE["mono_dark"])
    _save_svg_symbol(symbols / "establissh-symbol-network-light.svg", "network", dark=False)
    _save_svg_symbol(symbols / "establissh-symbol-network-dark.svg", "network", dark=True)
    _save_svg_symbol(symbols / "establissh-symbol-network-white.svg", "network", dark=True, monochrome=PALETTE["white"])
    _save_svg_symbol(symbols / "establissh-symbol-network-black.svg", "network", dark=False, monochrome=PALETTE["mono_dark"])

    _write_svg_logo(logos_light / "establissh-logo-light.svg", dark=False)
    _write_svg_logo(logos_dark / "establissh-logo-dark.svg", dark=True)
    _write_svg_logo(logos_mono / "establissh-logo-white.svg", dark=True, monochrome=PALETTE["white"])
    _write_svg_logo(logos_mono / "establissh-logo-black.svg", dark=False, monochrome=PALETTE["mono_dark"])

    _save_png(_compose_horizontal_logo(symbol_terminal, icon_terminal, dark=False), logos_light / "establissh-logo-light.png")
    _save_png(_compose_horizontal_logo(symbol_terminal, icon_terminal, dark=True), logos_dark / "establissh-logo-dark.png")
    _save_png(_compose_horizontal_logo(_draw_terminal_symbol(1024, _hex(PALETTE["white"]), (0, 0, 0, 0)), icon_terminal, dark=True), logos_mono / "establissh-logo-white.png")
    _save_png(_compose_horizontal_logo(_draw_terminal_symbol(1024, _hex(PALETTE["mono_dark"]), (0, 0, 0, 0)), icon_terminal, dark=False), logos_mono / "establissh-logo-black.png")

    for target in [256, 512, 1024, 2048]:
        for source, name in [
            (logos_light / "establissh-logo-light.png", "establissh-logo-light"),
            (logos_dark / "establissh-logo-dark.png", "establissh-logo-dark"),
            (symbols / "establissh-symbol-terminal.png", "establissh-symbol-light"),
            (symbols / "establissh-symbol-network.png", "establissh-symbol-network"),
        ]:
            image = Image.open(source).convert("RGBA")
            ratio = image.height / image.width
            resized = image.resize((target, max(1, int(target * ratio))), Image.Resampling.LANCZOS)
            _save_png(resized, source.parent / f"{name}-{target}.png")

    light_splash = Image.new("RGBA", (2048, 2048), _hex(PALETTE["bg_light"]))
    dark_splash = Image.new("RGBA", (2048, 2048), _hex(PALETTE["bg_dark"]))
    symbol_splash = symbol_terminal.resize((840, 840), Image.Resampling.LANCZOS)
    light_splash.alpha_composite(symbol_splash, (604, 604))
    dark_splash.alpha_composite(symbol_splash, (604, 604))
    _save_png(light_splash, splash / "splash-light.png")
    _save_png(dark_splash, splash / "splash-dark.png")

    return {
        "icon_master": icons / "app-icon-master-1024.png",
        "symbol_terminal": symbols / "establissh-symbol-terminal.png",
        "logo_light": logos_light / "establissh-logo-light.png",
        "logo_dark": logos_dark / "establissh-logo-dark.png",
        "splash_light": splash / "splash-light.png",
        "splash_dark": splash / "splash-dark.png",
        "original_terminal": original_terminal,
        "original_network": original_network,
    }


def _save_square(source: Path, target: Path, size: int, alpha: bool = True) -> None:
    src = Image.open(source).convert("RGBA")
    out = src.resize((size, size), Image.Resampling.LANCZOS)
    target.parent.mkdir(parents=True, exist_ok=True)
    if not alpha:
        rgb = Image.new("RGB", out.size, _hex(PALETTE["brand_blue"])[:3])
        rgb.paste(out, mask=out.split()[-1])
        rgb.save(target, format="PNG")
    else:
        out.save(target, format="PNG")


def _generate_platform_icons(icon_master: Path, splash_light: Path, splash_dark: Path) -> None:
    android_res = ROOT / "android" / "app" / "src" / "main" / "res"
    android_sizes = {
        "mipmap-mdpi/ic_launcher.png": 48,
        "mipmap-hdpi/ic_launcher.png": 72,
        "mipmap-xhdpi/ic_launcher.png": 96,
        "mipmap-xxhdpi/ic_launcher.png": 144,
        "mipmap-xxxhdpi/ic_launcher.png": 192,
    }
    for relative, size in android_sizes.items():
        _save_square(icon_master, android_res / relative, size)
    adaptive_sizes = {
        "mipmap-mdpi/ic_launcher_foreground.png": 108,
        "mipmap-hdpi/ic_launcher_foreground.png": 162,
        "mipmap-xhdpi/ic_launcher_foreground.png": 216,
        "mipmap-xxhdpi/ic_launcher_foreground.png": 324,
        "mipmap-xxxhdpi/ic_launcher_foreground.png": 432,
        "mipmap-mdpi/ic_launcher_monochrome.png": 108,
        "mipmap-hdpi/ic_launcher_monochrome.png": 162,
        "mipmap-xhdpi/ic_launcher_monochrome.png": 216,
        "mipmap-xxhdpi/ic_launcher_monochrome.png": 324,
        "mipmap-xxxhdpi/ic_launcher_monochrome.png": 432,
    }
    mono_source = ASSETS / "icons" / "app-icon-monochrome.png"
    for relative, size in adaptive_sizes.items():
        source = mono_source if "monochrome" in relative else icon_master
        _save_square(source, android_res / relative, size)
    bg_xml = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
"""
    for folder in ("mipmap-anydpi-v26",):
        p = android_res / folder
        p.mkdir(parents=True, exist_ok=True)
        (p / "ic_launcher.xml").write_text(bg_xml, encoding="utf-8")
        (p / "ic_launcher_round.xml").write_text(bg_xml, encoding="utf-8")
    colors_xml = """<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#0B2A4A</color>
</resources>
"""
    values = android_res / "values"
    values.mkdir(parents=True, exist_ok=True)
    (values / "ic_launcher_colors.xml").write_text(colors_xml, encoding="utf-8")
    values_night = android_res / "values-night"
    values_night.mkdir(parents=True, exist_ok=True)
    (values_night / "ic_launcher_colors.xml").write_text(colors_xml, encoding="utf-8")

    ios_icons = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    ios_sizes = [
        ("Icon-App-20x20@1x.png", 20, True),
        ("Icon-App-20x20@2x.png", 40, True),
        ("Icon-App-20x20@3x.png", 60, True),
        ("Icon-App-29x29@1x.png", 29, True),
        ("Icon-App-29x29@2x.png", 58, True),
        ("Icon-App-29x29@3x.png", 87, True),
        ("Icon-App-40x40@1x.png", 40, True),
        ("Icon-App-40x40@2x.png", 80, True),
        ("Icon-App-40x40@3x.png", 120, True),
        ("Icon-App-60x60@2x.png", 120, True),
        ("Icon-App-60x60@3x.png", 180, True),
        ("Icon-App-76x76@1x.png", 76, True),
        ("Icon-App-76x76@2x.png", 152, True),
        ("Icon-App-83.5x83.5@2x.png", 167, True),
        ("Icon-App-1024x1024@1x.png", 1024, False),
    ]
    for name, size, alpha in ios_sizes:
        _save_square(icon_master, ios_icons / name, size, alpha=alpha)

    launch_ios = ROOT / "ios" / "Runner" / "Assets.xcassets" / "LaunchImage.imageset"
    for name, size in [("LaunchImage.png", 168), ("LaunchImage@2x.png", 336), ("LaunchImage@3x.png", 504)]:
        _save_square(splash_light, launch_ios / name, size)

    mac_icons = ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    for size in (16, 32, 64, 128, 256, 512, 1024):
        _save_square(icon_master, mac_icons / f"app_icon_{size}.png", size)

    windows_icon = ROOT / "windows" / "runner" / "resources" / "app_icon.ico"
    ico_sizes = [256, 128, 96, 64, 48, 40, 32, 24, 20, 16]
    src = Image.open(icon_master).convert("RGBA")
    frames = [src.resize((size, size), Image.Resampling.LANCZOS) for size in ico_sizes]
    frames[0].save(
        windows_icon,
        format="ICO",
        append_images=frames[1:],
        sizes=[(size, size) for size in ico_sizes],
    )

    linux_sizes = [16, 22, 24, 32, 48, 64, 96, 128, 256, 512]
    for size in linux_sizes:
        target = ROOT / "linux" / "runner" / "resources" / "hicolor" / f"{size}x{size}" / "apps" / "establissh.png"
        _save_square(icon_master, target, size)
        _save_square(icon_master, DISTRIBUTION / "linux" / f"establissh-{size}.png", size)
    svg_target = ROOT / "linux" / "runner" / "resources" / "establissh.svg"
    svg_target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(ASSETS / "symbols" / "establissh-symbol-light.svg", svg_target)

    shutil.copyfile(windows_icon, DISTRIBUTION / "windows" / "app_icon.ico")
    _save_square(icon_master, DISTRIBUTION / "macos" / "app_icon_1024.png", 1024)
    _save_square(icon_master, DISTRIBUTION / "ios" / "app_icon_1024.png", 1024)
    _save_square(icon_master, DISTRIBUTION / "android" / "app_icon_512.png", 512)

    stores = DISTRIBUTION / "stores"
    _save_square(icon_master, stores / "google-play-icon.png", 512)
    _save_square(icon_master, stores / "icon-192x192.png", 192)
    _save_square(icon_master, stores / "icon-512x512.png", 512)
    _save_square(icon_master, stores / "icon-maskable-512x512.png", 512)
    _save_square(icon_master, stores / "apple-touch-icon.png", 180)
    _save_square(icon_master, stores / "favicon-16x16.png", 16)
    _save_square(icon_master, stores / "favicon-32x32.png", 32)
    _save_square(icon_master, stores / "favicon-48x48.png", 48)
    Image.open(icon_master).resize((32, 32), Image.Resampling.LANCZOS).save(stores / "favicon.ico", format="ICO")
    shutil.copyfile(ASSETS / "symbols" / "establissh-symbol-light.svg", stores / "favicon.svg")

    feature = Image.new("RGBA", (1024, 500), _hex(PALETTE["bg_dark"]))
    logo = Image.open(ASSETS / "logos" / "dark" / "establissh-logo-dark.png").convert("RGBA")
    logo = logo.resize((820, 260), Image.Resampling.LANCZOS)
    feature.alpha_composite(logo, (102, 120))
    _save_png(feature, stores / "google-play-feature.png")

    website = DISTRIBUTION / "website"
    repository = DISTRIBUTION / "repository"
    _ensure_dirs([website, repository])
    for src, name in [
        (ASSETS / "logos" / "light" / "establissh-logo-light.png", "logo-header-light.png"),
        (ASSETS / "logos" / "dark" / "establissh-logo-dark.png", "logo-header-dark.png"),
        (ASSETS / "logos" / "monochrome" / "establissh-logo-white.png", "logo-footer-white.png"),
    ]:
        shutil.copyfile(src, website / name)
    social = Image.new("RGBA", (1200, 630), _hex(PALETTE["bg_dark"]))
    social_logo = Image.open(ASSETS / "logos" / "dark" / "establissh-logo-dark.png").convert("RGBA").resize((900, 286), Image.Resampling.LANCZOS)
    social.alpha_composite(social_logo, (150, 172))
    _save_png(social, website / "social-share-1200x630.png")

    shutil.copyfile(ASSETS / "logos" / "light" / "establissh-logo-light.png", repository / "logo-readme-light.png")
    shutil.copyfile(ASSETS / "logos" / "dark" / "establissh-logo-dark.png", repository / "logo-readme-dark.png")
    shutil.copyfile(ASSETS / "symbols" / "establissh-symbol-terminal.png", repository / "symbol.png")
    cover = Image.new("RGBA", (1280, 640), _hex(PALETTE["bg_light"]))
    cover_logo = Image.open(ASSETS / "logos" / "light" / "establissh-logo-light.png").convert("RGBA").resize((980, 312), Image.Resampling.LANCZOS)
    cover.alpha_composite(cover_logo, (150, 140))
    _save_png(cover, repository / "repository-cover-1280x640.png")

    previews = DISTRIBUTION / "previews"
    _ensure_dirs([previews])
    overview = Image.new("RGBA", (2200, 1600), _hex(PALETTE["bg_light"]))
    draw = ImageDraw.Draw(overview)
    draw.text((80, 40), "EstabliSSH branding overview", fill=_hex(PALETTE["mono_dark"]), font=_font(56, bold=True))
    samples = [
        ("Logo light", ASSETS / "logos" / "light" / "establissh-logo-light.png", (80, 140), (900, 285)),
        ("Logo dark", ASSETS / "logos" / "dark" / "establissh-logo-dark.png", (1180, 140), (900, 285)),
        ("Symbol terminal", ASSETS / "symbols" / "establissh-symbol-terminal.png", (180, 520), (320, 320)),
        ("Symbol network", ASSETS / "symbols" / "establissh-symbol-network.png", (620, 520), (320, 320)),
        ("App icon", ASSETS / "icons" / "app-icon-master-1024.png", (1060, 520), (320, 320)),
        ("Google Play icon", stores / "google-play-icon.png", (1500, 520), (320, 320)),
        ("Splash light", ASSETS / "splash" / "splash-light.png", (180, 940), (440, 440)),
        ("Splash dark", ASSETS / "splash" / "splash-dark.png", (720, 940), (440, 440)),
    ]
    for label, src, (x, y), (w, h) in samples:
        image = Image.open(src).convert("RGBA").resize((w, h), Image.Resampling.LANCZOS)
        overview.alpha_composite(image, (x, y))
        draw.text((x, y - 34), label, fill=_hex(PALETTE["mono_dark"]), font=_font(26, bold=False))
    _save_png(overview, previews / "brand-overview.png")

    sizes_panel = Image.new("RGBA", (1800, 460), _hex(PALETTE["bg_dark"]))
    panel_draw = ImageDraw.Draw(sizes_panel)
    panel_draw.text((40, 24), "Icon legibility preview", fill=_hex(PALETTE["white"]), font=_font(42, bold=True))
    x = 70
    for size in [16, 24, 32, 48, 64, 128, 256, 512]:
        icon = Image.open(icon_master).convert("RGBA").resize((size, size), Image.Resampling.LANCZOS)
        y = 180 - size // 2
        sizes_panel.alpha_composite(icon, (x, y))
        panel_draw.text((x - 6, 300), str(size), fill=_hex(PALETTE["white"]), font=_font(24, bold=False))
        x += 200
    _save_png(sizes_panel, previews / "icon-sizes.png")


@dataclass
class Record:
    path: str
    format: str
    width: int
    height: int
    bytes: int
    alpha: bool
    state: str
    purpose: str


def _scan_images() -> List[Record]:
    roots = [ASSETS, DISTRIBUTION, ROOT / "android" / "app" / "src" / "main" / "res", ROOT / "ios" / "Runner" / "Assets.xcassets", ROOT / "macos" / "Runner" / "Assets.xcassets", ROOT / "windows" / "runner" / "resources", ROOT / "linux" / "runner" / "resources"]
    records: List[Record] = []
    for base in roots:
        if not base.exists():
            continue
        for path in base.rglob("*"):
            if not path.is_file():
                continue
            suffix = path.suffix.lower()
            if suffix not in {".png", ".svg", ".ico"}:
                continue
            rel = path.relative_to(ROOT).as_posix()
            if suffix == ".svg":
                text = path.read_text(encoding="utf-8", errors="ignore")
                state = "ok" if "<image" not in text else "embedded-raster"
                records.append(Record(rel, "svg", 0, 0, path.stat().st_size, False, state, "vector asset"))
                continue
            with Image.open(path) as image:
                alpha = "A" in image.getbands()
                state = "ok"
                if "nexo" in rel.lower():
                    state = "legacy-brand"
                records.append(Record(rel, suffix[1:], image.width, image.height, path.stat().st_size, alpha, state, "generated asset"))
    return sorted(records, key=lambda x: x.path)


def _write_inventory(records: List[Record]) -> None:
    out_dir = DISTRIBUTION
    out_dir.mkdir(parents=True, exist_ok=True)
    json_path = out_dir / "inventory.json"
    csv_path = out_dir / "inventory.csv"
    md_path = out_dir / "inventory.md"
    payload = [
        {
            "path": item.path,
            "format": item.format,
            "width": item.width,
            "height": item.height,
            "bytes": item.bytes,
            "alpha": item.alpha,
            "state": item.state,
            "purpose": item.purpose,
        }
        for item in records
    ]
    json_path.write_text(json.dumps(payload, indent=2, ensure_ascii=False), encoding="utf-8")
    with csv_path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.writer(handle)
        writer.writerow(["path", "format", "width", "height", "bytes", "alpha", "state", "purpose"])
        for item in records:
            writer.writerow([item.path, item.format, item.width, item.height, item.bytes, item.alpha, item.state, item.purpose])
    lines = [
        "| Archivo | Formato | Dimensiones | Bytes | Alpha | Estado |",
        "|---|---|---:|---:|---|---|",
    ]
    for item in records:
        size = f"{item.width}x{item.height}" if item.width and item.height else "-"
        lines.append(f"| `{item.path}` | {item.format} | {size} | {item.bytes} | {'sí' if item.alpha else 'no'} | {item.state} |")
    md_path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def _write_original_checksums(paths: Iterable[Path]) -> None:
    checks = []
    for path in paths:
        rel = path.relative_to(ROOT).as_posix()
        with Image.open(path) as image:
            checks.append(
                {
                    "path": rel,
                    "width": image.width,
                    "height": image.height,
                    "sha256": _sha256(path),
                }
            )
    output = ASSETS / "originals" / "checksums.json"
    output.write_text(json.dumps(checks, indent=2), encoding="utf-8")


def generate_brand_assets() -> None:
    created = _create_brand_sources()
    _write_original_checksums([created["original_terminal"], created["original_network"]])
    _generate_platform_icons(created["icon_master"], created["splash_light"], created["splash_dark"])
    records = _scan_images()
    _write_inventory(records)
    print(f"Generated branding assets: {len(records)} items inventoried.")


def validate_brand_assets() -> int:
    required = [
        ASSETS / "originals" / "EstabliSSH-logo.png",
        ASSETS / "originals" / "EstabliSSH-logo-red.png",
        ASSETS / "icons" / "app-icon-master-1024.png",
        ROOT / "windows" / "runner" / "resources" / "app_icon.ico",
        ROOT / "android" / "app" / "src" / "main" / "res" / "mipmap-xxxhdpi" / "ic_launcher.png",
        ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset" / "Icon-App-1024x1024@1x.png",
        ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset" / "app_icon_1024.png",
        DISTRIBUTION / "previews" / "brand-overview.png",
        DISTRIBUTION / "previews" / "icon-sizes.png",
    ]
    failures: List[str] = []
    warnings: List[str] = []
    for path in required:
        if not path.exists():
            failures.append(f"Missing file: {path.relative_to(ROOT)}")
            continue
        if path.stat().st_size == 0:
            failures.append(f"Empty file: {path.relative_to(ROOT)}")
    records = _scan_images()
    _write_inventory(records)
    expected_png_sizes = {
        ROOT / "android" / "app" / "src" / "main" / "res" / "mipmap-mdpi" / "ic_launcher.png": (48, 48),
        ROOT / "android" / "app" / "src" / "main" / "res" / "mipmap-hdpi" / "ic_launcher.png": (72, 72),
        ROOT / "android" / "app" / "src" / "main" / "res" / "mipmap-xhdpi" / "ic_launcher.png": (96, 96),
        ROOT / "android" / "app" / "src" / "main" / "res" / "mipmap-xxhdpi" / "ic_launcher.png": (144, 144),
        ROOT / "android" / "app" / "src" / "main" / "res" / "mipmap-xxxhdpi" / "ic_launcher.png": (192, 192),
        ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset" / "app_icon_1024.png": (1024, 1024),
        ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset" / "Icon-App-1024x1024@1x.png": (1024, 1024),
        ASSETS / "icons" / "app-icon-master-1024.png": (1024, 1024),
    }
    for path, (w, h) in expected_png_sizes.items():
        if not path.exists():
            continue
        with Image.open(path) as image:
            if image.width != w or image.height != h:
                failures.append(
                    f"Wrong dimensions for {path.relative_to(ROOT)}: {image.width}x{image.height} (expected {w}x{h})"
                )
    ico_path = ROOT / "windows" / "runner" / "resources" / "app_icon.ico"
    if ico_path.exists():
        try:
            with Image.open(ico_path) as ico:
                frames = set()
                for frame in range(getattr(ico, "n_frames", 1)):
                    ico.seek(frame)
                    frames.add((ico.width, ico.height))
            required_frames = {(16, 16), (20, 20), (24, 24), (32, 32), (40, 40), (48, 48), (64, 64), (96, 96), (128, 128), (256, 256)}
            missing = sorted(required_frames - frames)
            if missing:
                warnings.append(f"ICO missing sizes: {missing}")
        except Exception as error:
            failures.append(f"Invalid ICO format: {error}")
    for record in records:
        if record.state in {"embedded-raster", "legacy-brand"}:
            failures.append(f"Invalid state `{record.state}` for {record.path}")
    if failures:
        print("Brand asset validation failed:")
        for failure in failures:
            print(f" - {failure}")
        return 1
    if warnings:
        print("Brand asset validation warnings:")
        for warning in warnings:
            print(f" - {warning}")
    print(f"Brand asset validation passed ({len(records)} assets).")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate and validate EstabliSSH branding assets.")
    parser.add_argument("command", choices=["generate", "platform", "validate"])
    args = parser.parse_args()
    if args.command in {"generate", "platform"}:
        generate_brand_assets()
        return 0
    if args.command == "validate":
        return validate_brand_assets()
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
