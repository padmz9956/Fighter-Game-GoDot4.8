#!/usr/bin/env python3
"""Build dist/NeonRivals_Godot48.zip (game files and docs, prefix NeonRivals/).

Run from anywhere: python3 tools/make_zip.py

Included: README.md, project.godot, icon.svg (+ .import), autoload/, scenes/,
scripts/, assets/, docs/ (the sprite build guide and the Volt design pack; its
.gdignore keeps Godot from importing them). Never included: .godot/, .git/,
.tools/, tools/, tests/, dist/, other dot-folders and dotfiles (docs/.gdignore
is the one hidden file kept). The zip holds the shipped game plus its docs; the
developer tools, tests and local raw art stay in the repository.
"""
import os
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'dist', 'NeonRivals_Godot48.zip')
TOP_FILES = ['README.md', 'project.godot', 'icon.svg', 'icon.svg.import']
DIRS = ['autoload', 'scenes', 'scripts', 'assets', 'docs']
SKIP_DIRS = {'.godot', '.git', '.tools', 'tools', 'tests', 'dist'}

files = []
for name in TOP_FILES:
    p = os.path.join(ROOT, name)
    if os.path.isfile(p):
        files.append(name)
for d in DIRS:
    base = os.path.join(ROOT, d)
    for dirpath, dirnames, filenames in os.walk(base):
        dirnames[:] = sorted(x for x in dirnames if x not in SKIP_DIRS and not x.startswith('.'))
        for fn in sorted(filenames):
            if fn == '.DS_Store' or fn.endswith('.tmp'):
                continue
            # docs/.gdignore ships so Godot skips docs/ on import; other dotfiles stay out.
            if fn.startswith('.') and fn != '.gdignore':
                continue
            full = os.path.join(dirpath, fn)
            files.append(os.path.relpath(full, ROOT).replace(os.sep, '/'))
files.sort()
os.makedirs(os.path.dirname(OUT), exist_ok=True)
with zipfile.ZipFile(OUT, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for rel in files:
        z.write(os.path.join(ROOT, rel), 'NeonRivals/' + rel)
print('wrote', OUT, len(files), 'files', os.path.getsize(OUT), 'bytes')
