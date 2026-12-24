#!/usr/bin/env python3
"""生成各平台应用图标。

用法：
    python3 tool/generate_icons.py          # 重新生成全部图标
    python3 tool/generate_icons.py --check  # 只检查产物是否齐全

设计：深蓝渐变底 + 3×3 九宫格，五个高亮格代表数独与应用的配色。
覆盖：Android（旧版 + 自适应图标）、iOS、macOS、Windows ICO、Linux PNG。
只依赖 Pillow，不需要联网。
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

try:
    from PIL import Image, ImageDraw, ImageFilter, ImageFont
except ImportError:
    sys.exit("[!] Pillow is required: python -m pip install pillow")

ROOT = Path(__file__).resolve().parent.parent

# 配色与 lib/theme/app_theme.dart 保持一致
BG_TOP = (10, 14, 20)
BG_BOTTOM = (20, 32, 56)
TILE_DARK = (18, 26, 40)
TILE_BORDER = (58, 82, 116)
DIGIT_LIGHT = (233, 240, 250)
ACCENTS = {
    "blue": (79, 156, 255),
    "cyan": (34, 211, 238),
    "emerald": (52, 211, 153),
    "violet": (192, 132, 252),
    "amber": (251, 191, 36),
}

# 3×3 盘面：数字与高亮颜色（None 表示深色格）
BOARD = [
    [("5", "blue"), ("3", None), ("7", "violet")],
    [("6", None), ("9", "cyan"), ("1", None)],
    [("2", "emerald"), ("8", None), ("4", "amber")],
]

IOS_ICONS = {
    "Icon-App-20x20@1x.png": 20,
    "Icon-App-20x20@2x.png": 40,
    "Icon-App-20x20@3x.png": 60,
    "Icon-App-29x29@1x.png": 29,
    "Icon-App-29x29@2x.png": 58,
    "Icon-App-29x29@3x.png": 87,
    "Icon-App-40x40@1x.png": 40,
    "Icon-App-40x40@2x.png": 80,
    "Icon-App-40x40@3x.png": 120,
    "Icon-App-60x60@2x.png": 120,
    "Icon-App-60x60@3x.png": 180,
    "Icon-App-76x76@1x.png": 76,
    "Icon-App-76x76@2x.png": 152,
    "Icon-App-83.5x83.5@2x.png": 167,
    "Icon-App-1024x1024@1x.png": 1024,
}

MACOS_ICONS = {
    "app_icon_16.png": 16,
    "app_icon_32.png": 32,
    "app_icon_64.png": 64,
    "app_icon_128.png": 128,
    "app_icon_256.png": 256,
    "app_icon_512.png": 512,
    "app_icon_1024.png": 1024,
}

ANDROID_LEGACY = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}

ANDROID_FOREGROUND = {
    "mipmap-mdpi": 108,
    "mipmap-hdpi": 162,
    "mipmap-xhdpi": 216,
    "mipmap-xxhdpi": 324,
    "mipmap-xxxhdpi": 432,
}

ICON_BG = "#0B1220"


def find_font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    """找一个能画数字的粗体字体。"""
    candidates = [
        "C:/Windows/Fonts/arialbd.ttf",
        "C:/Windows/Fonts/segoeuib.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
        "/Library/Fonts/Arial Bold.ttf",
    ]
    for path in candidates:
        if Path(path).exists():
            try:
                return ImageFont.truetype(path, size)
            except OSError:
                continue
    return ImageFont.load_default()


def _background(size: int, rounded: bool) -> Image.Image:
    """深蓝渐变背景 + 中心柔光；rounded=True 时四角透明。"""
    scale = 1
    base = Image.new("RGB", (size * scale, size * scale), BG_TOP)
    px = base.load()
    for y in range(size):
        ty = y / max(1, size - 1)
        for x in range(size):
            tx = x / max(1, size - 1)
            t = (tx * 0.35 + ty * 0.65)
            r = round(BG_TOP[0] + (BG_BOTTOM[0] - BG_TOP[0]) * t)
            g = round(BG_TOP[1] + (BG_BOTTOM[1] - BG_TOP[1]) * t)
            b = round(BG_TOP[2] + (BG_BOTTOM[2] - BG_TOP[2]) * t)
            px[x, y] = (r, g, b)
    image = base.convert("RGBA")

    # 中心与左上柔光
    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse(
        (-size * 0.18, -size * 0.15, size * 0.62, size * 0.65),
        fill=(79, 156, 255, 70),
    )
    gd.ellipse(
        (size * 0.42, size * 0.38, size * 1.22, size * 1.18),
        fill=(168, 85, 247, 60),
    )
    glow = glow.filter(ImageFilter.GaussianBlur(size * 0.12))
    image.alpha_composite(glow)

    if rounded:
        margin = round(size * 0.06)
        radius = round(size * 0.22)
        mask = Image.new("L", (size, size), 0)
        md = ImageDraw.Draw(mask)
        md.rounded_rectangle(
            (margin, margin, size - margin, size - margin),
            radius=radius,
            fill=255,
        )
        image.putalpha(mask)
    return image


def _draw_board(
    image: Image.Image,
    box: tuple[float, float, float, float],
    *,
    rounded_tiles: bool = True,
    shadow: bool = True,
) -> None:
    """在给定正方形区域内画 3×3 盘面。坐标均为目标像素。"""
    x0, y0, x1, y1 = box
    side = x1 - x0
    gap = side * 0.045
    tile = (side - gap * 2) / 3
    radius = tile * 0.2

    # 盘面底部柔光 / 阴影
    if shadow:
        shadow_layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
        sd = ImageDraw.Draw(shadow_layer)
        sd.rounded_rectangle(
            (x0 - side * 0.05, y0 - side * 0.03, x1 + side * 0.05, y1 + side * 0.08),
            radius=side * 0.12,
            fill=(0, 0, 0, 120),
        )
        shadow_layer = shadow_layer.filter(ImageFilter.GaussianBlur(side * 0.05))
        image.alpha_composite(shadow_layer)

    layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    font = find_font(round(tile * 0.58))

    for r in range(3):
        for c in range(3):
            digit, accent_name = BOARD[r][c]
            tx = x0 + c * (tile + gap)
            ty = y0 + r * (tile + gap)
            rect = (tx, ty, tx + tile, ty + tile)
            if accent_name is None:
                fill = (*TILE_DARK, 235)
                outline = (*TILE_BORDER, 255)
                fg = DIGIT_LIGHT
                width = max(2, round(tile * 0.035))
            else:
                color = ACCENTS[accent_name]
                fill = (*color, 255)
                outline = (255, 255, 255, 80)
                fg = (8, 14, 28)
                width = max(2, round(tile * 0.03))
            if rounded_tiles:
                draw.rounded_rectangle(
                    rect,
                    radius=radius,
                    fill=fill,
                    outline=outline,
                    width=width,
                )
            else:
                draw.rectangle(rect, fill=fill, outline=outline, width=width)
            # 高亮格顶部一条柔和反光
            if accent_name is not None:
                gloss = Image.new("RGBA", image.size, (0, 0, 0, 0))
                gd = ImageDraw.Draw(gloss)
                gd.rounded_rectangle(
                    (tx + tile * 0.1, ty + tile * 0.08, tx + tile * 0.9, ty + tile * 0.38),
                    radius=radius * 0.6,
                    fill=(255, 255, 255, 45),
                )
                layer.alpha_composite(gloss)
            draw.text(
                (tx + tile / 2, ty + tile / 2 + tile * 0.015),
                digit,
                font=font,
                fill=(*fg, 255),
                anchor="mm",
            )
    image.alpha_composite(layer)


def render_icon(size: int, style: str = "full") -> Image.Image:
    """style: full（满幅盘面）/ rounded（圆角桌面图标）/ foreground（透明前景）。"""
    # 2 倍超采样，缩小时更平滑；小尺寸直接用目标尺寸避免耗时
    ss = 2 if size <= 512 else 1
    work = size * ss
    if style == "foreground":
        image = Image.new("RGBA", (work, work), (0, 0, 0, 0))
        # 自适应图标安全区：图形放在中间约 66%
        inset = work * 0.17
        _draw_board(
            image,
            (inset, inset, work - inset, work - inset),
            shadow=False,
        )
    elif style == "rounded":
        image = _background(work, rounded=True)
        inset = work * 0.18
        _draw_board(image, (inset, inset, work - inset, work - inset))
    else:
        image = _background(work, rounded=False)
        inset = work * 0.14
        _draw_board(image, (inset, inset, work - inset, work - inset))
    if ss != 1:
        image = image.resize((size, size), Image.LANCZOS)
    return image


def save(image: Image.Image, path: Path) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.suffix.lower() == ".ico":
        sizes = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
        image.resize((256, 256), Image.LANCZOS).save(path, format="ICO", sizes=sizes)
    else:
        if path.suffix.lower() == ".png" and image.mode != "RGBA":
            image = image.convert("RGBA")
        image.save(path, format="PNG" if path.suffix.lower() == ".png" else None, optimize=True)
    return path


def expected_files() -> list[Path]:
    files: list[Path] = []
    files.append(ROOT / "windows/runner/resources/app_icon.ico")
    files.append(ROOT / "linux/runner/resources/app_icon.png")
    files.append(ROOT / "assets/icon/app_icon.png")
    for name, _ in IOS_ICONS.items():
        files.append(ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset" / name)
    for name, _ in MACOS_ICONS.items():
        files.append(ROOT / "macos/Runner/Assets.xcassets/AppIcon.appiconset" / name)
    for folder in ANDROID_LEGACY:
        files.append(ROOT / "android/app/src/main/res" / folder / "ic_launcher.png")
    for folder in ANDROID_FOREGROUND:
        files.append(ROOT / "android/app/src/main/res" / folder / "ic_launcher_foreground.png")
    files.append(ROOT / "android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml")
    files.append(ROOT / "android/app/src/main/res/mipmap-anydpi-v26/ic_launcher_round.xml")
    files.append(ROOT / "android/app/src/main/res/values/colors.xml")
    return files


def generate() -> list[Path]:
    written: list[Path] = []

    full_1024 = render_icon(1024, "full")
    rounded_1024 = render_icon(1024, "rounded")

    # 保留一份主视觉（桌面图标 / 文档用）
    written.append(save(full_1024, ROOT / "assets/icon/app_icon.png"))
    written.append(save(rounded_1024, ROOT / "linux/runner/resources/app_icon.png"))

    # iOS：不透明满幅，系统自己裁圆角
    for name, size in IOS_ICONS.items():
        image = full_1024.resize((size, size), Image.LANCZOS).convert("RGB")
        written.append(
            save(image, ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset" / name)
        )

    # macOS：圆角透明边，符合 Big Sur 后的图标观感
    for name, size in MACOS_ICONS.items():
        image = rounded_1024.resize((size, size), Image.LANCZOS)
        written.append(
            save(image, ROOT / "macos/Runner/Assets.xcassets/AppIcon.appiconset" / name)
        )

    # Windows 多尺寸 ICO
    ico_images = [render_icon(s, "rounded") for s in (16, 24, 32, 48, 64, 128, 256)]
    ico_path = ROOT / "windows/runner/resources/app_icon.ico"
    ico_path.parent.mkdir(parents=True, exist_ok=True)
    ico_images[-1].save(
        ico_path,
        format="ICO",
        sizes=[(img.width, img.height) for img in ico_images],
    )
    written.append(ico_path)

    # Android 旧版图标
    for folder, size in ANDROID_LEGACY.items():
        image = full_1024.resize((size, size), Image.LANCZOS)
        written.append(
            save(image, ROOT / "android/app/src/main/res" / folder / "ic_launcher.png")
        )

    # Android 自适应图标前景（透明底）
    foreground_432 = render_icon(432, "foreground")
    for folder, size in ANDROID_FOREGROUND.items():
        image = foreground_432.resize((size, size), Image.LANCZOS)
        written.append(
            save(
                image,
                ROOT / "android/app/src/main/res" / folder / "ic_launcher_foreground.png",
            )
        )
    adaptive = f"""<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
"""
    for name in ("ic_launcher.xml", "ic_launcher_round.xml"):
        path = ROOT / "android/app/src/main/res/mipmap-anydpi-v26" / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(adaptive, encoding="utf-8")
        written.append(path)
    colors = f"""<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">{ICON_BG}</color>
</resources>
"""
    colors_path = ROOT / "android/app/src/main/res/values/colors.xml"
    colors_path.write_text(colors, encoding="utf-8")
    written.append(colors_path)
    return written


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="只检查产物是否存在")
    args = parser.parse_args()
    files = expected_files()
    if args.check:
        missing = [p for p in files if not p.exists() or p.stat().st_size == 0]
        if missing:
            print("[!] missing icons: " + ", ".join(str(p.relative_to(ROOT)) for p in missing))
            return 1
        print(f"[ok] all {len(files)} icon files are present")
        return 0
    written = generate()
    print(f"[ok] generated {len(written)} icon files")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
