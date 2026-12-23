"""Build the bilingual driver sheet and the MM3 lookup from the reviewed fleet."""
import argparse
import csv
from pathlib import Path
import re
from PIL import Image, ImageDraw, ImageFont
from career_ui import sedan

ROOT = Path(__file__).resolve().parents[1]
MEDIA = ROOT/"scripts/media/yandaxi"
TABLE = ROOT/"project/experiments/yandaxi-classes.csv"
INK, GRAY, WHITE = "#1c1e25", "#596273", "#ffffff"
GOLD, MINT, PURPLE = "#ffda22", "#006e52", "#7934d4"
TIERS = {"Эконом":"economy", "Комфорт":"comfort", "Комфорт+":"comfort_plus", "Бизнес":"business"}


def fleet():
    with TABLE.open(encoding="utf-8-sig") as file:
        rows = list(csv.DictReader(file, delimiter=";"))
    assert len(rows) == len({row["MM3"] for row in rows}) == 160
    assert len({row["Код VISE"] for row in rows}) == len(rows)
    lines = ["local fleet = {"]
    for i, row in enumerate(rows, 1):
        model = row["MM3"]
        assert re.fullmatch("0x[0-9A-F]{16}", model)
        sport = row["Категория VISE"] in ("Спортивные", "Суперкары", "Спортивная классика")
        tier = TIERS[row["Класс"]]
        price = row["Регистрация, $"]
        if sport:
            assert tier == "business"
        elif price:
            assert tier == list(TIERS.values())[sum(int(price) >= n for n in (4000, 8000, 20000))]
        lines.append(f'    ["{model}"]={{id={i},tier="{tier}",sport={str(sport).lower()}}}, -- {row["Код VISE"]}')
    return rows, "\n".join(lines+["}"])


def render(rows, lang):
    tiles = {}

    def add(key, w, h, color=None, radius=0):
        nonlocal image, d
        assert key not in tiles
        image = tiles[key] = Image.new("RGBA", (w*2,h*2))
        d = ImageDraw.Draw(image)
        if color:
            rect(0,0,w,h,color,radius)

    def rect(x,y,w,h,c,r=0):
        d.rounded_rectangle((x*2,y*2,(x+w)*2-1,(y+h)*2-1),2*r,fill=c)

    def label(pair,x,y,sz,width,c=INK,anchor="m"):
        text = pair[lang] if isinstance(pair,tuple) else pair
        while True:
            font = ImageFont.truetype(str(MEDIA/"PTSans-Bold.ttf"),sz*2)
            if d.textlength(text,font=font) <= width*2:
                break
            sz -= 1
            assert sz >= 12, text
        d.text((x*2,y*2-2),text,c,font,anchor=anchor+"m")

    def poly(pts,c):
        d.polygon([(2*x,2*y) for x,y in pts],fill=c)

    image = d = None
    add("home",386,739,WHITE)
    label(("Город","City"),18,35,31,181,anchor="l")
    rect(18,75,350,133,"#242834",22)
    label(("Ваша машина","Your vehicle"),36,102,17,215,"#cad1e0","l")
    sedan(d,201,142,161,GOLD)
    label(("Ваш тариф","Your fare class"),25,239,17,202,GRAY,"l")
    rect(278,241,83,34,"#f1f3f6",11)
    rect(18,307,350,149,"#def8ed",22)
    rect(36,409,314,10,"#bcded5",5)
    label("+$1 000",350,337,22,104,MINT,"r")
    rect(18,590,350,58,GOLD,20)
    rect(18,664,350,56,"#f1f2f5",17)
    rect(133,664,120,56,GOLD,17)
    for x,pair in [(75,("Доход","Income")),(193,("Город","City")),(310,("Профиль","Profile"))]:
        label(pair,x,692,19,106)
    for compact in (False, True):
        add("shiftSmall" if compact else "shift",350,54 if compact else 88)
        for x,title in [(0,("За смену","Shift earnings")),(180,("Выполнено","Completed"))]:
            rect(x,0,170,54 if compact else 88,"#f1f3f6",16 if compact else 22)
            label(title,x+15,14 if compact else 24,16 if compact else 17,140,GRAY,"l")
    for key,pair in [("online",("На линию","Go online")),("offline",("Сойти с линии","Go offline"))]:
        add(key,320,48)
        label(pair,160,24,25,300)
    for key,pair in [("off",("Вне линии","Offline")),("search",("Ищем заказ","Looking for a ride"))]:
        add(key,176,34)
        tone = GRAY if key=="off" else MINT
        label(pair,170,17,18,148,tone,"r")
        width=d.textlength(pair[lang],font=ImageFont.truetype(str(MEDIA/"PTSans-Bold.ttf"),36))/2
        rect(153-width,13,9,9,"#939cad" if key=="off" else MINT,5)
    for i,row in enumerate(rows,1):
        add("car"+str(i),238,26)
        label(row["Модель"],1,13,22,235,WHITE,"l")
    for key,pair in [("noCar",("Сядьте за руль","Get in the driver’s seat")),
                     ("other",("Автомобиль","Car")),("moto",("Мототакси","Motorcycle taxi"))]:
        add(key,310,32)
        label(pair,1,16,23,307,WHITE,"l")
    for ru,en in TIERS.items():
        name=(ru, en.replace("_plus","+").capitalize())
        add("badge_"+en,149,34,"#404656",11)
        label(("Класс · "+ru,"Class · "+name[1]),74,17,18,141,WHITE)
        add("large_"+en,218,40)
        label(name,1,20,31,215,INK,"l")
        if en!="economy":
            add("permit_"+en,242,52)
            label(name,1,26,42,239,INK,"l")

    for target,goal,threshold in [(50,("Комфорт+","Comfort+"),"3.00"),(100,("Бизнес","Business"),"3.50")]:
        add("goal"+str(target),314,99)
        label(("Следующий допуск","Next driver tier"),1,12,17,274,GRAY,"l")
        d.line([(598,44),(598,10),(611,8),(622,12),(622,30),(610,26),(598,28)],fill=GRAY,width=3)
        label(goal,1,56,32,190,INK,"l")
        rect(0,82,314,11,"#d4d7dc",6)
        for passed in (False,True):
            add(("met" if passed else "need")+str(target),267,30)
            color=MINT if passed else "#924516"
            label(("Рейтинг выше "+threshold.replace(".",","),"Rating above "+threshold),1,15,20,211,color,"l")
            if passed:
                d.line([(498,30),(509,41),(529,16)],fill=MINT,width=5)
    add("top",314,160)
    label(("Высший допуск получен","Highest tier unlocked"),1,37,26,312,INK,"l")
    rect(0,75,314,11,MINT,6)
    label(("Все тарифы открыты","All fare classes unlocked"),1,120,21,312,MINT,"l")
    for key,title,note in [
        ("comfort",("Начальный допуск","Starting tier"),("Рейтинг не требуется","No rating required")),
        ("comfort_plus",("Как сохранить «Комфорт+»","Keep Comfort+"),("Держите рейтинг выше 2,80","Keep your rating above 2.80")),
        ("business",("Как сохранить «Бизнес»","Keep Business"),("Держите рейтинг выше 3,20","Keep your rating above 3.20"))]:
        add("keep_"+key,278,56)
        label(title,1,15,20,275,INK,"l")
        label(note,1,40,18,275,GRAY,"l")
    add("experience",312,34)
    label(("Стаж набран","Trip target reached"),1,17,22,310,INK,"l")
    add("more",46,34)
    label(("Ещё",""),1,17,22,44,INK,"l")
    for key,ru,en in [("tripOne","поездка","more trip"),("tripFew","поездки","more trips"),("tripMany","поездок","more trips")]:
        add(key,142,34)
        label((ru,en),1,17,22,139,INK,"l")
    # Keep the whole bonus line in one sprite, including English word order.
    for n in range(1,21):
        noun="заказ" if n==1 else "заказа" if 2<=n<=4 else "заказов"
        add("remaining"+str(n),250,42)
        label((f"Ещё {n} {noun}",f"{n} more trip"+("s" if n>1 else "")),0,21,31,248,MINT,"l")
    for key,pair in [("done",("Цель выполнена","Target reached")),("verify",("Выплата не подтверждена","Payment unconfirmed"))]:
        add(key,314,42)
        label(pair,0,21,30,312,MINT,"l")
    for key,pair in [("day",("Премия за сутки","Daily bonus")),("earned",("Премия получена","Bonus earned")),
                     ("pending",("Проверьте баланс","Check balance"))]:
        add(key,214,40)
        label(pair,0,20,20,199,MINT,"l")
    for key,pair in [("before",("До","Until")),("again",("Снова в","Again at")),
                     ("start",("С первого заказа · 24 ч","First order starts 24h")),("rewind",("Ждём возврата времени","Waiting for clock sync")),("noClock",("Время недоступно","Clock unavailable"))]:
        add(key,213,36)
        label(pair,0,18,17,211,MINT,"l")
    for key,pair in [("orders",("заказов","trips")),("order",("заказ","trip")),("few",("заказа","trips"))]:
        add(key,96,36)
        label(pair,0,18,26,95,INK,"l")
    for key,pair in [("save",("Профиль не сохранён","Profile not saved")),
                     ("reward",("Премия за сутки  +$1 000","Daily bonus  +$1,000")),
                     ("rewardWin",("Вовремя · Премия +$1 000","On time · Daily bonus +$1,000")),
                     ("rewardLate",("Опоздание · Премия +$1 000","Late · Daily bonus +$1,000"))]:
        add(key,350,36,"#dcf7ee" if key.startswith("reward") else "#ffebe7",12)
        label(pair,175,18,18,334,MINT if key.startswith("reward") else "#ad352b")
    for key,s in [("slash","/"),("colon",":")]:
        add(key,12,32)
        label(s,6,16,20,12)
    add("phoneOrder",386,82,WHITE)
    label(("Новый заказ","New request"),20,40,28,318,anchor="l")
    rect(327,18,40,40,GOLD,14)
    label("Y",347,38,26,34)
    add("edgeTop",392,25)
    rect(0,0,392,55,WHITE,23)
    add("edgeBottom",392,25)
    rect(0,-30,392,55,WHITE,23)
    add("metrics",356,88)
    for x,c,col,pair in [(0,"#e5f3ff","#10568b",("До подачи","Pickup")),(184,"#e2f8ee",MINT,("Поездка","Trip"))]:
        rect(x,0,172,88,c,16)
        label(pair,x+86,22,18,153,col)
    add("surge",356,52,"#f0e5ff",14)
    poly([(30,9),(13,29),(24,29),(20,44),(40,21),(29,21)],PURPLE)
    label(("Повышенный спрос","High demand"),48,26,21,218,PURPLE,"l")
    for k,factor in [("15",("×1,5","×1.5")),("20","×2"),("30","×3")]:
        add("factor"+k,82,44)
        label(factor,78,22,29,80,PURPLE,"r")
    add("urgent",356,39,"#fff0c7",12)
    label(("Срочный заказ","Urgent request"),14,20,19,222,"#7c4800","l")
    label(":",294,19,21,12)
    for key,pair,letter in [("A",("Откуда","From"),"A"),("B",("Куда","To"),("Б","B"))]:
        add("pin"+key,26,26,GOLD if key=="A" else INK,13)
        label(letter,13,13,17,22,INK if key=="A" else WHITE)
        add("address"+key,220,28)
        label(pair,1,14,17,210,GRAY,"l")
    for dev,no,yes in [("kb","Del","Enter"),("xbox","X","A"),("ps","□","×"),("phone","","")]:
        for boost in (False,True):
            phone=dev=="phone"
            h=70 if phone else 52
            add("buttons"+dev+str(int(boost)),356,h)
            rect(0,0,143,h,"#eef0f4",16)
            rect(152,0,204,h,PURPLE if boost else GOLD,16)
            white=WHITE if boost else INK
            for x,width,key,pair,c in [(0,143,no,("Пропустить","Skip"),INK),(152,147,yes,("Принять","Accept"),white)]:
                inset=0
                if key:
                    w=42 if dev=="kb" and key=="Enter" else 29
                    rect(x+7,h//2-13,w,26,"#e8d8ff" if boost and yes==key else WHITE,8)
                    if key=="□":
                        d.rectangle(((x+16)*2,h-12,(x+27)*2,h+10),outline=INK,width=3)
                    else:
                        label(key,x+7+w/2,h/2,15,w-3)
                    inset=w+7
                label(pair,x+(width+inset)/2,h/2,20 if phone else 18,width-inset-8,c)
    colors={"blue":"#1868b9","green":MINT,"red":"#bf372c","amber":"#af5a07","purple":PURPLE}
    bg={"blue":"#e6f3ff","green":"#dcf7ee","red":"#ffebe7","amber":"#fff0c7","purple":"#f0e5ff"}
    for key,c in colors.items():
        # Both popup and mini-receipt are white. Keep the rounded edge inside
        # the sampled quad, away from the atlas cut at fractional HUD scales.
        add("icon_"+key,50,50,WHITE)
        rect(2,2,46,46,bg[key],16)
        if key=="green":
            d.line([25,51,43,69,76,32],fill=c,width=6)
        elif key=="purple":
            poly([(10,15),(18,21),(25,12),(32,21),(40,15),(36,33),(14,33)],c)
            rect(15,35,20,2,c)
        elif key=="blue":
            poly([(10,23),(39,10),(27,40),(23,27)],c)
        else:
            d.ellipse((21,21,79,79),outline=c,width=5)
            label("!",25,25,24,16,c)
    for name,height in (("banner",92),("bill",208)):
        add(name,416,height,WHITE,23)
        if height>92:
            rect(18,87,380,1,"#e1e4ea")
    # Keys shared by transient notices, persistent directions and the receipt.
    messages = """
speed|Пассажира пугает скорость|Slow down for your rider|Сбавьте скорость|You are driving too fast
turn|Пассажира укачивает|Your rider feels sick|Поворачивайте плавнее|Take corners gently
damage|Пассажир испугался|Your rider is scared|Будьте осторожнее за рулём|Drive carefully
earlyStop|Пассажир просит выйти|Rider wants to get out|Остановитесь в безопасном месте|Stop in a safe place
orderSearch|Ищем заказ|Looking for a ride|Вы на линии|You’re online
pickup|До зоны посадки|Pickup zone|Осталось|Remaining
drive|До зоны высадки|Drop-off zone|Осталось|Remaining
wait|Подъедьте ближе|Move closer|До пассажира|Rider distance
stop|Остановитесь здесь|Stop here|Вы в зоне посадки|In the pickup zone
endStop|Остановитесь здесь|Stop here|Вы у места высадки|At the destination
searching|Ищем пассажира|Finding the rider|Оставайтесь у места подачи|Stay at the pickup point
checking|Проверяем подход|Checking the path|Ищем путь к двери|Looking for a way to the door
walk|Пассажир идёт|Rider approaching|До машины|Distance
blocked|Пассажир не может подойти|Rider cannot reach you|Подъедьте ближе к тротуару|Pull closer to the curb
full|Освободите место|Free a seat|Нет свободных мест|No passenger seat available
move|Сместите машину|Move the car|Освободите подход к двери|Clear the way to the door
safe|Сместите машину|Move the car|Нужен безопасный выход|Find a safe place to exit
enter|Пассажир садится|Rider getting in|Дождитесь посадки|Wait for the rider
exit|Пассажир выходит|Rider getting out|Дождитесь завершения поездки|Wait for the trip to end
cancelstop|Заказ отменён|Ride cancelled|Остановитесь для выхода пассажира|Stop to let the rider out
driverWait|Вернитесь за руль|Return to the wheel|До отмены|Cancellation in
late|Время вышло|Time is up|Продолжайте без срочного бонуса|Continue without the rush bonus
cancel|Заказ отменён|Ride cancelled
offline|Вы сняты с линии|You’re offline
why_blocked|Пассажир не смог сесть|Rider could not get in
why_lost|Пассажир покинул машину|Rider left the car
why_exit|Не удалось завершить поездку|Could not finish the trip
why_road|Маршрут недоступен|Route unavailable
why_full|Нет свободных мест|No seats available
why_driver|Вы больше не за рулём|You are no longer driving
why_damage|Машина не на ходу|Vehicle disabled
why_wanted|Вас разыскивает полиция|You are wanted
why_mission|Началась миссия|Mission started
why_unavailable|Заказы недоступны|Rides unavailable
why_money|Проверьте игровой счёт|Check your balance
why_vehicle|Нужна машина с местом|Passenger seat required
why_offline|Заказы недоступны|Rides unavailable
leveldown|Допуск снижен|Driver tier lowered
plus|Открыт «Комфорт+»|Comfort+ unlocked|50 поездок · рейтинг выше 3,00|50 trips · rating above 3.00
business|Открыт «Бизнес»|Business unlocked|100 поездок · рейтинг выше 3,50|100 trips · rating above 3.50
retry|Премия пока не начислена|Bonus not paid yet|Ошибка записи · Осталось 1 из 20|Save failed · One more trip needed
error|Профиль не сохранён|Profile not saved|Проверьте сохранение игры|Check your save data
uncertain|Выплата не подтверждена|Payment unconfirmed|Проверьте баланс|Check your balance
bank|Зачислено|Credited|На карту BuckMe|To BuckMe
wallet|Получено|Received|Наличными|Cash
partial|Частичная оплата|Partial fare|Досрочная высадка|Early drop-off
bonusWin|Вовремя · Премия за сутки|On time · Daily bonus
bonusLate|Опоздание · Премия за сутки|Late · Daily bonus
won|Успели вовремя · 5 звёзд|On time · 5 stars
missed|Без срочного бонуса|No rush bonus
bonus|Премия за сутки · 20 / 20|Daily bonus · 20 / 20
unrated|Без оценки|No rating
"""
    for key in ("economy","comfort","comfort_plus","business"):
        ru = next(n for n,v in TIERS.items() if v==key)
        en = key.replace("_plus","+").capitalize()
        messages += f"level_{key}|Теперь доступен «{ru}»|Available now — {en}\n"
    for line in messages.strip().splitlines():
        key,*parts=line.split("|")
        for i in range(len(parts)//2):
            small=i or key.startswith(("why_","level_")) or key in ("bonus","unrated","bonusWin","bonusLate","won","missed")
            w=182 if not small and key in ("bank","wallet","partial") else 282
            add(("sub_" if i else "msg_")+key,w,26)
            label(tuple(parts[2*i:2*i+2]),1,13,18 if small else 22,w-3,GRAY if small else INK,"l")
    for key,pair in [("fare",("Поездка","Trip")),("tip",("Чаевые","Tip")),("rating",("Рейтинг","Rating")),
                     ("bonus",("Премия","Bonus"))]:
        add("bill_"+key,105,30)
        label(pair,1,15,18,102,GRAY,"l")

    # Pack by height. Coordinates are shared by both languages.
    sheet = Image.new("RGBA",(2048,2048))
    cells = {}
    # Reserve the portrait column only until the shelves pass the City screen.
    home = tiles.pop("home")
    home_w,home_h=home.width//2,home.height//2
    cells["home"] = (2,2,home_w,home_h)
    sheet.paste(home.resize((home_w,home_h),Image.Resampling.LANCZOS),(2,2))
    shelves=[]
    for key,tile in sorted(tiles.items(),key=lambda item:-item[1].height):
        w,h=tile.width//2,tile.height//2
        shelf=next((r for r in shelves if r[0]+w+2<=2048),None)
        if not shelf:
            y=shelves[-1][1]+shelves[-1][2]+4 if shelves else 2
            assert y+h+2<=2048,(key,y)
            shelf=[home_w+6 if y<home_h+6 else 2,y,h]
            shelves.append(shelf)
        x,y=shelf[:2]
        cells[key]=(x,y,w,h)
        sheet.paste(tile.resize((w,h),Image.Resampling.LANCZOS),(x,y))
        if key.startswith("icon_"):
            # Cover the last resampling fringe and the neighbouring atlas texel.
            ImageDraw.Draw(sheet).rectangle((x-1,y-1,x+w,y+h),outline=WHITE,width=2)
        shelf[0]+=w+4
    return sheet,cells


def main(check):
    rows, models = fleet()
    previous=None
    for i, lang in enumerate(("ru","en")):
        sheet,cells = render(rows,i)
        assert not previous or cells==previous
        previous=cells
        out=MEDIA/f"atlas_driver_{lang}.png"
        if check:
            for name,(x,y,w,h) in cells.items():
                if name.startswith("icon_"):
                    # Both sides of the UV cut must be solid white on all edges.
                    box=sheet.crop((x-1,y-1,x+w+1,y+h+1))
                    box.paste(WHITE,(2,2,w,h))
                    assert box.getextrema()==((255,255),)*4, name
            with Image.open(out) as old:
                assert old.tobytes()==sheet.tobytes(),out
        else:
            sheet.save(out)
    atlas = "local driverCells: {[string]:{number}} = {\n"+"".join(
        f'    {k}={{{x},{y},{w},{h}}},\n' for k,(x,y,w,h) in cells.items())+"}"
    for name,tag,body in [("vehicle","fleet",models),("ui","driver cells",atlas)]:
        path=ROOT/f"scripts/lib/yandaxi_{name}.luau"
        text=path.read_text(encoding="utf-8")
        a=text.index("\n",text.index("-- Generated "+tag))+1
        b=text.index("-- End "+tag,a)
        result=text[:a]+body+"\n"+text[b:]
        if check:
            assert text==result,path
        else:
            path.write_text(result,encoding="utf-8",newline="\n")
    print("PASS driver fleet and sprites",len(rows),len(cells))


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    main(parser.parse_args().check)
