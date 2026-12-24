#!/usr/bin/env python3
"""从 logo.jpg 生成各平台应用图标。

用法：
    python3 tool/generate_icons.py          # 重新生成全部图标
    python3 tool/generate_icons.py --check  # 只检查产物是否齐全

设计：以仓库根目录的 logo.jpg 为唯一来源，按平台需要裁切 / 圆角 / 前景层处理。
覆盖：Android（旧版 + 自适应图标）、iOS、macOS、Windows ICO、Linux PNG。
只依赖 Pillow，不需要联网。
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

try:
    from PIL import Image, ImageDraw
except ImportError:
    sys.exit("[!] Pillow is required: python -m pip install pillow")

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "logo.jpg"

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


def _hex(color: tuple[int, int, int]) -> str:
    return "#{:02X}{:02X}{:02X}".format(*color)


def load_source() -> Image.Image:
    """读取 logo.jpg 并裁成正方形（居中裁切，不拉伸变形）。"""
    if not SOURCE.exists():
        sys.exit(f"[!] source logo not found: {SOURCE}")
    image = Image.open(SOURCE).convert("RGB")
    w, h = image.size
    side = min(w, h)
    left = (w - side) // 2
    top = (h - side) // 2
    return image.crop((left, top, left + side, top + side))


def render_full(logo: Image.Image, size: int) -> Image.Image:
    """满幅不透明图标（iOS / Android 旧版 / 主视觉）。"""
    return logo.resize((size, size), Image.LANCZOS)


def render_rounded(logo: Image.Image, size: int) -> Image.Image:
    """随系统裁圆角的桌面图标：圆角透明边，符合 Big Sur 后的观感。"""
    image = logo.resize((size, size), Image.LANCZOS).convert("RGBA")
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


def render_foreground(logo: Image.Image, size: int) -> Image.Image:
    """Android 自适应图标前景：logo 落在中央安全区，四周用边缘色延展。"""
    # 自适应图标画布 108dp，可见遮罩约 72dp；把 logo 放在中央约 66% 区域。
    inner = round(size * 0.66)
    offset = (size - inner) // 2
    scaled = logo.resize((inner, inner), Image.LANCZOS)

    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))

    # 四周由 logo 边缘像素延展填充，保证被任意形状遮罩裁切时仍与 logo 自然衔接
    top_row = scaled.crop((0, 0, inner, 1)).resize((inner, offset), Image.LANCZOS)
    bottom_row = scaled.crop((0, inner - 1, inner, inner)).resize(
        (inner, size - inner - offset), Image.LANCZOS
    )
    left_col = scaled.crop((0, 0, 1, inner)).resize((offset, inner), Image.LANCZOS)
    right_col = scaled.crop((inner - 1, 0, inner, inner)).resize(
        (size - inner - offset, inner), Image.LANCZOS
    )
    canvas.paste(top_row.convert("RGBA"), (offset, 0))
    canvas.paste(bottom_row.convert("RGBA"), (offset, offset + inner))
    canvas.paste(left_col.convert("RGBA"), (0, offset))
    canvas.paste(right_col.convert("RGBA"), (offset + inner, offset))

    # 四角用最近角像素补齐
    corners = {
        (0, 0): scaled.getpixel((0, 0)),
        (offset + inner, 0): scaled.getpixel((inner - 1, 0)),
        (0, offset + inner): scaled.getpixel((0, inner - 1)),
        (offset + inner, offset + inner): scaled.getpixel((inner - 1, inner - 1)),
    }
    draw = ImageDraw.Draw(canvas)
    for (cx, cy), color in corners.items():
        if cx == 0 and cy == 0:
            box = (0, 0, offset - 1, offset - 1)
        elif cx > 0 and cy == 0:
            box = (cx, 0, size - 1, offset - 1)
        elif cx == 0 and cy > 0:
            box = (0, cy, offset - 1, size - 1)
        else:
            box = (cx, cy, size - 1, size - 1)
        draw.rectangle(box, fill=(*color, 255))

    canvas.paste(scaled.convert("RGBA"), (offset, offset))
    return canvas


def save(image: Image.Image, path: Path) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.suffix.lower() == ".ico":
        sizes = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
        image.resize((256, 256), Image.LANCZOS).save(path, format="ICO", sizes=sizes)
    else:
        # iOS 图标不允许带 alpha 通道，RGB 保持原样（RGBA 则保留透明边）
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
    logo = load_source()
    written: list[Path] = []

    full_1024 = render_full(logo, 1024)
    rounded_1024 = render_rounded(logo, 1024)

    # 保留一份主视觉（桌面图标 / 文档用）
    written.append(save(full_1024, ROOT / "assets/icon/app_icon.png"))
    written.append(save(rounded_1024, ROOT / "linux/runner/resources/app_icon.png"))

    # iOS：不透明满幅，系统自己裁圆角
    for name, size in IOS_ICONS.items():
        image = full_1024.resize((size, size), Image.LANCZOS).convert("RGB")
        written.append(
            save(image, ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset" / name)
        )

    # macOS：圆角透明边
    for name, size in MACOS_ICONS.items():
        image = rounded_1024.resize((size, size), Image.LANCZOS)
        written.append(
            save(image, ROOT / "macos/Runner/Assets.xcassets/AppIcon.appiconset" / name)
        )

    # Windows 多尺寸 ICO
    ico_images = [render_rounded(logo, s) for s in (16, 24, 32, 48, 64, 128, 256)]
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

    # Android 自适应图标前景
    foreground_432 = render_foreground(logo, 432)
    for folder, size in ANDROID_FOREGROUND.items():
        image = foreground_432.resize((size, size), Image.LANCZOS)
        written.append(
            save(
                image,
                ROOT / "android/app/src/main/res" / folder / "ic_launcher_foreground.png",
            )
        )

    # 背景色取 logo 左上角颜色，与前景边缘延展色一致
    bg_color = logo.getpixel((0, 0))
    adaptive = """<?xml version="1.0" encoding="utf-8"?>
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
    <color name="ic_launcher_background">{_hex(bg_color)}</color>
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
