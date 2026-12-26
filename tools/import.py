#!/usr/bin/env python3
"""Кладе сторонній аддон у спільний вигляд: addons/<id>/addon.json + теки аддона поруч.

    tools/import.py архів.zip --id Omen --title Omen --category "Рейди і підземелля" \
        --description "..." --source https://github.com/...
"""
import argparse, json, os, posixpath, shutil, sys, tempfile, zipfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import SKIP_DIRS, find_toc, toc_tags, usable

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def unpack(archive, dest):
    """Повертає назви тек. Тека аддона - та, де лежить .toc з її назвою; .toc у корені архіву - теж."""
    z = zipfile.ZipFile(archive)
    files = {}
    for i in z.infolist():
        n = i.filename.replace("\\", "/")
        parts = n.split("/")
        if i.is_dir() or n.startswith("/") or ".." in parts or any(p in SKIP_DIRS or p == "__MACOSX" for p in parts):
            continue
        files[n] = i
    tocs = sorted((n for n in files if n.lower().endswith(".toc")), key=lambda n: (n.count("/"), len(n)))
    roots = {}                       # тека в архіві -> назва аддона
    for t in tocs:
        d, stem = posixpath.dirname(t), posixpath.basename(t)[:-4]
        if any(d == r or d.startswith(r + "/") or r == "" for r in roots):
            continue                 # вкладена бібліотека чи другий .toc тієї самої теки
        siblings = [posixpath.basename(x)[:-4] for x in tocs if posixpath.dirname(x) == d]
        base = posixpath.basename(d)
        same = [s for s in siblings if s.lower() == base.lower()]
        roots[d] = same[0] if same else min(siblings, key=len)
    for d, name in roots.items():
        prefix = d + "/" if d else ""
        for n, i in files.items():
            rel = n[len(prefix):]
            if not n.startswith(prefix) or not usable(rel):
                continue
            p = os.path.join(dest, name, *rel.split("/"))
            os.makedirs(os.path.dirname(p), exist_ok=True)
            with z.open(i) as src, open(p, "wb") as dst:
                shutil.copyfileobj(src, dst)
    # Ліцензія з кореня репозиторію має лишитися разом з аддоном.
    if roots:
        first = os.path.join(dest, sorted(roots.values(), key=len)[0])
        for n, i in files.items():
            b = posixpath.basename(n)
            if b.lower().split(".")[0] in ("license", "copying", "licence") and n.count("/") <= 1 and usable(b if "." in b else "LICENSE"):
                p = os.path.join(first, b)
                if not os.path.exists(p):
                    with open(p, "wb") as dst:
                        dst.write(z.read(i))
    return sorted(roots.values(), key=str.lower)


def add(archive, meta, ident):
    dest = os.path.join(ROOT, "addons", ident)
    with tempfile.TemporaryDirectory(dir=ROOT) as tmp:
        folders = unpack(archive, tmp)
        if not folders:
            raise SystemExit(f"{ident}: в архіві немає .toc")
        for f in folders:
            if f.lower().startswith("blizzard_") or not find_toc(os.path.join(tmp, f)):
                raise SystemExit(f"{ident}: погана тека {f}")
        os.makedirs(dest, exist_ok=True)
        for f in folders:
            shutil.rmtree(os.path.join(dest, f), ignore_errors=True)
            shutil.move(os.path.join(tmp, f), os.path.join(dest, f))
    main = min(folders, key=lambda f: (f.lower() != ident.lower(), len(f)))
    tags = toc_tags(find_toc(os.path.join(dest, main)))
    meta.setdefault("author", tags.get("author", ""))
    meta["main"] = main
    path = os.path.join(dest, "addon.json")
    if os.path.exists(path):             # оновлення: наш опис і переклад назви не затирати
        meta = {**meta, **json.load(open(path, encoding="utf-8")), "main": main}
    with open(path, "w", encoding="utf-8") as f:
        json.dump(meta, f, ensure_ascii=False, indent=2)
        f.write("\n")
    return folders


if __name__ == "__main__":
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("archive")
    for k in ("id", "title", "category", "description", "source"):
        a.add_argument("--" + k, required=k == "id", default="")
    a.add_argument("--icon", default="")
    o = a.parse_args()
    meta = {k: getattr(o, k) for k in ("title", "category", "description", "source", "icon") if getattr(o, k)}
    print(o.id, add(o.archive, meta, o.id))
