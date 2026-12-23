"""Generate the two phone control sheets using the project's PT Sans."""
import argparse
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--check", action="store_true")
check = parser.parse_args().check
media = Path(__file__).resolve().parents[1] / "scripts/media/yandaxi"
for language, title, labels, hints, values in [
    ("ru", "Разработчик",
     ["Эксперименты", "Срочный", "Спрос"],
     ["Срочность включает эксперименты.", "Настройки действуют до сброса.", "Q / E · < / >     Enter / A    Изменить",
      "Del / X   Сброс    Backspace / B   Назад"], ["Авто", "Да", "Нет", "×1", "×1,5", "×2", "×3"]),
    ("en", "Developer",
     ["Experiments", "Urgent", "Demand"],
     ["Urgency enables experiments.", "Settings stay active until reset.", "Q / E · < / >     Enter / A    Change",
      "Del / X   Reset    Backspace / B   Back"], ["Auto", "Yes", "No", "×1", "×1.5", "×2", "×3"]),
]:
    image = Image.new("RGBA", (772, 1606), "#f4f4f6")
    draw = ImageDraw.Draw(image)

    def label(x, y, text, size, width, anchor="lm"):
        font = ImageFont.truetype(str(media / "PTSans-Bold.ttf"), size*2)
        assert draw.textlength(text, font=font) < width*2, text
        draw.text((2*x, 2*y), text, font=font, anchor=anchor, fill="#21212a")

    draw.rounded_rectangle((40, 100, 242, 151), radius=20, fill="#ffca05")
    label(70, 62, "YANDAXI", 17, 100, "mm")
    label(20, 107, title, 32, 340)
    for i, text in enumerate(labels):
        y = 170+i*68
        draw.rounded_rectangle((28, 2*y-58, 744, 2*y+58), radius=28, fill="white")
        label(34, y, text, 22, 210)
    for i, text in enumerate(hints):
        label(20, 420+i*32+(48 if i>=2 else 0), text, 18, 346)
    draw.rectangle((0, 1478, 771, 1605), fill="white")
    for i, text in enumerate(values):
        label(i%4*96+48, 755+i//4*32, text, 21, 94, "mm")
    target = media / f"dev_{language}.png"
    if check:
        with Image.open(target) as saved:
            assert saved.size == image.size and saved.tobytes() == image.tobytes(), target
    else:
        image.save(target)
