#!/usr/bin/env python3
"""Plan package versions for a project. Read-only: prints a command, never changes files.

Packages the project already has are kept. For missing ones the command has no
version numbers, so pub chooses the newest release that fits the project's
Flutter version and other packages, and writes it to pubspec.yaml. Run this
script again afterwards: it reports versions outside scripts/tested_versions.json.
Exit code 1 means something needs a decision first.
"""
import argparse
import json
from pathlib import Path
import re
import shlex
import subprocess

ROOT = Path(__file__).resolve().parents[1]
SNIPPET = ROOT / "templates/pubspec_snippet.yaml"
TESTED = ROOT / "scripts/tested_versions.json"
SDK_PACKAGES = {"flutter", "flutter_test", "flutter_driver", "integration_test", "flutter_web_plugins"}

def version(value):
    match = re.search(r"\d+\.\d+(?:\.\d+)?", value or "")
    return tuple(int(n) for n in (match.group() + ".0").split(".")[:3]) if match else None

def show(value):
    return ".".join(map(str, value))

def breaking(value):
    """The part of a version a caret constraint keeps fixed."""
    return value[:1] if value[0] else value[:2]

def section(text, name):
    """Direct entries of a top-level YAML section: {package: constraint or source}."""
    result, inside, current = {}, False, None
    for line in text.splitlines():
        line = re.sub(r"(^|\s)#.*$", "", line).rstrip()
        if not line:
            continue
        if not line[0].isspace():
            inside, current = line == name + ":", None
            continue
        if not inside:
            continue
        entry = re.match(r"^  ([\w]+):\s*(.*)$", line)
        if entry:
            current = entry.group(1)
            result[current] = entry.group(2).strip("'\"")
        elif current:
            result[current] = (result[current] + " " + line.strip()).strip()
    return result

def locked(path):
    if not path.is_file():
        return {}
    return dict(re.findall(r'(?m)^  (\w+):\n(?:    .*\n)*?    version: "([^"]+)"', path.read_text(encoding="utf-8")))

def imported(folder):
    found = set()
    for file in folder.rglob("*.dart") if folder.is_dir() else ():
        found |= set(re.findall(r"""(?m)^\s*(?:import|export)\s+['"]package:(\w+)/""", file.read_text(encoding="utf-8")))
    return found

def dart_version(flutter):
    try:
        out = subprocess.run([*shlex.split(flutter), "--version", "--machine"], capture_output=True, text=True, check=True).stdout
        return version(json.loads(out[out.index("{"):])["dartSdkVersion"])
    except (OSError, ValueError, KeyError, subprocess.CalledProcessError):
        return None

def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--project", type=Path, required=True)
    p.add_argument("--packages", nargs="*", default=[], help="packages to plan before their code is copied")
    p.add_argument("--tested", action="store_true", help="fallback: limit the added packages to the newest tested version line")
    p.add_argument("--flutter", default="flutter", help='Flutter command of the project, for example "fvm flutter"')
    p.add_argument("--dart-version", help="use this Dart version instead of asking Flutter")
    a = p.parse_args()
    pubspec = a.project / "pubspec.yaml"
    if not pubspec.is_file():
        p.error("pubspec.yaml not found")
    text = pubspec.read_text(encoding="utf-8")
    snippet = SNIPPET.read_text(encoding="utf-8")
    listed = {**section(snippet, "dependencies"), **section(snippet, "dev_dependencies")}
    tested = json.loads(TESTED.read_text(encoding="utf-8"))
    unknown = sorted(set(a.packages) - set(listed))
    if unknown:
        p.error("not used by the templates: " + ", ".join(unknown))
    declared = {**section(text, "dev_dependencies"), **section(text, "dependencies")}
    overridden = section(text, "dependency_overrides")
    versions = locked(a.project / "pubspec.lock")
    own = re.search(r"(?m)^name:\s*(\w+)", text)
    in_lib = imported(a.project / "lib")
    used = in_lib | imported(a.project / "test") | set(a.packages)
    used -= SDK_PACKAGES | ({own.group(1)} if own else set())
    attention = False
    def report(status, message):
        nonlocal attention
        attention |= status == "CHECK"
        print(f"{status:<6}{message}")

    floor = version(section(snippet, "environment")["sdk"])
    sdk = version(a.dart_version) if a.dart_version else dart_version(a.flutter)
    if (a.project / ".fvmrc").is_file() and "fvm" not in a.flutter:
        report("CHECK", 'project uses FVM: run again with --flutter "fvm flutter"')
    old_sdk = sdk is not None and sdk < floor
    if sdk is None:
        report("CHECK", "Dart version unknown: Flutter did not answer")
    elif old_sdk:
        report("CHECK", f"Dart {show(sdk)} is older than {show(floor)}, which the full templates need: "
                        "ask whether to upgrade Flutter or leave features out")
    else:
        report("OK", f"Dart {show(sdk)} (the full templates need {show(floor)})")
    constraint = version(section(text, "environment").get("sdk"))
    if constraint and constraint < floor:
        report("CHECK", f"environment sdk starts at {show(constraint)}: raise it to ^{show(floor)} only with the user's agreement")

    add = []
    for name in sorted(used):
        if name not in declared:
            if name not in listed:
                report("CHECK", f"{name}: imported but not declared, and not used by the templates")
                continue
            if listed[name].startswith("sdk:"):
                target = "@{sdk: flutter}"
            elif name not in tested:
                target = "@any"  # follows another package
            else:
                target = "@^" + tested[name][1] if a.tested else ""
            dev = name in section(snippet, "dev_dependencies") and name not in in_lib
            add.append(("dev:" if dev else "") + name + target)
            report("ADD", name)
            continue
        if name not in listed:
            continue
        have = declared[name]
        oldest, newest = map(version, tested.get(name, (None, None)))
        if name in overridden:
            report("CHECK", f"{name}: has a dependency override; keep it and test")
        elif re.search(r"\b(?:sdk|git|path|hosted):", have):
            report("KEEP", f"{name}: {have}")
        elif oldest is None:
            report("KEEP", f"{name} {have or 'any'}")
        else:
            now = version(versions.get(name)) or version(have)
            if now is None:
                report("CHECK", f"{name}: no version limit and no lock file; run flutter pub get first")
            elif breaking(now) > breaking(newest):
                report("CHECK", f"{name} {show(now)}: newer major than the tested {show(newest)}; run analysis and tests before relying on it")
            elif breaking(now) < breaking(oldest):
                report("CHECK", f"{name} {show(now)}: keep; older major than the tested {show(oldest)}, adapt the code or ask to upgrade")
            elif now < oldest:
                report("CHECK", f"{name} {show(now)}: keep; older than the tested {show(oldest)}, ask before upgrading")
            elif have in ("", "any"):
                report("CHECK", f"{name} {show(now)}: has no version limit; suggest ^{show(now)}")
            else:
                report("KEEP", f"{name} {show(now)}")
    if add and not old_sdk:
        # One command, so pub resolves all of them together.
        print("\nRun in the project, after a look at the list above:")
        print(f"{a.flutter} pub add " + " ".join(shlex.quote(item) for item in add))
    elif add:
        print("\nNo command: decide about the Dart version first.")
    else:
        print("\nNothing to add.")
    return int(attention)

if __name__ == "__main__":
    raise SystemExit(main())
