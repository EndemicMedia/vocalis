#!/usr/bin/env bash
# Enforce the VocalisKit dependency rules from 13-repo-and-toolchain.md.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

python3 - <<'PY'
import re
from pathlib import Path

manifest = Path("ios/Packages/VocalisKit/Package.swift").read_text()

def dependency_of(name):
    match = re.search(rf'\("{name}", \[([^\]]*)\]\)', manifest)
    if not match:
        raise SystemExit(f"missing target {name} in Package.swift")
    return [item.strip().strip('"') for item in match.group(1).split(",") if item.strip()]

expected = {
    "VocalisContracts": [],
    "VocalisDesignSystem": ["VocalisContracts"],
    "VocalisFeatures": ["VocalisContracts", "VocalisDesignSystem"],
    "VocalisPersistence": ["VocalisContracts"],
    "VocalisModelManager": ["VocalisContracts"],
    "VocalisSecurity": ["VocalisContracts"],
    "VocalisExportImport": ["VocalisContracts"],
    "VocalisAI": ["VocalisContracts"],
    "VocalisSpeech": ["VocalisContracts"],
    "VocalisTTS": ["VocalisContracts"],
    "VocalisTestSupport": ["VocalisContracts"],
}

for name, deps in expected.items():
    actual = dependency_of(name)
    if actual != deps:
        raise SystemExit(f"{name}: expected {deps}, got {actual}")

source_root = Path("ios/Packages/VocalisKit/Sources")

def imports(target):
    result = set()
    for path in (source_root / target).rglob("*.swift"):
        for line in path.read_text().splitlines():
            match = re.match(r"\s*import\s+([A-Za-z0-9_]+)", line)
            if match:
                result.add(match.group(1))
    return result

if imports("VocalisContracts") & {"VocalisContracts", "VocalisDesignSystem", "VocalisFeatures"}:
    raise SystemExit("VocalisContracts must not import sibling modules")
if not imports("VocalisDesignSystem").issuperset({"VocalisContracts"}):
    raise SystemExit("VocalisDesignSystem must import VocalisContracts")
if not imports("VocalisFeatures").issuperset({"VocalisContracts", "VocalisDesignSystem"}):
    raise SystemExit("VocalisFeatures must import VocalisContracts and VocalisDesignSystem")
for service in ["VocalisPersistence", "VocalisModelManager", "VocalisSecurity", "VocalisExportImport", "VocalisAI", "VocalisSpeech", "VocalisTTS"]:
    if not imports(service).issuperset({"VocalisContracts"}):
        raise SystemExit(f"{service} must import VocalisContracts")
    if "VocalisFeatures" in imports(service):
        raise SystemExit(f"{service} must not import VocalisFeatures")
if "VocalisFeatures" in imports("VocalisTestSupport"):
    raise SystemExit("VocalisTestSupport must not import VocalisFeatures")

print("dependency check passed")
PY
