#!/usr/bin/env python3
"""Лічильник для Amdir Interface: addons/Skada/Skada -> addons/AmdirInterface/AmdirInterface_Skada.

Правки робимо в addons/Skada, потім запускаємо це. Тека вантажиться на вимогу (Meter.lua), тож вимкнений модуль нічого не займає.
Усередині лічильник і далі зветься "Skada": інакше не спілкувався б з копіями Skada в інших гравців.
"""
import os, re, shutil
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC, NAME = os.path.join(ROOT, "addons/Skada/Skada"), "AmdirInterface_Skada"
DST = os.path.join(ROOT, "addons/AmdirInterface", NAME)
shutil.rmtree(DST, ignore_errors=True)
shutil.copytree(SRC, DST)
n = 0
for d, _, files in os.walk(DST):
    for f in files:
        p, rel = os.path.join(d, f), os.path.relpath(os.path.join(d, f), DST)
        if rel.startswith("Locales/"):
            if f not in ("enUS.lua", "ruRU.lua", "Load.xml"):
                os.remove(p); continue
        if not f.endswith((".lua", ".xml")) or rel.startswith("Libs/"):
            continue
        old = s = open(p, encoding="utf-8", newline="").read()
        s = re.sub(r"^local folder, (\w+) = \.\.\.", r'local folder, \1 = "Skada", select(2, ...)', s, flags=re.M)
        s = s.replace("NewLocale(..., ", 'NewLocale("Skada", ')
        s = re.sub(r"(GetAddOnMetadata|GetAddOnMemoryUsage)\((?:folder|\"Skada\")", rf'\1("{NAME}"', s)
        s = s.replace(r"format([[Interface\AddOns\%s\Media]], folder)", rf"[[Interface\AddOns\{NAME}\Media]]")
        if rel == "Locales/Load.xml":
            s = re.sub(r'\s*<Script file="(?!enUS|ruRU)\w+\.lua"\s*/>', "", s)
        if s != old:
            n += 1
            open(p, "w", encoding="utf-8", newline="").write(s)
toc = open(os.path.join(DST, "Skada.toc"), encoding="utf-8").read()
os.remove(os.path.join(DST, "Skada.toc"))
version = re.search(r"## Version: (\S+)", toc)[1]
date = re.search(r"## X-Date: (.+)", toc)[1].strip()  # без неї падають налаштування Skada в «Інтерфейс» і /skada version
body = toc[toc.index("Libs\\Load.xml"):]
open(os.path.join(DST, NAME + ".toc"), "w", encoding="utf-8").write(f"""## Interface: 30300
## Title: Amdir Interface: лічильник
## Notes: Лічильник бою Skada у складі Amdir Interface. Вмикається в /ai, Лічильник.
## Author: Kader (bkader#5341)
## Version: {version}
## X-Date: {date}
## X-Credits: Zarnivoop
## X-License: MIT/X
## LoadOnDemand: 1
## Dependencies: AmdirInterface
## SavedVariables: SkadaDB
## SavedVariablesPerCharacter: SkadaCharDB

{body}""")
print(f"{NAME} {version}: змінено файлів {n}")
