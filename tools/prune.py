#!/usr/bin/env python3
"""Які пакети релізу вже можна стерти: назви по одній у рядок.

    gh release view packages --json assets | tools/prune.py index.tsv [previous.tsv]

Гра оновлює каталог при вході й далі раз на кілька годин, тож ще довго просить пакети зі старого каталогу.
Стерти їх одразу - гравець побачить HTTP 404. Тому заміненому пакету лишаємо KEEP днів від появи новішого.
"""
import datetime, json, re, sys

KEEP = 7


def stale(assets, listed, now):
    border = now - datetime.timedelta(days=KEEP)
    ident = lambda n: re.sub(r"-[0-9a-f]{12}\.zip$", "", n)
    newest = {}
    for name, made in assets:
        newest[ident(name)] = max(made, newest.get(ident(name), made))
    return [n for n, _ in assets if n not in listed and newest[ident(n)] < border]


def main():
    listed = set()
    for path in sys.argv[1:]:
        try:
            text = open(path, encoding="utf-8").read()
        except FileNotFoundError:       # перший запуск: попереднього каталогу нема
            continue
        listed.update(re.findall(r"/([^/\t]+\.zip)(?=\t)", text))
    if not listed:
        sys.exit("каталог порожній - нічого не стираю")
    assets = [(a["name"], datetime.datetime.fromisoformat(a["createdAt"].replace("Z", "+00:00"))) for a in json.load(sys.stdin)["assets"]]
    print("".join(n + "\n" for n in stale(assets, listed, datetime.datetime.now(datetime.timezone.utc))), end="")


if __name__ == "__main__":
    main()
