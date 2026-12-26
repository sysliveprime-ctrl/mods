import re
import os

# Общие переводы для всех файлов
common_translations = {
    "ASSASSINATE": "ЛИКВИДИРОВАТЬ", "KILL": "УБИТЬ", "UNSEEN": "НЕЗАМЕТНО",
    "BRING ALIVE": "ПРИВЕСТИ ЖИВЫМ", "LONG SHOT": "ДАЛЬНИЙ ВЫСТРЕЛ",
    "FROM A CAR": "ИЗ МАШИНЫ", "AT SEA": "В МОРЕ",
    "LOAD THEM": "ПОГРУЗИ ИХ", "TO THE MEET": "К ВСТРЕЧЕ", "HANDOVER": "ПЕРЕДАЧА",
    "closest": "ближайший",
    "north": "север", "north-east": "северо-восток", "east": "восток",
    "south-east": "юго-восток", "south": "юг", "south-west": "юго-запад",
    "west": "запад", "north-west": "северо-запад",
}

def translate_file(filename):
    if not os.path.exists(filename):
        return 0
    
    with open(filename, 'r', encoding='utf-8') as f:
        content = f.read()
    
    translated = content
    for eng, rus in common_translations.items():
        translated = translated.replace(f'"{eng}"', f'"{rus}"')
        translated = translated.replace(f'"{eng}.', f'"{rus}.')
        translated = translated.replace(f' {eng}"', f' {rus}"')
        translated = translated.replace(f' {eng},', f' {rus},')
    
    if translated != content:
        with open(filename + '.ru', 'w', encoding='utf-8') as f:
            f.write(translated)
        return sum(1 for line in content.split('\n') if any(t in line for t in common_translations.keys()))
    return 0

# Переводим все библиотеки contractor_*
total = 0
for file in os.listdir('.'):
    if file.startswith('contractor_') and file.endswith('.luau'):
        count = translate_file(file)
        if count > 0:
            print(f"{file}: {count} строк")
            total += count

print(f"\nВсего переведено: {total} строк в {len([f for f in os.listdir('.') if f.endswith('.luau.ru')])} файлах")
