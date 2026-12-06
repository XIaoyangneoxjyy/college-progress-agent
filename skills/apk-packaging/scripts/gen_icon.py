#!/usr/bin/env python3
"""Generate launcher icons (legacy PNG + adaptive icon) for the apk-packaging skill.

Usage:
  python gen_icon.py --out <res-dir> --text <char> [--bg #RRGGBB] [--fg #RRGGBB]
  python gen_icon.py --out <res-dir> --custom <png-path> [--bg #RRGGBB]

Writes:
  mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png          (legacy full-bleed)
  mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher_foreground.png (adaptive fg, 66% safe)
  mipmap-{...}/ic_launcher_background.png                            (adaptive bg, solid)
  mipmap-anydpi-v26/ic_launcher.xml                                  (adaptive-icon def)
"""
import argparse
import os

from PIL import Image, ImageDraw, ImageFont

DENSITIES = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}


def load_font(size):
    candidates = [
        r"C:\Windows\Fonts\msyh.ttc",
        r"C:\Windows\Fonts\msyhbd.ttc",
        r"C:\Windows\Fonts\arial.ttf",
        r"C:\Windows\Fonts\segoeui.ttf",
    ]
    for path in candidates:
        try:
            return ImageFont.truetype(path, size)
        except Exception:
            continue
    return ImageFont.load_default()


def save_png(img, out_root, density, name):
    outdir = os.path.join(out_root, "mipmap-" + density)
    os.makedirs(outdir, exist_ok=True)
    img.save(os.path.join(outdir, name))
    print("wrote mipmap-%s/%s (%dpx)" % (density, name, img.width))


def write_adaptive_xml(out_root, bg_color):
    outdir = os.path.join(out_root, "mipmap-anydpi-v26")
    os.makedirs(outdir, exist_ok=True)
    xml = ('<?xml version="1.0" encoding="utf-8"?>\n'
           '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
           '    <background android:drawable="@mipmap/ic_launcher_background"/>\n'
           '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
           '</adaptive-icon>\n')
    with open(os.path.join(outdir, "ic_launcher.xml"), "w", encoding="utf-8") as f:
        f.write(xml)
    print("wrote mipmap-anydpi-v26/ic_launcher.xml (adaptive icon, bg=%s)" % bg_color)


def make_adaptive_set(base_img, out_root, bg_hex="FFFFFF"):
    """base_img: RGBA source; produce legacy + foreground (scaled 60%) + background."""
    bg = tuple(int(bg_hex[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
    for density, px in DENSITIES.items():
        legacy = base_img.resize((px, px), Image.LANCZOS)
        save_png(legacy, out_root, density, "ic_launcher.png")
        # 自适应图标前景：内容缩小到画布的 60%（安全区 66%），四周留白避免被圆形/圆角裁掉
        inner = max(1, int(px * 0.60))
        fg = Image.new("RGBA", (px, px), (0, 0, 0, 0))
        small = base_img.resize((inner, inner), Image.LANCZOS)
        fg.paste(small, ((px - inner) // 2, (px - inner) // 2), small)
        save_png(fg, out_root, density, "ic_launcher_foreground.png")
        bkg = Image.new("RGBA", (px, px), bg)
        save_png(bkg, out_root, density, "ic_launcher_background.png")
    write_adaptive_xml(out_root, bg_hex)


def make_text_icon(text, bg_hex, fg_hex, out_root):
    bg = tuple(int(bg_hex[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
    fg = tuple(int(fg_hex[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
    ch = text[0] if text else "A"
    for density, px in DENSITIES.items():
        img = Image.new("RGBA", (px, px), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        d.rounded_rectangle([0, 0, px - 1, px - 1], radius=px * 0.22, fill=bg)
        font = load_font(int(px * 0.55))
        bbox = d.textbbox((0, 0), ch, font=font)
        w = bbox[2] - bbox[0]
        h = bbox[3] - bbox[1]
        x = (px - w) / 2 - bbox[0]
        y = (px - h) / 2 - bbox[1] - px * 0.02
        d.text((x, y), ch, font=font, fill=fg)
        save_png(img, out_root, density, "ic_launcher.png")
    make_adaptive_set(img, out_root, bg_hex)


def make_custom_icon(path, out_root, bg_hex="FFFFFF"):
    src = Image.open(path).convert("RGBA")
    # 若原图是圆形校徽类，按方形处理；白底背景保证圆角裁剪干净
    make_adaptive_set(src, out_root, bg_hex)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True, help="app/src/main/res 目录")
    ap.add_argument("--text", default="")
    ap.add_argument("--custom", default="")
    ap.add_argument("--bg", default="")
    ap.add_argument("--fg", default="#FFFFFF")
    args = ap.parse_args()

    if not os.path.isdir(args.out):
        os.makedirs(args.out, exist_ok=True)

    # 自定义图标默认白底（校徽类圆标在白色自适应背景上最干净）；文字图标默认品牌蓝
    bg_hex = (args.bg or "FFFFFF") if args.custom else (args.bg or "3B82F6")

    if args.custom:
        if not os.path.isfile(args.custom):
            raise SystemExit("custom icon not found: " + args.custom)
        make_custom_icon(args.custom, args.out, bg_hex)
    else:
        make_text_icon(args.text, bg_hex, args.fg.lstrip("#"), args.out)


if __name__ == "__main__":
    main()
