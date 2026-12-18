#!/usr/bin/env python3
"""Сборка набора иконок приложения Rise из Design/app-icon-1024.png.

Запуск:
    source /home/sandbox/venv/bin/activate
    python Tools/make_icons.py

Результат: LifeResetRU/Assets.xcassets/AppIcon.appiconset (RGB, без альфа-канала)
и Contents.json со всеми iPhone-размерами.
"""
import json
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "Design", "app-icon-1024.png")
TARGET = os.path.join(ROOT, "LifeResetRU", "Assets.xcassets", "AppIcon.appiconset")

# Точки и масштабы: полный набор iPhone.
SIZES = [
    (20, 1), (20, 2), (20, 3),
    (29, 1), (29, 2), (29, 3),
    (40, 1), (40, 2), (40, 3),
    (58, 1), (58, 2), (58, 3),
    (60, 1), (60, 2), (60, 3),
    (76, 1), (76, 2), (76, 3),
    (80, 1), (80, 2), (80, 3),
    (87, 1), (87, 2), (87, 3),
]


def main() -> None:
    source = Image.open(SOURCE).convert("RGB")
    width, height = source.size
    if width != height:
        side = min(width, height)
        left = (width - side) // 2
        top = (height - side) // 2
        source = source.crop((left, top, left + side, top + side))

    os.makedirs(TARGET, exist_ok=True)
    for name in os.listdir(TARGET):
        if name.endswith(".png"):
            os.remove(os.path.join(TARGET, name))

    images = []
    for points, scale in SIZES:
        pixels = points * scale
        filename = f"icon-{points}@{scale}x.png"
        source.resize((pixels, pixels), Image.LANCZOS).save(
            os.path.join(TARGET, filename), optimize=True
        )
        images.append({
            "filename": filename,
            "idiom": "iphone",
            "scale": f"{scale}x",
            "size": f"{points}x{points}",
        })

    source.resize((1024, 1024), Image.LANCZOS).save(
        os.path.join(TARGET, "icon-1024.png"), optimize=True
    )
    images.append({
        "filename": "icon-1024.png",
        "idiom": "ios-marketing",
        "scale": "1x",
        "size": "1024x1024",
    })

    with open(os.path.join(TARGET, "Contents.json"), "w", encoding="utf-8") as handle:
        json.dump(
            {"images": images, "info": {"author": "xcode", "version": 1}},
            handle,
            ensure_ascii=False,
            indent=2,
        )
    print(f"Готово: {len(images)} файлов в {TARGET}")


if __name__ == "__main__":
    main()
