"""Build the two UX-01 sprite sheets with the bundled font. Run with --check for QA."""
import argparse
from career_ui import screens
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SCRIPTS = Path(__file__).resolve().parents[1] / "scripts"
MEDIA = SCRIPTS / "media/yandaxi"
SIZE = 1024  # Logical pixels at 2x, same texture size as the VISE atlases.
INK, MUTED, GRAY = "#1c1c1e", "#55555d", "#f3f3f5"
BLUE, GREEN, VIOLET, RUST = "#175d9f", "#006544", "#702598", "#a53715"


def build(ru):
    sheet = Image.new("RGBA", (SIZE*2, SIZE*6))
    cells = {}
    x = y = 2
    next_y = 2

    def tile(name, w, h):
        nonlocal x, y, next_y, draw, width, height
        if x+w+2 > SIZE:
            x, y = 2, next_y
        assert y+h+2 <= SIZE*3 and name not in cells, name
        width, height = w, h
        cells[name] = (x, y, w, h)
        next_y = max(next_y, y+h+4)
        x += w+4
        draw = ImageDraw.Draw(sheet)

    def box(l, t, w, h, color, radius=0):
        assert 0 <= l < l+w <= width and 0 <= t < t+h <= height
        ox, oy, _, _ = cells[next(reversed(cells))]
        draw.rounded_rectangle(((ox+l)*2, (oy+t)*2, (ox+l+w)*2-1, (oy+t+h)*2-1),
                               radius*2, fill=color)

    def text(pair, cx, cy, size, limit, color=INK):
        value = pair[0 if ru else 1]
        font = ImageFont.truetype(str(MEDIA/"PTSans-Bold.ttf"), size*2)
        name = next(reversed(cells))
        ox, oy, _, _ = cells[name]
        pos = (cx*2, cy*2)
        left, top, right, bottom = draw.textbbox(pos, value, font=font, anchor="mm")
        assert right-left <= 2*limit and 0 < left < right < width*2 and 0 < top < bottom < height*2, (name, value, right-left)
        draw.text(((ox+cx)*2, (oy+cy)*2), value, font=font, fill=color, anchor="mm")

    draw = width = height = None
    tile("summary", 392, 212)
    box(0, 0, 392, 212, "white", 25)
    box(0, 45, 392, 167, "white")
    for i, (title, color, bg) in enumerate([
            (("До подачи", "Pickup"), BLUE, "#eaf4ff"),
            (("Поездка", "Trip"), GREEN, "#e4f6ed")]):
        box(18+182*i, 62, 174, 85, bg, 16)
        text(title, 105+182*i, 82, 21, 166, color)
    box(18, 210, 356, 1, "#e8e8ea")

    for key, title, tint in [("timer", ("Срочная поездка", "Rush trip"), "#fff4cf"),
                             ("timeout", ("Время вышло", "Time is up"), "#ffe4de")]:
        tile(key, 300, 58)
        box(0, 0, 300, 58, tint, 18)
        text(title, 100, 28, 22, 176, RUST)
        for top in (21, 33):
            box(239, top, 4, 4, INK, 2)

    tile("factors", 350, 44)
    box(0, 0, 350, 44, "#f2e5ff", 14)
    text(("Спрос ×", "Demand ×"), 60, 21, 20, 104, VIOLET)
    box(174, 9, 1, 26, "#d5b9ef")
    text(("Рейтинг ×", "Rating ×"), 231, 21, 20, 101, VIOLET)
    tile("demand", 350, 44)
    box(0, 0, 350, 44, "#f2e5ff", 14)
    text(("Спрос", "Demand"), 58, 21, 21, 102, VIOLET)
    text(("×", "×"), 277, 21, 21, 20, VIOLET)
    tile("rush", 154, 38)
    box(0, 0, 154, 38, "#ffebdc", 14)
    text(("Срочно", "Rush"), 43, 18, 20, 75, RUST)
    for top in (13, 21):
        box(114, top, 3, 3, INK, 1)

    for key, title in [("economy", ("Эконом", "Economy")), ("comfort", ("Комфорт", "Comfort")),
                       ("comfort_plus", ("Комфорт+", "Comfort+")), ("business", ("Бизнес", "Business")),
                       ("closed", ("Нет заказов", "Unavailable"))]:
        tile(key, 128, 36)
        box(0, 0, 128, 36, GRAY, 15)
        text(title, 64, 17, 20, 122)
    tile("missing", 42, 36)
    text(("—", "—"), 21, 17, 24, 40, MUTED)
    for key, title, color in [
            ("onTime", ("Срочный заказ · успели", "Rush trip · on time"), GREEN),
            ("late", ("Срочный заказ · опоздали", "Rush trip · late"), RUST)]:
        tile(key, 304, 36)
        text(title, 152, 17, 21, 300, color)
    for i, name in enumerate("Alex Sam Mia Leo Eva Tom Ben Zoe Max Anna Nick Kate".split(), 1):
        tile(f"name{i}", 84, 36)
        text((name, name), 42, 17, 25, 82)

    for key, line in {
        "great": ("Отличная поездка, спасибо!", "Great ride, thank you!"),
        "damage": ("Удар меня напугал.", "That crash scared me."),
        "speed": ("Для меня слишком быстро.", "Too fast for me."),
        "turn": ("На поворотах укачало.", "Those turns made me dizzy."),
        "damage_speed": ("Гнали и ещё врезались!", "Speeding and a crash!"),
        "damage_turn": ("Резкие повороты и удар!", "Sharp turns and a crash!"),
    }.items():
        tile("review_"+key, 350, 44)
        box(0, 0, 350, 44, GRAY, 14)
        text(line, 175, 21, 21, 336)
    tile("history", 352, 96)
    box(0, 0, 352, 96, GRAY, 20)
    tile("rushOnly", 154, 38)
    box(0, 0, 154, 38, "#ffebdc", 14)
    text(("Срочно", "Rush"), 77, 18, 20, 140, RUST)
    tile("won", 154, 38)
    box(0, 0, 154, 38, "#e4f6ed", 14)
    text(("Успели", "On time"), 77, 18, 20, 140, GREEN)
    tile("review_rush", 350, 44)
    box(0, 0, 350, 44, GRAY, 14)
    text(("Успели вовремя, спасибо!", "Right on time, thank you!"), 175, 21, 21, 336)
    for key, ru_text, en_text in [
        ("unknown", "Модель не определена · Эконом", "Unknown model · Economy"),
        ("model", "Эта модель доступна в Экономе", "Economy vehicle model"),
        ("class", "Класс машины · Эконом", "Economy vehicle class"),
        ("bike", "Мотоцикл · только Эконом", "Motorcycle · Economy only"),
        ("no_rear", "Нужен доступный задний ряд", "An accessible rear row is required"),
        ("repair", "Машина не на ходу", "Vehicle disabled"),
        ("level", "Повысьте стаж и рейтинг", "Build experience and rating"),
        ("vehicle", "Сядьте за руль подходящей машины", "Drive an eligible vehicle"),
        ("unavailable", "Проверка машины недоступна", "Vehicle check unavailable"),
        ("curve", "Путь пассажира", "Passenger route"),
        ("fixed", "Фиксированная ставка", "Fixed rate"),
        ("fallback", "Нет длины · фиксированная ставка", "No distance · fixed rate"),
        ("before", "Рейтинг до поездки", "Previous rating"),
        ("bank", "На карту BuckMe", "To BuckMe"), ("wallet", "Наличными", "Cash"),
        ("unknownPay", "Выплата не подтверждена", "Payment unconfirmed"),
        ("resetText", "Удерживайте 3 секунды", "Hold for 3 seconds"),
        ("backText", "Назад", "Back"),
        ("tariffText", "Ваш тариф", "Your tier"),
        ("again", "К следующему заказу", "Next order"),
    ]:
        width = 336 if max(len(ru_text), len(en_text))>21 else 228
        tile(key, width, 26)
        tone = GREEN if key in ("bank", "wallet") else INK
        if key in ("unknownPay", "resetText"):
            tone = RUST
        text((ru_text, en_text), width//2, 12, 17, width-4, tone)

    for key, ru_text, en_text in [
        ("walk", "Пассажир идёт", "Walking to you"),
        ("enter", "Пассажир садится", "Getting in"),
        ("stop", "Остановитесь", "Stop the car"),
        ("checking", "Проверяем путь", "Checking path"),
        ("full", "Освободите место", "Free a seat"),
        ("blocked", "Смените место", "Move closer"),
        ("pickup", "Ближе к клиенту", "Move closer"),
        ("wait", "Ждёт вас", "Waiting for you"),
        ("search", "Ищем пассажира", "Finding rider"),
    ]:
        tile("stage_"+key, 334, 60)
        box(0, 0, 334, 60, "#fff4cf", 17)
        text((ru_text, en_text), 94, 29, 20, 182)
        box(264, 13, 1, 34, "#e5d6a5")
    tile("acceptText", 108, 40)
    text(("Принять", "Accept"), 54, 19, 23, 105)

    # Pack by height, allowing shorter cells in spare row ends.
    result = Image.new("RGBA", (SIZE*2, SIZE*2))
    rows, layout = [], {}
    for key, (x, y, w, h) in sorted(cells.items(), key=lambda entry: entry[1][3:1:-1], reverse=True):
        row = next((r for r in rows if r[0]+w+2 <= SIZE and r[2] >= h), None)
        if not row:
            row = [2, rows[-1][1]+rows[-1][2]+4 if rows else 2, h]
            rows.append(row)
        left, top = row[:2]
        row[0] += w+4
        layout[key] = (left, top, w, h)
        result.paste(sheet.crop((2*x, 2*y, 2*(x+w), 2*(y+h))), (2*left, 2*top))
    assert rows[-1][1]+rows[-1][2]+2 <= SIZE, rows
    return result, layout


def main(check):
    layout = None
    for lang in ("ru", "en"):
        screens(MEDIA, lang == "ru", check)
        sheet, cells = build(lang == "ru")
        assert layout is None or layout == cells
        layout = cells
        path = MEDIA/f"atlas_city_{lang}.png"
        if check:
            with Image.open(path) as image:
                assert image.size == sheet.size and image.tobytes() == sheet.tobytes(), path
        else:
            sheet.save(path)
        print(lang, len(cells), "city sprites")
    ui = SCRIPTS/"lib/yandaxi_ui.luau"
    source = ui.read_text("utf-8")
    start = source.index("local cityCells:")
    end = source.index("\n}", start)
    rows = "".join(f"\n    {key}={{{x},{y},{w},{h}}}," for key, (x, y, w, h) in layout.items())
    updated = source[:source.index("\n", start)] + rows + source[end:]
    if check:
        assert source == updated, "stale city coordinates"
    else:
        ui.write_text(updated, "utf-8", newline="\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    main(parser.parse_args().check)
