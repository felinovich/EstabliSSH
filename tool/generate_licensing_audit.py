#!/usr/bin/env python3
"""Genera un inventario técnico de licencias para etapa 13.

Salidas:
- tool/licensing_audit.json
- THIRD_PARTY_NOTICES.md
"""

from __future__ import annotations

import json
import re
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PUB_LOCK = ROOT / "pubspec.lock"
import os
PUB_CACHE = Path(os.environ.get("PUB_CACHE", Path.home() / ".pub-cache")) / "hosted" / "pub.dev"
IOS_POD_LOCK = ROOT / "ios" / "Podfile.lock"
MACOS_POD_LOCK = ROOT / "macos" / "Podfile.lock"
IOS_SPM = ROOT / "ios" / "Runner.xcworkspace" / "xcshareddata" / "swiftpm" / "Package.resolved"
MACOS_SPM = ROOT / "macos" / "Runner.xcworkspace" / "xcshareddata" / "swiftpm" / "Package.resolved"
IOS_CHECKOUTS = ROOT / "build" / "ios" / "SourcePackages" / "checkouts"


def detect_license(text: str) -> str:
    normalized = " ".join(text.lower().split())
    if "the author disclaims copyright to this source code" in normalized:
        return "Public-Domain-like (SQLite blessing)"
    if "gnu lesser general public license" in normalized:
        if "version 3" in normalized:
            return "LGPL-3.0"
        if "version 2.1" in normalized:
            return "LGPL-2.1"
        return "LGPL"
    if "permission is hereby granted, free of charge, to any person obtaining a copy" in normalized:
        return "MIT"
    if "apache license" in normalized and "version 2.0" in normalized:
        return "Apache-2.0"
    if "mozilla public license" in normalized:
        return "MPL"
    if "redistribution and use in source and binary forms, with or without modification" in normalized:
        if "neither the name of" in normalized:
            return "BSD-3-Clause"
        return "BSD-2-Clause"
    if "eclipse public license" in normalized:
        return "EPL"
    return "UNKNOWN"


def parse_pubspec_lock() -> list[dict]:
    lines = PUB_LOCK.read_text().splitlines()
    packages: list[dict] = []
    idx = 0
    while idx < len(lines):
        match = re.match(r"^  ([a-zA-Z0-9_]+):\s*$", lines[idx])
        if not match:
            idx += 1
            continue
        name = match.group(1)
        dep = None
        source = None
        version = None
        j = idx + 1
        while j < len(lines):
            if re.match(r"^  [A-Za-z0-9_]+:\s*$", lines[j]) or lines[j].startswith("sdks:"):
                break
            if "dependency:" in lines[j]:
                dep = lines[j].split(":", 1)[1].strip().strip('"')
            if "source:" in lines[j]:
                source = lines[j].split(":", 1)[1].strip().strip('"')
            if re.match(r'^    version:\s*"?[^"]+"?$', lines[j]):
                version = lines[j].split(":", 1)[1].strip().strip('"')
            j += 1
        packages.append(
            {
                "name": name,
                "dependency": dep or "unknown",
                "source": source or "unknown",
                "version": version,
            }
        )
        idx = j
    return packages


def resolve_hosted_licenses(packages: list[dict]) -> None:
    for package in packages:
        if package["source"] != "hosted" or not package["version"]:
            package["license_detected"] = "UNKNOWN"
            package["license_file"] = None
            continue
        package_dir = PUB_CACHE / f"{package['name']}-{package['version']}"
        license_file = None
        for candidate in ("LICENSE", "LICENSE.md", "LICENSE.txt", "COPYING", "UNLICENSE"):
            path = package_dir / candidate
            if path.exists():
                license_file = path
                break
        package["license_file"] = str(license_file.relative_to(PUB_CACHE)) if license_file else None
        if not license_file:
            package["license_detected"] = "UNKNOWN"
            continue
        content = license_file.read_text(errors="ignore")[:20000]
        package["license_detected"] = detect_license(content)


def parse_podfile_lock(path: Path) -> list[dict]:
    if not path.exists():
        return []
    entries: list[dict] = []
    lines = path.read_text().splitlines()
    in_pods = False
    for line in lines:
        stripped = line.strip()
        if stripped == "PODS:":
            in_pods = True
            continue
        if in_pods and stripped == "DEPENDENCIES:":
            break
        if not in_pods:
            continue
        match = re.match(r"^  - ([A-Za-z0-9_./+\-]+) \(([^)]+)\)", line)
        if not match:
            continue
        entries.append(
            {
                "name": match.group(1),
                "version": match.group(2),
                "lockfile": str(path.relative_to(ROOT)),
            }
        )
    return entries


def parse_spm(path: Path) -> list[dict]:
    if not path.exists():
        return []
    data = json.loads(path.read_text())
    entries: list[dict] = []
    for pin in data.get("pins", []):
        state = pin.get("state", {})
        entries.append(
            {
                "identity": pin.get("identity"),
                "location": pin.get("location"),
                "version": state.get("version") or state.get("branch") or state.get("revision"),
                "revision": state.get("revision"),
                "file": str(path.relative_to(ROOT)),
            }
        )
    return entries


def resolve_native_licenses() -> list[dict]:
    mapping = {
        "csqlite": "CSQLite",
        "dkcamera": "DKCamera",
        "dkimagepickercontroller": "DKImagePickerController",
        "dkphotogallery": "DKPhotoGallery",
        "sdwebimage": "SDWebImage",
        "swiftygif": "SwiftyGif",
        "tocropviewcontroller": "TOCropViewController",
    }
    results: list[dict] = []
    for identity, folder_name in mapping.items():
        folder = IOS_CHECKOUTS / folder_name
        license_file = None
        detected = "UNKNOWN"
        if folder.exists():
            for candidate in ("LICENSE", "LICENSE.md", "LICENSE.txt", "COPYING"):
                path = folder / candidate
                if path.exists():
                    license_file = path
                    detected = detect_license(path.read_text(errors="ignore")[:20000])
                    break
        results.append(
            {
                "identity": identity,
                "license_detected": detected,
                "license_file": str(license_file.relative_to(ROOT)) if license_file else None,
            }
        )
    return results


def build_audit() -> dict:
    packages = parse_pubspec_lock()
    resolve_hosted_licenses(packages)
    hosted = [package for package in packages if package["source"] == "hosted"]
    direct_main = [package for package in hosted if package["dependency"] == "direct main"]
    direct_dev = [package for package in hosted if package["dependency"] == "direct dev"]
    transitive = [package for package in hosted if package["dependency"] == "transitive"]
    license_summary = Counter(package.get("license_detected", "UNKNOWN") for package in hosted)
    return {
        "generated_at_utc": datetime.now(timezone.utc).isoformat(),
        "total_packages": len(packages),
        "hosted_packages": len(hosted),
        "hosted_transitive_packages": len(transitive),
        "dependency_kind_summary": dict(Counter(package["dependency"] for package in packages)),
        "source_summary": dict(Counter(package["source"] for package in packages)),
        "detected_license_summary": dict(license_summary),
        "detected_unknown_count": license_summary.get("UNKNOWN", 0),
        "detected_known_count": len(hosted) - license_summary.get("UNKNOWN", 0),
        "direct_main": direct_main,
        "direct_dev": direct_dev,
        "packages": hosted,
        "pods": parse_podfile_lock(IOS_POD_LOCK) + parse_podfile_lock(MACOS_POD_LOCK),
        "spm": parse_spm(IOS_SPM) + parse_spm(MACOS_SPM),
        "native_license_audit": resolve_native_licenses(),
    }


def render_notices(audit: dict) -> str:
    lines: list[str] = []
    lines.append("# Avisos de terceros")
    lines.append("")
    lines.append("Este archivo se genera para trazabilidad técnica de etapa 13.")
    lines.append("")
    lines.append(f"- Generado: `{audit['generated_at_utc']}`")
    lines.append("- Licencia principal del código propio: `GPL-3.0-only`.")
    lines.append(f"- Paquetes hosted detectados: `{audit['hosted_packages']}`")
    lines.append(f"- Paquetes transitivos hosted: `{audit['hosted_transitive_packages']}`")
    lines.append("")
    lines.append("## Resumen de licencias detectadas (paquetes hosted)")
    lines.append("")
    lines.append("| Licencia detectada | Cantidad |")
    lines.append("|---|---:|")
    for license_name, count in sorted(audit["detected_license_summary"].items()):
        lines.append(f"| {license_name} | {count} |")
    lines.append("")
    lines.append("## Dependencias directas de ejecución")
    lines.append("")
    lines.append("| Componente | Versión | Licencia detectada | Tipo |")
    lines.append("|---|---|---|---|")
    for package in sorted(audit["direct_main"], key=lambda item: item["name"]):
        lines.append(
            f"| {package['name']} | {package['version']} | {package.get('license_detected', 'UNKNOWN')} | pub (direct main) |"
        )
    lines.append("")
    lines.append("## Dependencias directas de desarrollo")
    lines.append("")
    lines.append("| Componente | Versión | Licencia detectada | Tipo |")
    lines.append("|---|---|---|---|")
    for package in sorted(audit["direct_dev"], key=lambda item: item["name"]):
        lines.append(
            f"| {package['name']} | {package['version']} | {package.get('license_detected', 'UNKNOWN')} | pub (direct dev) |"
        )
    lines.append("")
    lines.append("## Dependencias nativas detectadas (iOS/macOS)")
    lines.append("")
    lines.append("| Componente | Licencia detectada | Evidencia |")
    lines.append("|---|---|---|")
    for native in audit["native_license_audit"]:
        evidence = native["license_file"] or "No detectada en este entorno"
        lines.append(f"| {native['identity']} | {native['license_detected']} | `{evidence}` |")
    lines.append("")
    lines.append("## Obligaciones generales a verificar antes de publicar")
    lines.append("")
    lines.append("- Conservar avisos de copyright y licencia de terceros.")
    lines.append("- Incluir textos legales requeridos por los componentes redistribuidos.")
    lines.append("- Confirmar compatibilidad de distribución en tiendas (especialmente iOS/macOS/Android).")
    lines.append("- Confirmar titularidad jurídica del proyecto y revisión legal final de redistribución por plataforma.")
    lines.append("- Verificar obligaciones específicas de dependencias LGPL de terceros (por ejemplo, yaru).")
    lines.append("")
    lines.append("## Limitaciones de esta auditoría")
    lines.append("")
    lines.append("- Detección basada en heurística local de textos de licencia.")
    lines.append("- El resultado **no sustituye** revisión jurídica formal.")
    lines.append("- Dependencias nativas se auditan con la evidencia disponible en este entorno.")
    lines.append("")
    lines.append("## Reproducción")
    lines.append("")
    lines.append("```bash")
    lines.append("python3 tool/generate_licensing_audit.py")
    lines.append("```")
    lines.append("")
    return "\n".join(lines)


def main() -> None:
    audit = build_audit()
    (ROOT / "tool" / "licensing_audit.json").write_text(json.dumps(audit, ensure_ascii=False, indent=2))
    (ROOT / "THIRD_PARTY_NOTICES.md").write_text(render_notices(audit))
    print("generated tool/licensing_audit.json")
    print("generated THIRD_PARTY_NOTICES.md")


if __name__ == "__main__":
    main()
