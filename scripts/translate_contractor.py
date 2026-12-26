import re

# Словарь переводов для contractor.luau
translations = {
    "Dario": "Дарио", "Vince": "Винс", "Teddy": "Тедди", "Rhett": "Ретт", "Boone": "Бун", 
    "Yusef": "Юсеф", "Enzo": "Энцо", "Marcus": "Маркус", "Clay": "Клей",
    "Marisol": "Марисоль", "Odalys": "Одалис", "Camila": "Камила", "Lorna": "Лорна",
    "Delia": "Делия", "Ines": "Инес", "Renata": "Рената",
    "Quill": "Квилл", "Vega": "Вега", "Marlowe": "Марлоу", "Ochoa": "Очоа",
    "Pruitt": "Прутт", "Salcedo": "Сальседо", "Krane": "Крейнд", "Delacroix": "Делакруа",
    "Whitlock": "Уитлок", "Batista": "Батиста", "Moreau": "Моро", "Strand": "Странд",
    "Ibarra": "Ибарра", "Calloway": "Кэлловей", "Reyes": "Рейес", "Dunmore": "Данмор",
    "cash": "наличные", "Buckme": "БакМи", "your stash": "твой тайник",
    "Contractor": "Контрактор", "Contract failed": "Контракт провален",
    "Rated": "Оценка", "Promoted": "Повышен", "Go to the marked area": "Иди в отмеченную зону",
    "Stay in the area": "Останься в зоне", "finding": "ищем",
    "No eyes on anyone there": "Никого там не видно", "Contract void": "Контракт аннулирован",
    "Mark down": "Метка сброшена", "Get": "Получи", "clear of the body": "в стороне от тела",
    "lose any heat": "сбрось розыск", "to get paid": "чтобы получить оплату",
    "There's a car": "Есть машина", "unlocked": "не заперта", "Take it and go": "Бери и уезжай",
    "Aim at": "Целься в", "up close": "вблизи",
    "Deal with the bodyguards": "Разберись с охраной", "gives up once they are down": "сдастся, когда они падут",
    "Hands up": "Руки вверх", "Pull a car up beside": "Подгони машину к", "and they'll get in": "и они сядут",
    "Keep them breathing": "Дай им дышать",
    "Pull up next to": "Подъедь к", "Get a car to": "Найди машину для",
    "Take": "Отвези", "to the meet": "к встрече",
    "Get back in the car with": "Возвращайся в машину с",
    "Lose the police first": "Сначала сбрось копов",
    "They won't take a hot package": "Они не возьмут горячий груз",
    "Lose the police, then come back": "Сбрось копов, потом возвращайся",
    "Let them out": "Выпусти их", "they get in the other car": "сядут в другую машину",
    "They'll be collected": "Их заберут",
    "Handing over": "Передаёшь",
    "Bodyguard": "Охрана", "Back off. Now.": "Отойди. Сейчас же.",
    "They have seen you": "Они тебя видели", "Keep away": "Держись подальше",
    "or get a disguise": "или надень маскировку",
    "Their lead is looking at you hard": "Их лидер пристально смотрит на тебя",
    "Don't run, don't draw": "Не беги, не достань оружие",
    "keep your distance": "держи дистанцию",
}

def translate_line(line):
    # Заменяем английские имена и фразы на русские
    result = line
    for eng, rus in translations.items():
        result = result.replace(f'"{eng}"', f'"{rus}"')
        result = result.replace(f'"{eng}.', f'"{rus}.')
        result = result.replace(f' {eng}"', f' {rus}"')
        result = result.replace(f' {eng},', f' {rus},')
    return result

# Читаем файл
with open('contractor.luau', 'r', encoding='utf-8') as f:
    lines = f.readlines()

# Переводим
translated = [translate_line(line) for line in lines]

# Записываем
with open('contractor.luau.ru', 'w', encoding='utf-8') as f:
    f.writelines(translated)

print(f"Переведено {len([l for l in lines if any(t in l for t in translations.keys())])} строк")
