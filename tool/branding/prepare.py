# SPDX-License-Identifier: GPL-3.0-only
"""Exporta el árbol público a un destino nuevo. Solo sustituye imágenes conocidas."""
import argparse
from pathlib import Path
import shutil
import subprocess

root = Path(__file__).resolve().parents[2]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("destination", type=Path)
parser.add_argument("--official", type=Path, help="Directorio externo con imágenes por ruta relativa")
args = parser.parse_args()
dest = args.destination.resolve()
if root in dest.parents or dest == root or dest.exists():
    parser.error("El destino debe ser nuevo y externo al repositorio")
files = subprocess.check_output(["git", "ls-files", "-z"], cwd=root).decode().split("\0")
sources = {}
for name in filter(None, files):
    src = root / name
    if name.startswith(("private/", "assets/branding/originals/", ".vscode/", "official/")):
        continue
    if src.resolve() != src or not src.is_file():
        parser.error(f"Ruta ausente o enlazada: {name}")
    sources[name] = src
if args.official:
    base = args.official.resolve(strict=True)
    if base == root or root in base.parents:
        parser.error("Se requiere un directorio externo")
    from PIL import Image
    for name, src in sources.items():
        if src.suffix not in {".png", ".ico"} or name.startswith("distribution/"):
            continue
        other = base / name
        if other.resolve() != other or not other.is_file():
            parser.error(f"Falta una imagen externa válida: {name}")
        with Image.open(src) as expected, Image.open(other) as image:
            if image.size != expected.size or image.format != expected.format:
                parser.error(f"Imagen incompatible: {name}")
            image.verify()
        sources[name] = other
dest.mkdir(parents=True)
for name, src in sources.items():
    target = dest / name
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, target)
