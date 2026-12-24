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
    "VocalisFeatures": ["VocalisContracts", "VocalisDesignSystem", "VocalisConversation"],
    "VocalisPersistence": ["VocalisContracts"],
    "VocalisModelManager": ["VocalisContracts"],
    "VocalisSecurity": ["VocalisContracts"],
    "VocalisExportImport": ["VocalisContracts"],
    "VocalisAI": ["VocalisContracts"],
    "VocalisSpeech": ["VocalisContracts"],
    "VocalisTTS": ["VocalisContracts"],
    "VocalisTestSupport": ["VocalisContracts"],
    "VocalisConversation": ["VocalisContracts"],
}

for name, deps in expected.items():
    actual = dependency_of(name)
    if actual != deps:
        raise SystemExit(f"{name}: expected {deps}, got {actual}")

source_root = Path("ios/Packages/VocalisKit/Sources")

def imports(target):
    result = set()
    for path in (source_root / target).rglob("*.swift"):
        for raw in path.read_text().splitlines():
            line = raw.split("//", 1)[0]
            match = re.search(r"\bimport\s+(?:(?:public|internal|private|fileprivate|open|package)\s+)?(?:class|struct|enum|protocol|func|let|var|typealias|operator)?\s*([A-Za-z0-9_]+)", line)
            if match:
                result.add(match.group(1))
    return result

contracts_imports = imports("VocalisContracts")
if not contracts_imports.issubset({"Foundation", "Swift"}):
    raise SystemExit("VocalisContracts may import only Foundation/Swift/standard library")
if "VocalisContracts" in contracts_imports:
    raise SystemExit("VocalisContracts must not import itself")

design_imports = imports("VocalisDesignSystem")
if "VocalisContracts" not in design_imports:
    raise SystemExit("VocalisDesignSystem must import VocalisContracts")

features_imports = imports("VocalisFeatures")
if not features_imports.issuperset({"VocalisContracts", "VocalisDesignSystem"}):
    raise SystemExit("VocalisFeatures must import VocalisContracts and VocalisDesignSystem")
for prohibited in ["VocalisAI", "VocalisSpeech", "VocalisTTS", "VocalisPersistence", "VocalisModelManager", "VocalisSecurity", "VocalisExportImport", "MLX", "CoreML", "AVFoundation", "AVFAudio", "SwiftData"]:
    if prohibited in features_imports:
        raise SystemExit(f"VocalisFeatures must not import {prohibited}")

for service in ["VocalisPersistence", "VocalisModelManager", "VocalisSecurity", "VocalisExportImport", "VocalisAI", "VocalisSpeech", "VocalisTTS", "VocalisConversation"]:
    service_imports = imports(service)
    if "VocalisContracts" not in service_imports:
        raise SystemExit(f"{service} must import VocalisContracts")
    if "VocalisFeatures" in service_imports:
        raise SystemExit(f"{service} must not import VocalisFeatures")

# Features may import the session logic, so it must stay pure: no platform
# framework may reach a screen through it.
conversation_imports = imports("VocalisConversation")
if not conversation_imports.issubset({"VocalisContracts", "Foundation", "Observation", "Swift"}):
    raise SystemExit(
        "VocalisConversation may import only VocalisContracts, Foundation, Observation and Swift")

test_support_imports = imports("VocalisTestSupport")
if not test_support_imports.issubset({"VocalisContracts", "Foundation", "Swift", "os", "XCTest"}):
    raise SystemExit("VocalisTestSupport must depend on VocalisContracts only")
if "VocalisFeatures" in test_support_imports:
    raise SystemExit("VocalisTestSupport must not import VocalisFeatures")

print("dependency check passed")
PY
