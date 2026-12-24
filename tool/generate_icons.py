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


# ---------------------------------------------------------------- 托盘菜单图标
# 托盘菜单项需要 32×32 的小图标；先用 4 倍画布绘制再缩小，保证边缘平滑。
TRAY_ICON_FILES = {
    "appearance.png",
    "language.png",
    "version.png",
    "theme_system.png",
    "theme_light.png",
    "theme_dark.png",
    "lang_zh_hans.png",
    "lang_zh_hant.png",
    "lang_en.png",
    "lang_ja.png",
    "lang_es.png",
    "show_window.png",
    "quit.png",
}

TRAY_DRAW = 128
TRAY_SIZE = 32

TRAY_BLUE = (79, 156, 255, 255)
TRAY_CYAN = (34, 211, 238, 255)
TRAY_GREEN = (52, 211, 153, 255)
TRAY_VIOLET = (192, 132, 252, 255)
TRAY_ORANGE = (255, 122, 89, 255)
TRAY_YELLOW = (251, 191, 36, 255)
TRAY_RED = (255, 107, 107, 255)
TRAY_WHITE = (233, 240, 250, 255)
TRAY_DARK = (10, 14, 20, 255)


def _star_points(
    cx: float, cy: float, outer: float, inner: float, points: int = 5
) -> list[tuple[float, float]]:
    import math

    result: list[tuple[float, float]] = []
    for i in range(points * 2):
        radius = outer if i % 2 == 0 else inner
        angle = -math.pi / 2 + i * math.pi / points
        result.append((cx + radius * math.cos(angle), cy + radius * math.sin(angle)))
    return result


def _tray_base(color: tuple[int, int, int, int]) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    image = Image.new("RGBA", (TRAY_DRAW, TRAY_DRAW), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle(
        (6, 6, TRAY_DRAW - 6, TRAY_DRAW - 6),
        radius=26,
        fill=color,
    )
    return image, draw


def _render_appearance() -> Image.Image:
    image, draw = _tray_base(TRAY_VIOLET)
    draw.ellipse((32, 32, 96, 96), outline=TRAY_WHITE, width=8)
    draw.pieslice((36, 36, 92, 92), start=90, end=270, fill=TRAY_WHITE)
    return image


def _render_language() -> Image.Image:
    image, draw = _tray_base(TRAY_BLUE)
    draw.ellipse((30, 30, 98, 98), outline=TRAY_WHITE, width=7)
    draw.ellipse((54, 30, 74, 98), outline=TRAY_WHITE, width=5)
    draw.line((32, 64, 96, 64), fill=TRAY_WHITE, width=5)
    draw.arc((35, 36, 93, 92), start=200, end=340, fill=TRAY_WHITE, width=4)
    draw.arc((35, 36, 93, 92), start=20, end=160, fill=TRAY_WHITE, width=4)
    return image


def _render_version() -> Image.Image:
    image, draw = _tray_base(TRAY_GREEN)
    draw.ellipse((28, 28, 100, 100), outline=TRAY_WHITE, width=8)
    draw.ellipse((58, 42, 70, 54), fill=TRAY_WHITE)
    draw.rounded_rectangle((57, 62, 71, 90), radius=5, fill=TRAY_WHITE)
    return image


def _render_theme_system() -> Image.Image:
    image, draw = _tray_base(TRAY_CYAN)
    draw.ellipse((30, 30, 98, 98), outline=TRAY_WHITE, width=7)
    draw.pieslice((36, 36, 92, 92), start=270, end=90, fill=TRAY_WHITE)
    draw.ellipse((72, 40, 96, 64), fill=TRAY_CYAN)
    return image


def _render_theme_light() -> Image.Image:
    import math

    image, draw = _tray_base(TRAY_YELLOW)
    draw.ellipse((46, 46, 82, 82), fill=TRAY_WHITE)
    for i in range(8):
        angle = i * math.pi / 4
        x1 = 64 + 30 * math.cos(angle)
        y1 = 64 + 30 * math.sin(angle)
        x2 = 64 + 42 * math.cos(angle)
        y2 = 64 + 42 * math.sin(angle)
        draw.line((x1, y1, x2, y2), fill=TRAY_WHITE, width=8)
    return image


def _render_theme_dark() -> Image.Image:
    image, draw = _tray_base(TRAY_DARK)
    draw.ellipse((34, 32, 94, 92), fill=TRAY_WHITE)
    draw.ellipse((54, 22, 106, 74), fill=TRAY_DARK)
    draw.polygon(
        _star_points(88, 84, 9, 4),
        fill=TRAY_WHITE,
    )
    return image


def _render_lang_zh_hans() -> Image.Image:
    image, draw = _tray_base((222, 41, 16, 255))
    draw.polygon(_star_points(46, 44, 19, 8), fill=(255, 222, 0, 255))
    for cx, cy in ((76, 30), (84, 44), (80, 62), (68, 74)):
        draw.ellipse((cx - 4, cy - 4, cx + 4, cy + 4), fill=(255, 222, 0, 255))
    return image


def _render_lang_zh_hant() -> Image.Image:
    """香港区旗：红底 + 白色紫荆花（五瓣，瓣内有红星与红线）。"""
    import math

    image, draw = _tray_base((222, 41, 16, 255))
    cx, cy = TRAY_DRAW / 2, TRAY_DRAW / 2
    white = (255, 255, 255, 255)
    red = (222, 41, 16, 255)
    r0, r1 = 4.0, 38.0
    petal_width = 12.5
    twist = 0.42

    def petal_center_angle(i: int, u: float) -> float:
        # 屏幕坐标下 0 度朝右，-90 度朝上；顺时针扭转形成风车状。
        return math.radians(i * 72 - 90) + twist * u

    for i in range(5):
        left_side: list[tuple[float, float]] = []
        right_side: list[tuple[float, float]] = []
        steps = 20
        for step in range(steps + 1):
            u = step / steps
            radius = r0 + (r1 - r0) * u
            half_width = petal_width * (math.sin(math.pi * u) ** 0.7)
            dtheta = math.atan2(half_width, max(radius, 1.0))
            angle = petal_center_angle(i, u)
            left_side.append(
                (cx + radius * math.cos(angle - dtheta),
                 cy + radius * math.sin(angle - dtheta))
            )
            right_side.append(
                (cx + radius * math.cos(angle + dtheta),
                 cy + radius * math.sin(angle + dtheta))
            )
        draw.polygon(left_side + right_side[::-1], fill=white)

        # 花蕊红线：沿花瓣中线连接花心与红星。
        vein_points = []
        for step in range(9):
            u = 0.18 + (0.60 - 0.18) * step / 8
            radius = r0 + (r1 - r0) * u
            angle = petal_center_angle(i, u)
            vein_points.append(
                (cx + radius * math.cos(angle), cy + radius * math.sin(angle))
            )
        draw.line(vein_points, fill=red, width=3)

        # 花瓣内的红色五角星。
        u = 0.72
        radius = r0 + (r1 - r0) * u
        angle = petal_center_angle(i, u)
        star_cx = cx + radius * math.cos(angle)
        star_cy = cy + radius * math.sin(angle)
        draw.polygon(
            _star_points(star_cx, star_cy, 4.8, 2.0),
            fill=red,
        )

    # 补齐花心，使五瓣自然相接。
    draw.ellipse((cx - 6, cy - 6, cx + 6, cy + 6), fill=white)
    return image


def _render_lang_en() -> Image.Image:
    image, draw = _tray_base((1, 33, 105, 255))
    # 简化的米字旗：白斜线、红斜线、白十字、红十字。
    draw.line((8, 8, 120, 120), fill=(255, 255, 255, 255), width=18)
    draw.line((120, 8, 8, 120), fill=(255, 255, 255, 255), width=18)
    draw.line((8, 8, 120, 120), fill=(200, 16, 46, 255), width=8)
    draw.line((120, 8, 8, 120), fill=(200, 16, 46, 255), width=8)
    draw.rectangle((52, 6, 76, 122), fill=(255, 255, 255, 255))
    draw.rectangle((6, 52, 122, 76), fill=(255, 255, 255, 255))
    draw.rectangle((58, 6, 70, 122), fill=(200, 16, 46, 255))
    draw.rectangle((6, 58, 122, 70), fill=(200, 16, 46, 255))
    # 裁剪回圆角矩形形状。
    mask = Image.new("L", (TRAY_DRAW, TRAY_DRAW), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle((6, 6, TRAY_DRAW - 6, TRAY_DRAW - 6), radius=26, fill=255)
    image.putalpha(mask)
    return image


def _render_lang_ja() -> Image.Image:
    image, draw = _tray_base((255, 255, 255, 255))
    draw.rectangle((6, 18, TRAY_DRAW - 6, TRAY_DRAW - 18), fill=(255, 255, 255, 255))
    draw.ellipse((42, 42, 86, 86), fill=(188, 0, 45, 255))
    mask = Image.new("L", (TRAY_DRAW, TRAY_DRAW), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle((6, 6, TRAY_DRAW - 6, TRAY_DRAW - 6), radius=26, fill=255)
    image.putalpha(mask)
    return image


def _render_show_window() -> Image.Image:
    image, draw = _tray_base(TRAY_BLUE)
    draw.rounded_rectangle((26, 30, 102, 100), radius=9, outline=TRAY_WHITE, width=7)
    draw.line((32, 51, 96, 51), fill=TRAY_WHITE, width=6)
    draw.ellipse((37, 37, 44, 44), fill=TRAY_WHITE)
    draw.ellipse((51, 37, 58, 44), fill=TRAY_WHITE)
    # 窗口内向上箭头，表示唤出并前置窗体。
    draw.rounded_rectangle((59, 62, 69, 86), radius=5, fill=TRAY_WHITE)
    draw.polygon(
        ((64, 56), (48, 72), (80, 72)),
        fill=TRAY_WHITE,
    )
    return image


def _render_quit() -> Image.Image:
    image, draw = _tray_base((239, 68, 68, 255))
    # 电源符号：上方开口的圆环加竖线。
    draw.arc((28, 34, 100, 106), start=-60, end=240, fill=TRAY_WHITE, width=10)
    draw.rounded_rectangle((58, 24, 70, 68), radius=6, fill=TRAY_WHITE)
    return image


def _render_lang_es() -> Image.Image:
    image, draw = _tray_base((170, 21, 27, 255))
    draw.rectangle((6, 42, TRAY_DRAW - 6, 86), fill=(241, 191, 0, 255))
    draw.ellipse((38, 54, 56, 72), fill=(170, 21, 27, 255))
    mask = Image.new("L", (TRAY_DRAW, TRAY_DRAW), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle((6, 6, TRAY_DRAW - 6, TRAY_DRAW - 6), radius=26, fill=255)
    image.putalpha(mask)
    return image


TRAY_RENDERERS = {
    "appearance.png": _render_appearance,
    "language.png": _render_language,
    "version.png": _render_version,
    "theme_system.png": _render_theme_system,
    "theme_light.png": _render_theme_light,
    "theme_dark.png": _render_theme_dark,
    "lang_zh_hans.png": _render_lang_zh_hans,
    "lang_zh_hant.png": _render_lang_zh_hant,
    "lang_en.png": _render_lang_en,
    "lang_ja.png": _render_lang_ja,
    "lang_es.png": _render_lang_es,
    "show_window.png": _render_show_window,
    "quit.png": _render_quit,
}


def tray_icon_dir() -> Path:
    return ROOT / "assets/icon/tray"


def render_tray_icons() -> list[Path]:
    written: list[Path] = []
    target = tray_icon_dir()
    target.mkdir(parents=True, exist_ok=True)
    for name in sorted(TRAY_ICON_FILES):
        image = TRAY_RENDERERS[name]().resize((TRAY_SIZE, TRAY_SIZE), Image.LANCZOS)
        path = target / name
        image.save(path, format="PNG", optimize=True)
        written.append(path)
    return written


def expected_files() -> list[Path]:
    files: list[Path] = []
    files.append(ROOT / "windows/runner/resources/app_icon.ico")
    files.append(ROOT / "linux/runner/resources/app_icon.png")
    files.append(ROOT / "assets/icon/app_icon.png")
    for name in sorted(TRAY_ICON_FILES):
        files.append(tray_icon_dir() / name)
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
    written.extend(render_tray_icons())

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
