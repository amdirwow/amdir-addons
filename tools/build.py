#!/usr/bin/env python3
"""Збирає пакети й каталог для менеджера аддонів у грі.

    tools/build.py --out dist --base-url https://.../ [--previous index.tsv] [--sources тека]

addons/<id>/addon.json + теки аддона -> dist/<id>-<хеш>.zip і dist/index.tsv.
Версію для оновлень руками не ставимо: вона - хеш вмісту. Не змінився вміст - пакет лишається той
самий (рядок береться з --previous), і гравцям нічого не пропонується.

addon.json: title, category, description, author, source, tags (додаткові категорії), icon (назва з Interface\\Icons), notes (що нового),
version (інакше - з .toc), main (головна тека), license, disabled.
Наші аддони живуть у своїх репозиторіях: "repo": "amdirwow/...", "ref": "main" - код береться звідти;
"file": "X.zip" - якщо аддон там лежить архівом.
"""
import argparse, concurrent.futures as cf, datetime, hashlib, importlib.util, json, os, re, sys, tempfile, urllib.request, zipfile
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
from common import addon_files, find_toc, toc_tags
_s = importlib.util.spec_from_file_location("importer", os.path.join(HERE, "import.py"))
importer = importlib.util.module_from_spec(_s)
_s.loader.exec_module(importer)

FIELDS = "id title category version author size unpacked sha256 folders requires url icon source updated description notes".split()
ID = re.compile(r"[A-Za-z0-9_+-][A-Za-z0-9_.+-]{0,63}")


def clean(s):
    return re.sub(r"\s+", " ", str(s or "")).strip()


def fetch(meta, dest, sources):
    """Аддон зі свого репозиторію -> теки в dest."""
    name = meta["repo"].replace("/", "_") + "_" + meta.get("ref", "main") + ".zip"
    local = os.path.join(sources, name) if sources else None
    if not local or not os.path.exists(local):
        url = f"https://raw.githubusercontent.com/{meta['repo']}/{meta.get('ref', 'main')}/{meta['file']}" if meta.get("file") \
            else f"https://codeload.github.com/{meta['repo']}/zip/refs/heads/{meta.get('ref', 'main')}"
        local = os.path.join(sources or dest, name)
        with urllib.request.urlopen(url, timeout=120) as r, open(local, "wb") as f:
            f.write(r.read())
    importer.unpack(local, dest)
    if os.path.dirname(local) == dest:
        os.remove(local)


def build(ident, out, base_url, previous, sources):
    src = os.path.join(ROOT, "addons", ident)
    meta = json.load(open(os.path.join(src, "addon.json"), encoding="utf-8"))
    if meta.get("disabled"):
        return None
    if not ID.fullmatch(ident):
        raise ValueError("погана назва теки (id)")
    with tempfile.TemporaryDirectory() as tmp:
        if meta.get("repo"):
            fetch(meta, tmp, sources)
            src = tmp
        folders = sorted((d for d in os.listdir(src) if os.path.isdir(os.path.join(src, d)) and not d.startswith(".")), key=str.lower)
        if not folders:
            raise ValueError("немає жодної теки аддона")
        files, deps = [], set()
        for d in folders:
            toc = find_toc(os.path.join(src, d))
            if not toc:
                raise ValueError(f"у теці {d} немає {d}.toc - гра її не побачить")
            if d.lower().startswith("blizzard_"):
                raise ValueError(f"тека {d} підміняє інтерфейс гри")
            t = toc_tags(toc)
            for k in ("dependencies", "requireddeps", "dependancies"):
                deps.update(x.strip().lower() for x in re.split(r"[,\s]+", t.get(k, "")) if x.strip())
            files += [(f"{d}/{rel}", p) for rel, p in addon_files(os.path.join(src, d))]
        seen = {}
        for rel, _ in files:
            if seen.setdefault(rel.lower(), rel) != rel:
                raise ValueError(f"файли різняться лише регістром: {rel} і {seen[rel.lower()]}")
        main = meta.get("main") if meta.get("main") in folders else min(folders, key=lambda f: (f.lower() != ident.lower(), len(f)))
        tags = toc_tags(find_toc(os.path.join(src, main)))
        data = [(rel, open(p, "rb").read()) for rel, p in files]

    h = hashlib.sha256()
    for rel, b in data:
        h.update(rel.encode() + b"\0" + hashlib.sha256(b).digest())
    name = f"{ident}-{h.hexdigest()[:12]}.zip"
    url = base_url + name
    old = previous.get(ident)
    row = dict(id=ident, title=meta.get("title") or ident, category="|".join(dict.fromkeys([meta.get("category") or "Інше", *meta.get("tags", [])])), author=meta.get("author") or tags.get("author"),
               version=meta.get("version") or tags.get("version") or "", folders="|".join(folders), url=url,
               icon=meta.get("icon") or "INV_Misc_Gear_01", source=meta.get("source"), description=meta.get("description"), notes=meta.get("notes"),
               unpacked=sum(len(b) for _, b in data))
    # svn-мітки на зразок "$Revision: 123 $" і "@project-version@" гравцеві ні до чого
    v = clean(row["version"])
    m = re.search(r"\$\w+:\s*(.*?)\s*\$", v)
    v = m[1] if m else v
    row["version"] = "" if "@" in v or "$" in v or v == "wowi:revision" else v[:32]
    if old and old["url"] == url:
        row.update(size=old["size"], sha256=old["sha256"], updated=old["updated"])
    else:
        path = os.path.join(out, name)
        with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
            for rel, b in data:
                i = zipfile.ZipInfo(rel, (1980, 1, 1, 0, 0, 0))
                i.compress_type = zipfile.ZIP_DEFLATED
                z.writestr(i, b)
        blob = open(path, "rb").read()
        row.update(size=len(blob), sha256=hashlib.sha256(blob).hexdigest(), updated=datetime.date.today().isoformat())
    if not row["version"]:           # автор версії не пише - показуємо дату
        row["version"] = row["updated"].replace("-", ".")
    return row, deps


def read_index(path):
    rows = {}
    if path and os.path.exists(path):
        for line in open(path, encoding="utf-8").read().split("\n")[1:]:
            f = line.split("\t")
            if len(f) == len(FIELDS):
                rows[f[0]] = dict(zip(FIELDS, f))
    return rows


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--out", required=True)
    a.add_argument("--base-url", required=True)
    a.add_argument("--previous")
    a.add_argument("--sources", help="кеш архівів власних репозиторіїв")
    o = a.parse_args()
    os.makedirs(o.out, exist_ok=True)
    previous = read_index(o.previous)
    ids = sorted((d for d in os.listdir(os.path.join(ROOT, "addons")) if os.path.exists(os.path.join(ROOT, "addons", d, "addon.json"))), key=str.lower)
    rows, errors = [], []
    with cf.ProcessPoolExecutor(min(4, os.cpu_count() or 1)) as ex:
        jobs = {i: ex.submit(build, i, o.out, o.base_url, previous, o.sources) for i in ids}
        for i in ids:
            try:
                r = jobs[i].result()
                if r:
                    rows.append(r)
            except Exception as e:
                # Один зламаний аддон не спиняє решту: у каталозі лишається його попередня версія.
                errors.append(f"{i}: {e}")
                if i in previous:
                    rows.append((previous[i], set()))
    owner = {}
    for r, _ in rows:
        for f in r["folders"].split("|"):
            if f.lower() in owner:
                errors.append(f"тека {f} є і в {owner[f.lower()]}, і в {r['id']}")
            owner[f.lower()] = r["id"]
    lines = ["AMDIRADDONS\t1\t" + datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%MZ")]
    for r, deps in rows:
        r.setdefault("requires", "")
        if deps:
            r["requires"] = "|".join(sorted({owner[d] for d in deps if d in owner} - {r["id"]}))
        lines.append("\t".join(clean(r.get(k)) for k in FIELDS))
    with open(os.path.join(o.out, "index.tsv"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\nEND\n")
    for e in errors:
        print(f"::error::{e}" if os.environ.get("GITHUB_ACTIONS") else "ПОМИЛКА " + e)
    print(f"аддонів: {len(rows)}, нових пакетів: {sum(f.endswith('.zip') for f in os.listdir(o.out))}")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
