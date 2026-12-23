"""Build or verify the bilingual HUD sheet used by yandaxi_ui.luau."""
import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

MEDIA = Path(__file__).resolve().parents[1] / "scripts/media/yandaxi"
INK = "#1c1c1e"


def build():
    sheet = Image.new("RGBA", (768, 1024))
    draw = ImageDraw.Draw(sheet)

    for lang, offset in enumerate((0, 256)):
        def box(x, y, width, height, radius, color):
            draw.rounded_rectangle((2*x, 2*(y+offset), 2*(x+width)-1, 2*(y+offset+height)-1),
                                   radius*2, fill=color)

        def label(ru, en, x, y, size, width, color=INK):
            value = (ru, en)[lang]
            font = ImageFont.truetype(str(MEDIA / "PTSans-Bold.ttf"), 2*size)
            center = (2*x, 2*(y+offset))
            left, _, right, _ = draw.textbbox(center, value, font=font, anchor="mm")
            assert right-left <= 2*width, value
            draw.text(center, value, fill=color, font=font, anchor="mm")

        box(2, 2, 354, 60, 18, "#fff3c9")
        label("До отмены поездки", "Trip cancels in", 132, 31, 24, 232)
        box(260, 11, 84, 42, 12, "#90340d")
        for y in (24, 36):
            box(292, y, 4, 4, 2, "white")

        box(2, 66, 354, 60, 18, "#fff3c9")
        label("Остановитесь в безопасном месте", "Pull over somewhere safe", 179, 95, 21, 332)

        box(2, 130, 350, 36, 12, "#ffebdc")
        label("Досрочная высадка · Частичная оплата", "Early drop-off · Partial fare",
              177, 147, 18, 334, "#943113")

        box(2, 170, 176, 44, 16, "white")
        label("Ищем заказ", "Finding a trip", 71, 191, 19, 118, INK)
        box(194, 170, 6, 6, 3, "#e39c00")
        box(2, 218, 216, 30, 10, "#ffebdc")
        label("Досрочная высадка", "Early drop-off", 110, 233, 18, 211, "#943113")
    return sheet


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    path = MEDIA / "atlas_trip.png"
    expected = build()
    if parser.parse_args().check:
        with Image.open(path) as image:
            assert image.size == expected.size and image.tobytes() == expected.tobytes(), path
    else:
        expected.save(path)
    print("RU/EN trip HUD sprites", path.name)
