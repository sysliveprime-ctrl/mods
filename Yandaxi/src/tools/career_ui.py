"""Generate the static career screens. Logical space includes the compact bezel."""
from PIL import Image, ImageDraw, ImageFont

INK, MUTED, GRAY = "#171921", "#58647a", "#f1f3f5"
YELLOW, GREEN, BLUE = "#ffda26", "#007854", "#1067ae"


def sedan(draw, x, y, width, paint):
    """Side view shared by the vehicle card and the driver tier illustration."""
    scale = width * 2 / 310

    def point(a, b):
        return (round(2*x+a*scale), round(2*y+b*scale))

    def shape(color, *pts):
        draw.polygon([point(*p) for p in pts], color)

    def oval(cx, cy, rx, ry, color):
        draw.ellipse([point(cx-rx,cy-ry),point(cx+rx,cy+ry)], color)

    oval(153,99,146,7,"#151925")
    shape(paint,(7,81),(12,56),(58,47),(107,17),(125,13),(181,13),(195,16),
          (243,48),(288,57),(301,67),(306,88),(250,92),(26,92),(6,87))
    shape("#202738",(66,49),(112,20),(125,18),(181,18),(198,24),(234,49))
    shape("#819abb",(79,45),(117,22),(139,22),(134,45))
    shape("#819abb",(145,22),(181,22),(195,28),(221,45),(147,45))
    for a in (101,152):
        shape("#cfe6fc",(a,45),(a+23,22),(a+32,22),(a+9,45))
    draw.line([point(16,59),point(294,59)],"#fff5ce",2)
    draw.line([point(86,82),point(221,82)],"#596678",2)
    for a in (94,148):
        draw.line([point(a,55),point(a+11,55)],INK,3)
    shape("#fe684a",(7,63),(32,63),(28,71),(8,71))
    shape("#fff9cd",(268,62),(294,62),(301,70),(276,70))
    draw.rectangle([point(6,85),point(305,91)],"#0d131e")
    for a in (57,249):
        for r, color in ((23,"#0e121c"),(14,"#a2aec4"),(10,"#424f63"),(4,"#dbe1ec")):
            oval(a,83,r,r,color)


def screens(media, ru, check):
    target = media if ru else media / "en"

    def box(x, y, w, h, color, radius=0):
        draw.rounded_rectangle((x*2, y*2, (x+w)*2-1, (y+h)*2-1), radius*2, color)

    def label(pair, x, y, size=21, color=INK, align="m", limit=350):
        value = pair[0 if ru else 1]
        font = ImageFont.truetype(str(media / "PTSans-Bold.ttf"), size*2)
        assert draw.textlength(value, font) <= limit*2, value
        draw.text((2*x, 2*y), value, color, font, align+"m")

    def poly(points, color):
        draw.polygon([(2*x, 2*y) for x, y in points], color)

    def save(name):
        path = target / (name+".png")
        if check:
            with Image.open(path) as old:
                assert old.size == canvas.size and old.tobytes() == canvas.tobytes(), path
        else:
            canvas.save(path)

    def start(title):
        nonlocal canvas, draw
        canvas = Image.new("RGBA", (820, 1676))
        draw = ImageDraw.Draw(canvas)
        box(0, 0, 410, 838, "#1c2028", 58)
        box(10, 10, 390, 818, "white", 49)
        box(149, 23, 112, 30, INK, 16)
        box(151, 812, 108, 6, INK, 3)
        label(("Yandaxi", "Yandaxi"), 43, 39, 15, INK, "l")
        for i in range(4):
            box(314+i*7, 42-3*i, 4, 5+3*i, INK)
        box(347, 34, 20, 12, INK, 3)
        label(title, 205, 103, 26)
        draw.line([(98, 188), (80, 206), (98, 224)], fill=INK, width=5, joint="curve")
        box(41, 102, 24, 3, INK)
        box(339, 86, 34, 34, YELLOW, 10)
        label(("Y", "Y"), 356, 102, 25)

    def route(top):
        for i, key in enumerate(("A", "Б" if ru else "B")):
            y = top + i*54
            box(30, y, 30, 30, INK if i else YELLOW, 15)
            label((key, key), 45, y+14, 19, "white" if i else INK)

    def landscape():
        # Side view against an evening skyline. No fictional route or GPS data.
        box(30, 139, 350, 128, "#ffe57b", 20)
        box(241, 150, 88, 88, "#fff9db", 44)
        for i, h in enumerate((35, 57, 48, 65, 26, 34, 48, 62, 33, 54, 38, 63, 76, 44, 58)):
            box(34+23*i, 236-h, 19, h, "#f5c75e")
        box(30, 231, 350, 36, "#eab044", 18)
        box(30, 230, 350, 18, "#eab044")
        for x, d in ((55, 1), (349, -1)):
            poly([(x-2, 235), (x+4, 235), (x+d*5, 178)], "#bb7824")
            for side in (-1, 1):
                for i in (0, 1):
                    poly([(x+d*5, 182), (x+side*12, 164+19*i), (x+side*24, 169+18*i),
                          (x+side*29, 180+18*i), (x+side*16, 174+16*i)], "#d9932f")
        box(61, 242, 288, 7, "#b48532", 4)
        poly([(69, 229), (74, 207), (119, 201), (158, 177), (226, 177), (271, 201),
              (322, 207), (341, 219), (344, 237), (71, 237)], "#202938")
        poly([(134, 200), (161, 181), (191, 181), (191, 200)], "#89aaca")
        poly([(198, 200), (198, 181), (225, 181), (259, 200)], "#99bad6")
        poly([(155, 200), (174, 181), (187, 181), (168, 200)], "#bed9ee")
        box(80, 208, 235, 2, "#667587")
        box(73, 211, 16, 6, "#e85e4a", 3)
        box(313, 213, 17, 5, "#fff9db", 2)
        box(136, 231, 132, 2, "#596678")
        for x in (111, 296):
            for r, color in ((20, "#121721"), (12, "#abb8c6"), (8, "#414855")):
                box(x-r, 230-r, r*2, r*2, color, r)

    canvas = draw = None
    start(("Профиль", "Profile"))
    box(30,132,350,135,YELLOW,22)
    box(263,194,71,71,"#fff9db",36)
    for i, h in enumerate((16,38,27,42,18,26,38,51,32,28,21)):
        box(115+21*i,258-h,20,h,"#edaa35")
    box(115,258,245,9,"#ce802a")
    poly([(354,248),(360,248),(356,214)],"#ce802a")
    for side in (-1,1):
        for i in (0,1):
            poly([(356,216),(356+side*9,201+14*i),(356+side*17,205+14*i),
                  (356+side*22,213+14*i),(356+side*12,209+14*i)],"#ce802a")
    sedan(draw,197,201,174,"#29354c")
    label(("ВАШ ДОПУСК","YOUR DRIVER TIER"),48,158,15,"#604c03","l")
    label(("Всего поездок","Total trips"),43,336,17,MUTED,"l")
    label(("Рейтинг","Rating"),368,336,17,MUTED,"r")
    box(30,370,350,207,GRAY,22)
    # Status text varies with the tier, including the first trip and highest tier.
    box(36,600,48,48,GRAY,15)
    for pts in [[(60,612),(70,616),(69,627),(65,632),(60,635),(55,632),
                 (51,627),(50,616),(60,612)],[(55,623),(59,627),(65,620)]]:
        draw.line([(a*2,b*2) for a,b in pts],fill=MUTED,width=4,joint="curve")
    for y in (676,732):
        box(30,y,350,1,"#e1e4ea")
    label(("Звук нового заказа","New order sound"),36,704,21,INK,"l")
    label(("Начать карьеру заново","Restart career"),205,760,20,"#b34841")
    profile = canvas

    start(("Профиль", "Profile"))
    box(173, 141, 64, 64, "#ffe4de", 32)
    label(("!", "!"), 205, 170, 45, "#b72719")
    label(("Начать карьеру заново?", "Restart career?"), 205, 240, 29)
    label(("Для всех персонажей", "For all characters"), 205, 277, 20, MUTED)
    box(30, 307, 350, 218, GRAY, 20)
    for i, pair in enumerate([("Что сбросится", "What will be cleared"), ("Рейтинг", "Rating"),
                              ("Стаж", "Full trips"), ("Допуск", "Driver tier"),
                              ("История и статистика смены", "History and shift totals")]):
        label(pair, 49, 337+40*i, 23 if not i else 20, INK, "l")
    label(("Деньги и настройки сохранятся.", "Money and settings stay intact."), 205, 555, 20)
    label(("Отпустите кнопку для отмены.", "Release to cancel."), 205, 586, 19, MUTED)
    label(("Q / E   ·   D-pad   ·   Выбор", "Q / E   ·   D-pad   ·   Select"), 205, 618, 18, MUTED)
    reset = canvas
    canvas = Image.new("RGBA", (1640, 1676))
    canvas.paste(profile, (0, 0))
    canvas.paste(reset, (820, 0))
    save("e04_profile")

    for searching in (False, True):
        start(("Город", "City"))
        landscape()
        label(("Ищем заказ", "Finding a trip") if searching else ("Вне линии", "Offline"), 205, 303, 28)
        box(30, 336, 350, 1, "#dce1e6")
        label(("За смену", "Shift earnings"), 34, 367, 20, MUTED, "l")
        label(("Ваш тариф", "Your tier"), 34, 415, 20, MUTED, "l")
        box(30, 451, 350, 1, "#dce1e6")
        if not searching:
            box(30, 721, 350, 56, GRAY, 19)
            for x, pair in [(90, ("Доход", "Earnings")), (205, ("Город", "City")), (320, ("Профиль", "Profile"))]:
                if x == 205:
                    box(x-51, 726, 102, 46, YELLOW, 15)
                label(pair, x, 748, 21)
        save("v2_search" if searching else "v2_home")
    start(("Доход", "Earnings"))
    box(30, 145, 350, 156, "#fff4cf", 22)
    label(("За смену", "Shift earnings"), 50, 173, 21, MUTED, "l")
    label(("Оплачено поездок", "Paid trips"), 50, 269, 20, MUTED, "l")
    label(("История", "Trip history"), 33, 339, 26, INK, "l")
    save("v2_income")

    start(("Новый заказ", "New order"))
    route(391)
    box(30, 523, 350, 1, "#dce1e6")
    label(("Маршрут откроется в GPS", "GPS starts after acceptance"), 205, 663, 19, MUTED)
    box(24, 722, 144, 70, GRAY, 18)
    label(("Пропустить", "Skip"), 96, 756, 21)
    save("r_offer")
    for mode, title in (("pickup", ("На подаче", "Pickup")), ("board", ("Посадка", "Boarding")),
                        ("drive", ("В пути", "On trip"))):
        start(title)
        route(486)
        for i, (text, color, bg) in enumerate([(("До подачи" if mode!="drive" else "В пути",
                                                 "Pickup" if mode!="drive" else "Elapsed"), BLUE, "#e6f2ff"),
                                                (("Поездка", "Trip"), GREEN, "#dcf6ec")]):
            box(29+i*180, 214, 172, 92, bg, 18)
            label(text, 115+i*180, 236, 20, color)
        box(31, 455, 348, 1, "#dce1e6")
        box(31, 601, 348, 1, "#dce1e6")
        label(("Маршрут на мини-карте", "Follow the minimap"), 205, 633, 19, MUTED)
        save("r_"+mode)
    start(("Чек поездки", "Trip receipt"))
    box(30, 241, 350, 124, GRAY, 18)
    label(("Чаевые", "Tip"), 46, 303, 20, INK, "l")
    label(("За смену", "Shift earnings"), 46, 342, 20, INK, "l")
    box(46, 322, 318, 1, "#dce1e6")
    label(("Рейтинг после поездки", "New driver rating"), 33, 702, 20, MUTED, "l")
    save("r_bill")

    for device, keys in (("kb", ("Down", "Enter", "Backspace")),
                         ("xbox", ("D-pad", "A", "B")), ("ps", ("D-pad", "X", "O"))):
        canvas = Image.new("RGBA", (1040, 96))
        draw = ImageDraw.Draw(canvas)
        box(0, 0, 520, 48, "#16171d", 14)
        for key, x, width, title in zip(keys, (15, 173, 319), (69, 64, 105),
                                      (("Сброс", "Reset"), ("Звук", "Sound"), ("Назад", "Back"))):
            box(x, 9, width, 30, YELLOW, 7)
            if key == "D-pad":
                box(x+33, 15, 3, 15, INK)
                poly([(x+27, 24), (x+42, 24), (x+35, 33)], INK)
            else:
                label((key, key), x+width/2, 23, 18)
            label(title, x+width+7, 23, 19, "white", "l")
        save("v2_"+device+"_profile")
    # Keep the older filenames in upgrade packages without the old fare labels.
    for key, title in (("economy", ("Эконом", "Economy")), ("comfort", ("Комфорт", "Comfort"))):
        canvas = Image.new("RGBA", (644, 98))
        draw = ImageDraw.Draw(canvas)
        box(0, 0, 322, 49, GRAY, 15)
        label(title, 161, 24)
        save("v2_"+key)

    for name, title, tint, bg in [
        ("board", ("Пассажир садится", "Getting in"), BLUE, "#e6f2ff"),
        ("pickup", ("До зоны подачи", "To pickup zone"), BLUE, "#e6f2ff"),
        ("searching", ("Ищем пассажира", "Finding rider"), BLUE, "#e6f2ff"),
        ("drive", ("До зоны высадки", "To drop-off zone"), GREEN, "#dcf6ec"),
        ("exit", ("Пассажир выходит", "Getting out"), GREEN, "#dcf6ec"),
        ("stop", ("Остановитесь", "Stop the car"), INK, "#fff4cf"),
        ("full", ("Освободите место", "Free up a seat"), INK, "#fff4cf"),
        ("move", ("Ближе к тротуару", "Pull closer to the curb"), INK, "#fff4cf"),
    ]:
        canvas = Image.new("RGBA", (708, 120))
        draw = ImageDraw.Draw(canvas)
        box(0, 0, 354, 60, bg, 18)
        box(15, 17, 6, 26, tint, 3)
        label(title, 132 if name in ("pickup", "drive") else 177, 29, 23, tint)
        save("r_zone_"+name)
    canvas = Image.new("RGBA", (1088, 96))
    draw = ImageDraw.Draw(canvas)
    for i, char in enumerate("0123456789$.,кмс~" if ru else "0123456789$.,kms~"):
        label((char, char), i*32+16, 23, 38, "white", limit=32)
    save("digits")

    # Receipt-only formula key. Values come from the frozen quote.
    canvas = Image.new("RGBA", (700, 256))
    draw = ImageDraw.Draw(canvas)
    for i, caption in enumerate([("($28,60 + $18,20 за км) ×", "($28.60 + $18.20 per km) ×"),
                                 ("Фиксированно  $46,80 ×", "Flat fare  $46.80 ×"),
                                 ("Фиксированно  $24", "Flat fare  $24"),
                                 ("Фиксированно  $32", "Flat fare  $32")]):
        box(0, i*32, 350, 31, GRAY, 11)
        label(caption, 140 if i < 2 else 175, i*32+15, 18, MUTED)
    save("r_rates")
