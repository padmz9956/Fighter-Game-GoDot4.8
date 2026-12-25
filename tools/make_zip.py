#!/usr/bin/env python3
"""Build dist/NeonRivals_Godot48.zip (game files only, prefix NeonRivals/).

Run from anywhere: python3 tools/make_zip.py

Included: README.md, project.godot, icon.svg (+ .import), autoload/, scenes/,
scripts/, assets/. Never included: .godot/, .git/, .tools/, tools/, tests/,
docs/, dist/ and other dot-folders. The zip holds the shipped game only; the
developer tools and raw art stay in the repository.
"""
import os
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'dist', 'NeonRivals_Godot48.zip')
TOP_FILES = ['README.md', 'project.godot', 'icon.svg', 'icon.svg.import']
DIRS = ['autoload', 'scenes', 'scripts', 'assets']
SKIP_DIRS = {'.godot', '.git', '.tools', 'tools', 'tests', 'dist', 'docs'}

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
            full = os.path.join(dirpath, fn)
            files.append(os.path.relpath(full, ROOT).replace(os.sep, '/'))
files.sort()
os.makedirs(os.path.dirname(OUT), exist_ok=True)
with zipfile.ZipFile(OUT, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for rel in files:
        z.write(os.path.join(ROOT, rel), 'NeonRivals/' + rel)
print('wrote', OUT, len(files), 'files', os.path.getsize(OUT), 'bytes')
