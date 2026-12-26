#!/usr/bin/env python3
"""Create an isolated Flutter validation fixture from this skill (never modify an existing project)."""
import argparse
import json
from pathlib import Path
import platform
import plistlib
import re
import shutil
import subprocess
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
FLAVORS = ("sit", "uat", "preprod", "prod")
ANDROID_FLAVORS = ("sit", "uat", "preprod", "production")
PACKAGE = "skill_validation"
BASE_ID = "com.example.skillvalidation"
MARKER = ".skill-validation.json"

def manifest_for_fixture(path):
    snippet = (ROOT / "templates/pubspec_snippet.yaml").read_text()
    snippet = snippet.replace("dependencies:\n", "dependencies:\n  flutter:\n    sdk: flutter\n", 1)
    snippet = snippet.replace("dev_dependencies:\n", "dev_dependencies:\n  flutter_test:\n    sdk: flutter\n  flutter_lints: any\n", 1)
    path.write_text("name: skill_validation\ndescription: Isolated skill validation fixture\npublish_to: none\nversion: 0.1.0+1\n\n" + snippet)

def patch_local_notifications(original, kotlin):
    """Gradle setup of flutter_local_notifications 23: compileSdk 37 and desugaring."""
    original, count = re.subn(r"(?m)^(\s*compileSdk(?:Version)?\s*(?:=\s*)?)(?:flutter\.compileSdkVersion|\d+)\b",
                              lambda m: m.group(1) + "37", original)
    if count > 1:
        raise ValueError("Could not identify generated compileSdk")
    flag = "isCoreLibraryDesugaringEnabled = true" if kotlin else "coreLibraryDesugaringEnabled true"
    block = "" if count else "compileSdk = 37\n"
    options = re.search(r"(?m)^\s*compileOptions\s*\{", original)
    if options:
        original = original[:options.end()] + "\n" + flag + "\n" + original[options.end():]
    else:
        block += "compileOptions {\n" + flag + "\n}\n"
    offset = re.search(r"(?m)^\s*android\s*\{", original).end()
    original = original[:offset] + "\n" + block + original[offset:]
    library = "com.android.tools:desugar_jdk_libs:2.1.4"
    line = f'coreLibraryDesugaring("{library}")' if kotlin else f"coreLibraryDesugaring '{library}'"
    return original + "\ndependencies {\n    " + line + "\n}\n"

def patch_gradle_plugin(project):
    """The same package needs Android Gradle plugin 9.1.1 or later."""
    for path in (project / "android/settings.gradle.kts", project / "android/settings.gradle"):
        if path.is_file():
            def newer(m):
                version = tuple(int(n) for n in m.group(2).split("."))
                return m.group(1) + (m.group(2) if version >= (9, 1, 1) else "9.1.1")
            path.write_text(re.sub(r"""(com\.android\.application["']\)?\s+version\s+["'])(\d+\.\d+\.\d+)""", newer, path.read_text()))

def patch_app_delegate(project):
    path = project / "ios/Runner/AppDelegate.swift"
    source = path.read_text()
    line = "UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate"
    source, count = re.subn(r"(didFinishLaunchingWithOptions[^{]*\{\n)", lambda m: m.group(1) + "    " + line + "\n", source, count=1)
    if count != 1:
        raise ValueError("Unknown generated AppDelegate; review manually")
    path.write_text(source.replace("import UIKit\n", "import UIKit\nimport UserNotifications\n", 1))

def patch_android(project):
    app = project / "android/app"
    candidates = [p for p in (app / "build.gradle.kts", app / "build.gradle") if p.is_file()]
    if len(candidates) != 1:
        raise ValueError("Expected exactly one generated Android Gradle DSL")
    path = candidates[0]
    original = path.read_text()
    if re.search(r"\bproductFlavors\s*\{", original):
        raise ValueError("Unexpected flavors in fresh fixture")
    matches = list(re.finditer(r"(?m)^\s*android\s*\{", original))
    if len(matches) != 1:
        raise ValueError("Unknown generated Android Gradle structure")
    kotlin = path.suffix == ".kts"
    snippet = ROOT / "templates/native/android" / ("product-flavors.gradle.kts" if kotlin else "product-flavors.gradle")
    fragment = snippet.read_text().replace("__BASE_ID__", BASE_ID).replace("__APP_NAME__", "Skill Validation")
    offset = matches[0].end()
    original = original[:offset] + "\n" + fragment + "\n" + original[offset:]
    # Set a minimum of 24 for inherited secure storage; preserve higher values.
    def min_sdk(m):
        value = m.group(2)
        number = int(value) if value.isdigit() else 24
        return m.group(1) + str(max(number, 24))
    original, count = re.subn(r"(?m)^(\s*minSdk(?:Version)?\s*(?:=\s*)?)(flutter\.minSdkVersion|\d+)\b", min_sdk, original)
    if count != 1:
        raise ValueError("Could not identify generated minSdk")
    release_fragment = (ROOT / "templates/native/android" /
                        ("release-proguard.gradle.kts" if kotlin else "release-proguard.gradle")).read_text()
    if re.search(r"\b(?:proguardFiles|isMinifyEnabled|minifyEnabled|isShrinkResources|shrinkResources)\b", original):
        raise ValueError("Generated fixture has existing shrink settings; review manually before merging")
    release = list(re.finditer(r'(?m)^\s*(?:release|getByName\(["\']release["\']\))\s*\{', original))
    if len(release) == 1:
        offset = release[0].end()
        original = original[:offset] + "\n" + release_fragment + "\n" + original[offset:]
    elif not release and not re.search(r"\bbuildTypes\s*\{", original):
        offset = re.search(r"(?m)^\s*android\s*\{", original).end()
        block = "buildTypes {\nrelease {\n" + release_fragment + "\n}\n}\n"
        original = original[:offset] + "\n" + block + original[offset:]
    else:
        raise ValueError("Unknown generated release block; review manually")
    original = patch_local_notifications(original, kotlin)
    source_app = ROOT / "templates/native/android/app"
    for flavor in ANDROID_FLAVORS:
        destination = app / "src" / flavor
        if destination.exists():
            raise ValueError(f"Unexpected source set already exists: {destination}")
    rules = app / "proguard-rules.pro"
    if rules.exists():
        # Some Flutter versions already create a rules file. Keep its content.
        rules.write_text(rules.read_text() + "\n" + (source_app / "proguard-rules.pro").read_text())
    else:
        shutil.copyfile(source_app / "proguard-rules.pro", rules)
    for flavor in ANDROID_FLAVORS:
        source = source_app / "src" / flavor
        destination = app / "src" / flavor
        shutil.copytree(source, destination)
        strings = destination / "res/values/strings.xml"
        strings.write_text(strings.read_text().replace("__APP_NAME__", "Skill Validation"))
    shutil.copytree(source_app / "src/main/res", app / "src/main/res", dirs_exist_ok=True)
    path.write_text(original)
    patch_gradle_plugin(project)
    android = "http://schemas.android.com/apk/res/android"
    ET.register_namespace("android", android)
    manifest = app / "src/main/AndroidManifest.xml"
    tree = ET.parse(manifest)
    application = tree.getroot().find("application")
    if application is None:
        raise ValueError("Missing Android application")
    application.set(f"{{{android}}}label", "@string/app_name")
    application.set(f"{{{android}}}allowBackup", "false")
    tools = "http://schemas.android.com/tools"
    ET.register_namespace("tools", tools)
    for name in ("com.google.android.gms.permission.AD_ID", "android.permission.ACCESS_ADSERVICES_AD_ID",
                 "android.permission.ACCESS_ADSERVICES_ATTRIBUTION"):
        tree.getroot().insert(0, ET.Element("uses-permission", {f"{{{android}}}name": name, f"{{{tools}}}node": "remove"}))
    # Compile fixture intentionally has no Google services files; FCM auto-init is off.
    for name in ("firebase_messaging_auto_init_enabled", "firebase_crashlytics_collection_enabled",
                 "firebase_analytics_collection_enabled", "google_analytics_automatic_screen_reporting_enabled",
                 "google_analytics_adid_collection_enabled", "google_analytics_default_allow_ad_personalization_signals",
                 "firebase_performance_collection_enabled"):
        ET.SubElement(application, "meta-data", {f"{{{android}}}name": name, f"{{{android}}}value": "false"})
    messaging = "com.google.firebase.messaging.default_notification_"
    ET.SubElement(application, "meta-data", {f"{{{android}}}name": messaging + "channel_id",
                                              f"{{{android}}}value": "general_notifications"})
    ET.SubElement(application, "meta-data", {f"{{{android}}}name": messaging + "icon",
                                              f"{{{android}}}resource": "@drawable/ic_notification"})
    tree.write(manifest, encoding="utf-8", xml_declaration=True)

def prepare_ios_plists(project):
    # Clone the SDK-generated Info.plist so app-specific Flutter/scene/orientation
    # settings are retained, rather than replacing with an old static template.
    runner = project / "ios/Runner"
    original = runner / "Info.plist"
    original_info = plistlib.loads(original.read_bytes())
    if not isinstance(original_info, dict):
        raise ValueError("Expected dict in generated Runner/Info.plist")
    config = runner / "Config"
    template_config = ROOT / "templates/native/ios/Runner/Config"
    if config.exists() or any((runner / f"Info-{f}.plist").exists() for f in FLAVORS):
        raise ValueError("Unexpected existing iOS flavor plist paths")
    for flavor in FLAVORS:
        info = dict(original_info)
        info["CFBundleDisplayName"] = "$(APP_DISPLAY_NAME)"
        info["CFBundleIdentifier"] = "$(PRODUCT_BUNDLE_IDENTIFIER)"
        info["FirebaseMessagingAutoInitEnabled"] = False
        info["FirebaseCrashlyticsCollectionEnabled"] = False
        info["FIREBASE_ANALYTICS_COLLECTION_ENABLED"] = False
        info["FirebaseAutomaticScreenReportingEnabled"] = False
        info["GOOGLE_ANALYTICS_DEFAULT_ALLOW_AD_PERSONALIZATION_SIGNALS"] = False
        info["firebase_performance_collection_enabled"] = False
        with (runner / f"Info-{flavor}.plist").open("xb") as file:
            plistlib.dump(info, file, sort_keys=False)
    shutil.copytree(template_config, config)

def prepare_overlay(project):
    # Only invoked immediately after flutter create in a previously absent path.
    for folder in ("lib", "test"):
        shutil.copytree(ROOT / "templates" / folder, project / folder, dirs_exist_ok=True)
    stock_test = project / "test/widget_test.dart"
    if stock_test.is_file():
        stock_test.unlink()
    for test in (project / "test").glob("*.dart"):
        test.write_text(test.read_text().replace("package:your_app/", f"package:{PACKAGE}/"))
    manifest_for_fixture(project / "pubspec.yaml")
    for name in ("app_logo", "icons", "images", "svgs"):
        folder = project / "assets" / name
        folder.mkdir(parents=True, exist_ok=True)
        (folder / "fixture.txt").write_text("Empty validation asset directory placeholder.\n")
    # All build-time fixture hosts are reserved local addresses; never point at any real environment.
    for flavor in FLAVORS:
        path = project / "lib/core/configs" / f"{flavor}_config.json"
        data = json.loads(path.read_text())
        data.update(host="http://127.0.0.1:8765/", root_api="http://127.0.0.1:8765/api/",
                    fcm_enabled=False, crashlytics_enabled=False, analytics_enabled=False,
                    performance_enabled=False, firebase_project_id="", firebase_android_app_id="", firebase_ios_app_id="")
        path.write_text(json.dumps(data, indent=2) + "\n")

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("target", type=Path)
    p.add_argument("--platform", choices=("android", "ios", "both"), default="both" if platform.system()=="Darwin" else "android")
    p.add_argument("--apply", action="store_true", help="actually generate; dry run by default")
    a = p.parse_args()
    target = a.target.absolute()
    if target.exists() or target.is_symlink() or any(x.is_symlink() for x in target.parents):
        p.error("target must be nonexistent and must not traverse symlinks")
    platforms = ["android", "ios"] if a.platform == "both" else [a.platform]
    print(f"{'APPLY' if a.apply else 'DRY RUN'}: {target} ({', '.join(platforms)})")
    if not a.apply:
        return 0
    if not shutil.which("flutter"):
        p.error("Flutter SDK required")
    if "ios" in platforms and (platform.system() != "Darwin" or not shutil.which("ruby") or not shutil.which("xcodebuild")):
        p.error("iOS generation requires macOS, Xcode, Ruby and xcodeproj gem")
    if "ios" in platforms:
        subprocess.run(["ruby", "-e", "require 'xcodeproj'"], check=True)
    subprocess.run(["flutter", "create", "--no-pub", "--org", "com.example", "--project-name", PACKAGE,
                    "--platforms", ",".join(platforms), str(target)], check=True)
    prepare_overlay(target)
    if "android" in platforms:
        patch_android(target)
    if "ios" in platforms:
        prepare_ios_plists(target)
        patch_app_delegate(target)
        subprocess.run(["ruby", str(ROOT / "scripts/configure_fixture_ios.rb"), str(target)], check=True)
    (target / MARKER).write_text(json.dumps({"kind": "isolated-flutter-skill-validation", "platforms": platforms,
                                            "fcm_enabled": False}, indent=2) + "\n")
    print("Generated isolated fixture; now execute scripts/run_validation.py.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
