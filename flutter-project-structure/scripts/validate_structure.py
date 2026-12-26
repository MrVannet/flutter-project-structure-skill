#!/usr/bin/env python3
"""Read-only structural validation; never builds or calls services."""
import argparse
import json
import plistlib
import re
import xml.etree.ElementTree as ET
from pathlib import Path

FLAVORS = ("sit", "uat", "preprod", "prod")
ANDROID_FLAVORS = ("sit", "uat", "preprod", "production")
ROOT = Path(__file__).resolve().parents[1]
IOS_FIREBASE_NAMES = {"sit":"SIT", "uat":"UAT", "preprod":"PreProd", "prod":"PROD"}
def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--project", type=Path)
    args = p.parse_args()
    base = args.project.resolve() if args.project else ROOT / "templates"
    failed = False
    def check(condition, label):
        nonlocal failed
        print("PASS" if condition else "FAIL", label)
        failed |= not condition
    def text(path):
        return path.read_text(encoding="utf-8") if path.is_file() else ""
    def uses_firebase(config):
        return any(config.get(f"{name}_enabled") for name in ("fcm", "crashlytics", "analytics", "performance"))
    def firebase_file(rel):
        # Before v1.10 these folders were directly in core/; existing projects may keep them there.
        path = base / "lib/core/fcm_services" / rel
        return base / "lib/core" / rel if args.project and not path.is_file() else path
    check(base.is_dir(), "target exists")
    keys = None
    for flavor in FLAVORS:
        config = base / "lib/core/configs" / f"{flavor}_config.json"
        try:
            obj = json.loads(config.read_text())
            current = set(obj)
            if keys is None: keys = current
            check(current == keys and {"host","root_api","env_key","fcm_enabled","firebase_project_id",
                "firebase_android_app_id","firebase_ios_app_id"} <= current, f"{flavor} JSON keys")
            check(obj.get("env_key") in ({"production","prod"} if flavor == "prod" else {flavor}),
                  f"{flavor} environment mapping")
            check(isinstance(obj.get("fcm_enabled"),bool), f"{flavor} FCM flag")
            # Existing projects may not use these.
            for name in ("Crashlytics", "Analytics", "Performance"):
                key = f"{name.lower()}_enabled"
                if not args.project or key in obj:
                    check(isinstance(obj.get(key),bool), f"{flavor} {name} flag")
            if uses_firebase(obj):
                check(all(obj.get(k) for k in ("firebase_project_id","firebase_android_app_id",
                    "firebase_ios_app_id")), f"{flavor} Firebase identifiers supplied")
            else:
                print("SKIP Firebase registration disabled:", flavor)
        except (OSError, ValueError, TypeError):
            check(False, f"{flavor} JSON readable")
        source = text(base / "lib" / f"main_{flavor}.dart")
        check(f"Environment.{'production' if flavor == 'prod' else flavor}" in source and
              "mainCommon" in source, f"{flavor} entrypoint")
    check(firebase_file("fcm_config/fcm_service.dart").is_file(), "FCM service exists")
    if not args.project:  # existing projects may keep storage in shared/
        core = base / "lib/core"
        for name in ("secure_storage_service", "session_model", "shared_preference_service"):
            check((core / "storage" / f"{name}.dart").is_file(), f"core/storage/{name}.dart")
        def imports(folder, target):
            return any(re.search(r"import '[^']*\b" + target + r"/", text(f)) for f in folder.rglob("*.dart"))
        check(not imports(core, "shared"), "core does not import shared")
        check(not imports(core / "storage", "network"), "core/storage does not import core/network")
    for rel in ("lib/core/network/token/token_refresh_model.dart",
                "lib/core/network/token/token_refresh_service.dart",
                "test/token_refresh_test.dart"):
        check((base / rel).is_file(), f"Token refresh: {rel}")

    def android_sources(app, *, template):
        check((app / "proguard-rules.pro").is_file(), "Android proguard-rules.pro")
        check(not (app / "src/prod").exists(), "No stale Android prod source-set")
        for flavor in ANDROID_FLAVORS:
            source = app / "src" / flavor
            for rel in ("AndroidManifest.xml", "res/values/strings.xml"):
                try:
                    ET.parse(source / rel)
                    check(True, f"Android {flavor} {rel}")
                except (OSError, ET.ParseError):
                    check(False, f"Android {flavor} {rel}")
            if template:
                check((source / "google-services.json.example").is_file(),
                      f"Android {flavor} Firebase placeholder (not actual config)")
            else:
                config_key = "prod" if flavor == "production" else flavor
                try:
                    config = json.loads((base / f"lib/core/configs/{config_key}_config.json").read_text())
                    if uses_firebase(config):
                        google = json.loads((source / "google-services.json").read_text())
                        check(google.get("project_info",{}).get("project_id") == config.get("firebase_project_id"),
                              f"Android {flavor} Firebase project identity")
                        check(any(c.get("client_info",{}).get("mobilesdk_app_id") == config.get("firebase_android_app_id")
                                  for c in google.get("client",[])), f"Android {flavor} Firebase app identity")
                    else:
                        print("SKIP actual Firebase JSON (Firebase disabled):", flavor)
                except (OSError, ValueError, TypeError):
                    check(False, f"Android {flavor} actual Firebase JSON")
    def ios_plists(runner, *, template):
        for flavor, suffix in IOS_FIREBASE_NAMES.items():
            info_path = runner / f"Info-{flavor}.plist"
            try:
                info = plistlib.loads(info_path.read_bytes())
                check(isinstance(info, dict) and info.get("CFBundleIdentifier") == "$(PRODUCT_BUNDLE_IDENTIFIER)"
                      and info.get("CFBundleDisplayName") == "$(APP_DISPLAY_NAME)",
                      f"iOS {flavor} Info plist bundle/display mapping")
                check(info.get("FirebaseMessagingAutoInitEnabled") is False,
                      f"iOS {flavor} Firebase auto-init disabled")
            except (OSError, ValueError, plistlib.InvalidFileException):
                check(False, f"iOS {flavor} Info plist readable")
            actual = runner / "Config" / f"GoogleService-Info-{suffix}.plist"
            if template:
                try:
                    advertised = plistlib.loads(actual.with_suffix(".plist.example").read_bytes())
                    check(advertised.get("PLACEHOLDER_ONLY") is True and not actual.exists(),
                          f"iOS {flavor} Firebase placeholder (not real registration)")
                except (OSError, ValueError, plistlib.InvalidFileException):
                    check(False, f"iOS {flavor} Firebase placeholder")
            else:
                try:
                    config = json.loads((base / f"lib/core/configs/{flavor}_config.json").read_text())
                    if uses_firebase(config):
                        firebase = plistlib.loads(actual.read_bytes())
                        check(firebase.get("PROJECT_ID") == config.get("firebase_project_id"),
                              f"iOS {flavor} Firebase project identity")
                        check(firebase.get("GOOGLE_APP_ID") == config.get("firebase_ios_app_id"),
                              f"iOS {flavor} Firebase app identity")
                        check(bool(firebase.get("BUNDLE_ID")), f"iOS {flavor} bundle ID present (verify effective Xcode setting)")
                    else:
                        print("SKIP actual iOS Firebase plist (Firebase disabled):", flavor)
                except (OSError, ValueError, TypeError, plistlib.InvalidFileException):
                    check(False, f"iOS {flavor} actual Firebase plist")
    for feature in ("splash", "home"):
        prefix = base / "lib/features" / f"{feature}_screen"
        for rel in (f"view/{feature}_screen.dart",
                    f"viewmodel/{feature}_view_model_cubit.dart",
                    f"viewmodel/{feature}_view_model_state.dart"):
            check((prefix / rel).is_file(), f"{feature} feature: {rel}")
    # Existing projects may show notifications another way; check only this setup.
    local = text(firebase_file("fcm_config/local_notification_service.dart"))
    if not args.project:
        check(bool(local), "Local notification service exists")
        check((base / "test/notification_test.dart").is_file(), "Notification regression tests")
        for rel in ("model/push_message.dart", "repository/notification_repository.dart",
                    "viewmodel/notification_view_model_cubit.dart", "viewmodel/notification_view_model_state.dart"):
            check((base / "lib/features/notification" / rel).is_file(), f"notification feature: {rel}")
    if local:
        channel = re.search(r"channelId = '([^']+)'", local)
        native = base / ("android" if args.project else "native/android")
        if native.is_dir():
            manifest = text(native / ("app/src/main/AndroidManifest.xml" if args.project else "manifest-merge.xml"))
            check(bool(channel) and re.search(r'default_notification_channel_id"\s+android:value="' + channel.group(1) + '"', manifest)
                  is not None, "Notification channel matches the manifest")
            check("@drawable/ic_notification" in manifest
                  and (native / "app/src/main/res/drawable/ic_notification.xml").is_file(), "Notification icon")
        if args.project and native.is_dir():
            gradle = text(native / "app/build.gradle.kts") + text(native / "app/build.gradle")
            check("oreLibraryDesugaringEnabled" in gradle and "desugar_jdk_libs" in gradle, "Core library desugaring")
        if args.project and (base / "ios").is_dir():
            check("UNUserNotificationCenter.current().delegate" in text(base / "ios/Runner/AppDelegate.swift"),
                  "iOS notification delegate (lexical)")
    # Only for projects that use this Crashlytics setup.
    crash = text(firebase_file("crash_reporting/crash_reporting_service.dart"))
    if not args.project:
        check(bool(crash), "Crash reporting service exists")
        check((base / "test/crash_reporting_test.dart").is_file(), "Crash reporting regression tests")
        check((base / "native/ios/upload-crashlytics-symbols.sh").is_file(), "iOS symbol upload script")
    if crash:
        native = base / ("android" if args.project else "native/android")
        if native.is_dir():
            manifest = text(native / ("app/src/main/AndroidManifest.xml" if args.project else "manifest-merge.xml"))
            check(re.search(r'firebase_crashlytics_collection_enabled"\s+android:value="false"', manifest) is not None,
                  "Android crash reports off until enabled")
        if args.project and native.is_dir():
            gradle = text(native / "app/build.gradle.kts") + text(native / "app/build.gradle")
            # Without its plugin, Crashlytics stops the app at startup.
            check("com.google.gms.google-services" not in gradle or "com.google.firebase.crashlytics" in gradle,
                  "Crashlytics Gradle plugin")
        runner = base / ("ios/Runner" if args.project else "native/ios/Runner")
        if runner.is_dir():
            for flavor in FLAVORS:
                try:
                    info = plistlib.loads((runner / f"Info-{flavor}.plist").read_bytes())
                    check(info.get("FirebaseCrashlyticsCollectionEnabled") is False,
                          f"iOS {flavor} crash reports off until enabled")
                except (OSError, ValueError, plistlib.InvalidFileException):
                    check(False, f"iOS {flavor} Info plist readable for Crashlytics")
    # Only for projects that use this Analytics or Performance setup.
    network = text(base / "lib/core/network/app_services.dart")
    for name, android_keys, ios_keys in (
        ("analytics", ("firebase_analytics_collection_enabled", "google_analytics_automatic_screen_reporting_enabled"),
         ("FIREBASE_ANALYTICS_COLLECTION_ENABLED", "FirebaseAutomaticScreenReportingEnabled")),
        ("performance", ("firebase_performance_collection_enabled",), ("firebase_performance_collection_enabled",))):
        service = text(firebase_file(f"{name}/{name}_service.dart"))
        if not args.project:
            check(bool(service), f"{name} service exists")
            check((base / f"test/{name}_test.dart").is_file(), f"{name} regression tests")
        if not service:
            continue
        native = base / ("android" if args.project else "native/android")
        if native.is_dir():
            manifest = text(native / ("app/src/main/AndroidManifest.xml" if args.project else "manifest-merge.xml"))
            check(all(re.search(key + r'"\s+android:value="false"', manifest) for key in android_keys),
                  f"Android {name} off until enabled")
        runner = base / ("ios/Runner" if args.project else "native/ios/Runner")
        if runner.is_dir():
            for flavor in FLAVORS:
                try:
                    info = plistlib.loads((runner / f"Info-{flavor}.plist").read_bytes())
                    check(all(info.get(key) is False for key in ios_keys), f"iOS {flavor} {name} off until enabled")
                except (OSError, ValueError, plistlib.InvalidFileException):
                    check(False, f"iOS {flavor} Info plist readable for {name}")
        if name == "performance":
            check("PerformanceService.measure(" in network, "API requests are measured (lexical)")
    router = text(base / "lib/core/routes/config_router.dart")
    check(all(marker in router for marker in ("SplashScreen", "HomeScreen",
                                               "startupReady", "AppRoutes.splash")),
          "Splash and Home router wiring (lexical)")
    check((base / "test/startup_home_test.dart").is_file(), "Startup/Home regression tests")
    if not args.project:
        snippet = text(base / "pubspec_snippet.yaml")
        numbers = re.findall(r"(?m)^  (\w+): (?!any\b)\S", snippet.split("dependencies:", 1)[-1])
        check(set(numbers) <= {"uses"}, "Package list has no fixed versions")
        tested = json.loads(text(ROOT / "scripts/tested_versions.json") or "{}")
        named = set(re.findall(r"(?m)^  (\w+): any\b", snippet)) - {"intl", "flutter_secure_storage_platform_interface", "plugin_platform_interface"}
        check(named == set(tested) - {"_comment"}, "Tested version range for every package")
        packages = {m for folder in ("lib", "test") for f in (base / folder).rglob("*.dart")
                    for m in re.findall(r"import 'package:(\w+)/", text(f))} - {"flutter", "flutter_test", "your_app"}
        check(all(re.search(rf"(?m)^  {name}:", snippet) for name in packages), "Every imported package is listed")
        skill = text(ROOT / "SKILL.md")
        for link in re.findall(r"\]\((references/[^)]+)\)", skill):
            check((ROOT / link).is_file(), link)
        readme = text(base / "README.md")
        for flavor in FLAVORS:
            tail = f"-t lib/main_{flavor}.dart --dart-define-from-file=lib/core/configs/{flavor}_config.json"
            android = "production" if flavor == "prod" else flavor
            wanted = [f"flutter build apk --release --flavor {android} {tail}",
                      f"flutter build ios --release --flavor {flavor} {tail}"]
            if flavor != "prod":
                wanted.append(f"flutter run --flavor {flavor} {tail}")
            check(all(c in readme for c in wanted), f"{flavor} README run/build commands")
        for name in ("product-flavors.gradle", "product-flavors.gradle.kts"):
            body = text(base / "native/android" / name)
            check(all(re.search(r"\b" + flavor + r"\b", body) for flavor in ANDROID_FLAVORS), name)
        android_sources(base / "native/android/app", template=True)
        for name in ("release-proguard.gradle", "release-proguard.gradle.kts"):
            check("proguard-rules.pro" in text(base / "native/android" / name), name)
        ios_plists(base / "native/ios/Runner", template=True)
        for flavor in FLAVORS:
            cfg = text(base / "native/ios" / f"{flavor}.xcconfig")
            check(f"APP_ENVIRONMENT = {flavor}" in cfg, f"{flavor} iOS xcconfig snippet")
            check(f"INFOPLIST_FILE = Runner/Info-{flavor}.plist" in cfg, f"{flavor} iOS Info plist mapping")
            check(f"FIREBASE_PLIST_FILE = Runner/Config/GoogleService-Info-{IOS_FIREBASE_NAMES[flavor]}.plist" in cfg,
                  f"{flavor} iOS Firebase plist mapping")
    else:
        if (base / "android").is_dir():
            android = text(base / "android/app/build.gradle.kts") + text(base / "android/app/build.gradle")
            for flavor in ANDROID_FLAVORS:
                check(bool(re.search(r"\b" + flavor + r"\b", android)), f"{flavor} Gradle evidence")
            check("proguard-rules.pro" in android, "Android release rules wired")
            android_sources(base / "android/app", template=False)
        else:
            print("SKIP Android platform not present")
        if (base / "ios").is_dir():
            ios_plists(base / "ios/Runner", template=False)
            pbx = text(base / "ios/Runner.xcodeproj/project.pbxproj")
            for flavor in FLAVORS:
                check(f"Runner/Info-{flavor}.plist" in pbx, f"{flavor} Xcode Info plist setting evidence")
                check(f"Runner/Config/GoogleService-Info-{IOS_FIREBASE_NAMES[flavor]}.plist" in pbx,
                      f"{flavor} Xcode Firebase plist setting evidence")
                scheme = base / "ios/Runner.xcodeproj/xcshareddata/xcschemes" / f"{flavor}.xcscheme"
                check(scheme.is_file(), f"{flavor} shared iOS scheme")
        else:
            print("SKIP iOS platform not present")
        print("Native evidence is lexical only; verify effective build settings and actual Firebase registration manually.")
    print("NOT RUN: Flutter analysis/tests/builds or Firebase device tests")
    return int(failed)
if __name__ == "__main__":
    raise SystemExit(main())
