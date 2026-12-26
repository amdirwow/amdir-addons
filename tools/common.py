"""Спільне для build.py та import.py."""
import os, re

# Той самий список - у voice.dll (AddonPackage.cpp, ValidExtension). Решту гра не читає.
ALLOWED = set("lua xml toc xsd tga blp ttf otf wav mp3 ogg txt md m2 mdx skin anim".split())
SKIP_DIRS = {".git", ".github", ".svn", ".vscode", ".idea", "node_modules", "__pycache__"}


def usable(name):
    base = os.path.basename(name)
    if base.startswith("."):
        return False
    stem, ext = os.path.splitext(base)
    return ext[1:].lower() in ALLOWED if ext else bool(re.match(r"(?i)(license|copying|readme|authors|notice)", base))


def addon_files(root):
    """Файли теки аддона, які йдуть у пакет: (відносний шлях із '/', повний шлях)."""
    out = []
    for d, dirs, files in os.walk(root):
        dirs[:] = sorted(x for x in dirs if x not in SKIP_DIRS and not x.startswith("."))
        for f in sorted(files):
            if usable(f):
                p = os.path.join(d, f)
                out.append((os.path.relpath(p, root).replace(os.sep, "/"), p))
    return out


def find_toc(folder):
    """Головний .toc: назва мусить збігатися з назвою теки, інакше гра аддона не бачить."""
    name = os.path.basename(folder.rstrip("/")).lower() + ".toc"
    for f in os.listdir(folder):
        if f.lower() == name:
            return os.path.join(folder, f)
    return None


def toc_tags(path):
    tags = {}
    with open(path, encoding="utf-8-sig", errors="replace") as f:
        for line in f:
            m = re.match(r"##\s*([^:]+?)\s*:\s*(.*?)\s*$", line)
            if m:
                tags.setdefault(m[1].lower(), re.sub(r"\|c[0-9a-fA-F]{8}|\|r|\|T.*?\|t", "", m[2]).strip())
    return tags
