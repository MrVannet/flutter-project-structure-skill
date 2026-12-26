import importlib.util
import json
import plistlib
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
import xml.etree.ElementTree as ET

ROOT=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("generator",ROOT/"scripts/create_validation_project.py")
generator=importlib.util.module_from_spec(spec)
spec.loader.exec_module(generator)

class AutomationTests(unittest.TestCase):
    def test_dry_run_and_overwrite_refusal(self):
        with tempfile.TemporaryDirectory() as tmp:
            # macOS reaches its temp folder through a symlink, which the generator refuses.
            target=Path(tmp).resolve()/"new_app"
            cmd=[sys.executable,str(ROOT/"scripts/create_validation_project.py"),str(target),"--platform","android"]
            self.assertEqual(subprocess.run(cmd,capture_output=True).returncode,0)
            self.assertFalse(target.exists())
            target.mkdir()
            self.assertNotEqual(subprocess.run(cmd,capture_output=True).returncode,0)
    def test_fixture_overlay_and_android_kotlin_and_groovy(self):
        for filename, min_line in [("build.gradle.kts","minSdk = flutter.minSdkVersion"),
                                  ("build.gradle","minSdkVersion flutter.minSdkVersion")]:
            with self.subTest(dsl=filename), tempfile.TemporaryDirectory() as tmp:
                root=Path(tmp)
                (root/"test").mkdir()
                (root/"test/widget_test.dart").write_text("stock")
                generator.prepare_overlay(root)
                self.assertFalse((root/"test/widget_test.dart").exists())
                self.assertIn("package:skill_validation/",(root/"test/flavor_guard_test.dart").read_text())
                for flavor in generator.FLAVORS:
                    c=json.loads((root/f"lib/core/configs/{flavor}_config.json").read_text())
                    self.assertFalse(c["fcm_enabled"])
                    for name in ("crashlytics","analytics","performance"):
                        self.assertIs(c[f"{name}_enabled"],False)
                    self.assertEqual(c["host"],"http://127.0.0.1:8765/")
                app=root/"android/app"
                (app/"src/main").mkdir(parents=True)
                (app/filename).write_text("android {\n    defaultConfig {\n        "+min_line+"\n    }\n}\n")
                manifest=app/"src/main/AndroidManifest.xml"
                manifest.write_text('<manifest xmlns:android="http://schemas.android.com/apk/res/android"><application android:label="Old" /></manifest>')
                generator.patch_android(root)
                content=(app/filename).read_text()
                for flavor in generator.ANDROID_FLAVORS:
                    self.assertIn(flavor,content)
                    source = app / "src" / flavor
                    self.assertTrue((source / "AndroidManifest.xml").is_file())
                    self.assertTrue((source / "res/values/strings.xml").is_file())
                    self.assertFalse((source / "google-services.json").exists())
                    self.assertTrue((source / "google-services.json.example").exists())
                self.assertFalse((app / "src/prod").exists())
                self.assertTrue((app / "proguard-rules.pro").is_file())
                self.assertIn("proguard-rules.pro", content)
                self.assertNotIn("__BASE_ID__",content)
                self.assertIn("24",content)
                self.assertIn("compileSdk = 37",content)
                self.assertIn("oreLibraryDesugaringEnabled",content)
                self.assertIn("desugar_jdk_libs",content)
                self.assertTrue((app/"src/main/res/drawable/ic_notification.xml").is_file())
                self.assertIn('default_notification_channel_id" android:value="general_notifications"',manifest.read_text())
                for name in ("crashlytics","analytics","performance"):
                    self.assertIn(f'firebase_{name}_collection_enabled" android:value="false"',manifest.read_text())
                self.assertIn('AD_ID" tools:node="remove"',manifest.read_text())
                self.assertEqual(ET.parse(manifest).getroot().find("application").get("{http://schemas.android.com/apk/res/android}allowBackup"),"false")
                with self.assertRaises(ValueError):
                    generator.patch_android(root)
    def test_gradle_plugin_is_raised_but_never_lowered(self):
        for before, after in (("9.1.0","9.1.1"),("9.2.0","9.2.0")):
            with self.subTest(version=before), tempfile.TemporaryDirectory() as tmp:
                path=Path(tmp)/"android/settings.gradle.kts";path.parent.mkdir()
                path.write_text(f'id("com.android.application") version "{before}" apply false\n')
                generator.patch_gradle_plugin(Path(tmp))
                self.assertIn(f'version "{after}"',path.read_text())
    def test_app_delegate_is_patched_or_refused(self):
        with tempfile.TemporaryDirectory() as tmp:
            path=Path(tmp)/"ios/Runner/AppDelegate.swift";path.parent.mkdir(parents=True)
            path.write_text("import UIKit\n  didFinishLaunchingWithOptions launchOptions: [K: Any]?\n  ) -> Bool {\n    return true\n")
            generator.patch_app_delegate(Path(tmp))
            self.assertIn("UNUserNotificationCenter.current().delegate",path.read_text())
            path.write_text("unknown")
            with self.assertRaises(ValueError):
                generator.patch_app_delegate(Path(tmp))
    def test_ios_plist_clone_preserves_generated_keys(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            runner=root/"ios/Runner";runner.mkdir(parents=True)
            original={"CFBundleIdentifier":"$(PRODUCT_BUNDLE_IDENTIFIER)",
                      "UIApplicationSceneManifest":{"test":True},
                      "NSCameraUsageDescription":"Existing camera reason"}
            (runner/"Info.plist").write_bytes(plistlib.dumps(original))
            generator.prepare_ios_plists(root)
            self.assertEqual(plistlib.loads((runner/"Info.plist").read_bytes()), original)
            for flavor,suffix in {"prod":"PROD","preprod":"PreProd","uat":"UAT","sit":"SIT"}.items():
                info=plistlib.loads((runner/f"Info-{flavor}.plist").read_bytes())
                self.assertEqual(info["UIApplicationSceneManifest"],original["UIApplicationSceneManifest"])
                self.assertEqual(info["NSCameraUsageDescription"],original["NSCameraUsageDescription"])
                self.assertEqual(info["CFBundleDisplayName"],"$(APP_DISPLAY_NAME)")
                self.assertFalse(info["FirebaseMessagingAutoInitEnabled"])
                for key in ("FirebaseCrashlyticsCollectionEnabled","FIREBASE_ANALYTICS_COLLECTION_ENABLED",
                            "firebase_performance_collection_enabled"):
                    self.assertIs(info[key],False)
                actual=runner/"Config"/f"GoogleService-Info-{suffix}.plist"
                self.assertFalse(actual.exists())
                self.assertTrue(plistlib.loads(actual.with_suffix(".plist.example").read_bytes())["PLACEHOLDER_ONLY"])
            with self.assertRaises(ValueError):
                generator.prepare_ios_plists(root)
    def test_ios_copy_script_rejects_wrong_path_and_missing_real_file(self):
        script=ROOT/"templates/native/ios/copy-firebase-plist.sh"
        with tempfile.TemporaryDirectory() as tmp:
            for flavor,suffix in {"prod":"PROD","preprod":"PreProd","uat":"UAT","sit":"SIT"}.items():
                env={**os.environ,"APP_ENVIRONMENT":flavor,"FIREBASE_PLIST_FILE":"wrong.plist",
                     "SRCROOT":tmp,"TARGET_BUILD_DIR":tmp,"UNLOCALIZED_RESOURCES_FOLDER_PATH":"app"}
                result=subprocess.run(["sh",str(script)],env=env,capture_output=True,text=True)
                self.assertNotEqual(result.returncode,0);self.assertIn("selection does not match",result.stderr)
                env["FIREBASE_PLIST_FILE"]=f"Runner/Config/GoogleService-Info-{suffix}.plist"
                result=subprocess.run(["sh",str(script)],env=env,capture_output=True,text=True)
                self.assertNotEqual(result.returncode,0);self.assertIn("Missing actual Firebase plist",result.stderr)
    def test_ios_symbol_upload_runs_only_for_release(self):
        script=ROOT/"templates/native/ios/upload-crashlytics-symbols.sh"
        with tempfile.TemporaryDirectory() as tmp:
            tool=Path(tmp)/"SourcePackages/checkouts/firebase-ios-sdk/Crashlytics/run"
            tool.parent.mkdir(parents=True);tool.write_text("echo uploaded\n")
            for build_dir in (tmp+"/Build/Products", tmp):
                for configuration, expected in (("Release-sit","uploaded\n"),("Debug-sit",""),("Profile-sit","")):
                    env={**os.environ,"CONFIGURATION":configuration,"BUILD_DIR":build_dir,"SRCROOT":tmp+"/ios"}
                    result=subprocess.run(["sh",str(script)],env=env,capture_output=True,text=True)
                    self.assertEqual((result.returncode,result.stdout),(0,expected))
            tool.unlink()
            env["CONFIGURATION"]="Release-sit"
            result=subprocess.run(["sh",str(script)],env=env,capture_output=True,text=True)
            self.assertEqual(result.returncode,0);self.assertIn("warning:",result.stdout)
    def test_validator_covers_crashlytics_without_requiring_it(self):
        cmd=[sys.executable,str(ROOT/"scripts/validate_structure.py"),"--project"]
        def failures(project):
            out=subprocess.run(cmd+[str(project)],capture_output=True,text=True).stdout
            return [line for line in out.splitlines() if line.startswith("FAIL") and "rash" in line]
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);generator.prepare_overlay(root)
            app=root/"android/app";(app/"src/main").mkdir(parents=True)
            (app/"build.gradle.kts").write_text('id("com.google.gms.google-services")\n')
            self.assertEqual(failures(root),["FAIL Android crash reports off until enabled","FAIL Crashlytics Gradle plugin"])
            # A project without Crashlytics is not failed for it.
            (root/"lib/core/fcm_services/crash_reporting/crash_reporting_service.dart").unlink()
            for flavor in generator.FLAVORS:
                file=root/f"lib/core/configs/{flavor}_config.json"
                data=json.loads(file.read_text());del data["crashlytics_enabled"];file.write_text(json.dumps(data))
            self.assertEqual(failures(root),[])
    def test_validator_covers_analytics_and_performance_without_requiring_them(self):
        cmd=[sys.executable,str(ROOT/"scripts/validate_structure.py"),"--project"]
        def failures(project):
            out=subprocess.run(cmd+[str(project)],capture_output=True,text=True).stdout
            return [line for line in out.splitlines() if line.startswith("FAIL") and
                    any(word in line.lower() for word in ("analytics","performance","measured"))]
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);generator.prepare_overlay(root)
            (root/"android/app/src/main").mkdir(parents=True)
            self.assertEqual(failures(root),["FAIL Android analytics off until enabled","FAIL Android performance off until enabled"])
            network=root/"lib/core/network/app_services.dart"
            network.write_text(network.read_text().replace("PerformanceService.measure(","send("))
            self.assertIn("FAIL API requests are measured (lexical)",failures(root))
            # A project without them is not failed for it.
            for name in ("analytics","performance"):
                (root/f"lib/core/fcm_services/{name}/{name}_service.dart").unlink()
            for flavor in generator.FLAVORS:
                file=root/f"lib/core/configs/{flavor}_config.json"
                data=json.loads(file.read_text());del data["analytics_enabled"],data["performance_enabled"];file.write_text(json.dumps(data))
            self.assertEqual(failures(root),[])
    def test_validator_accepts_the_folders_used_before_fcm_services(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);generator.prepare_overlay(root)
            core=root/"lib/core"
            def results():
                out=subprocess.run([sys.executable,str(ROOT/"scripts/validate_structure.py"),"--project",tmp],
                                   capture_output=True,text=True).stdout
                self.assertIn("PASS FCM service exists",out);self.assertIn("API requests are measured",out)
                return out
            before=results()
            for folder in list((core/"fcm_services").iterdir()): folder.rename(core/folder.name)
            (core/"fcm_services").rmdir()
            self.assertEqual(results(),before)
    def plan(self, pubspec, lock="", code="", dart="3.13.4", extra=()):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);(root/"lib").mkdir()
            (root/"pubspec.yaml").write_text(pubspec);(root/"lib/a.dart").write_text(code)
            if lock: (root/"pubspec.lock").write_text(lock)
            before={f:f.read_bytes() for f in root.rglob("*") if f.is_file()}
            result=subprocess.run([sys.executable,str(ROOT/"scripts/plan_dependencies.py"),"--project",tmp,
                                   "--dart-version",dart,*extra],capture_output=True,text=True)
            self.assertEqual(before,{f:f.read_bytes() for f in root.rglob("*") if f.is_file()})
            return result.returncode,result.stdout
    def test_dependency_plan_adds_only_missing_packages(self):
        pubspec="name: app\nenvironment:\n  sdk: ^3.12.0\ndependencies:\n  flutter:\n    sdk: flutter\n  dio: ^5.9.2 # http\n"
        lock='packages:\n  dio:\n    dependency: "direct main"\n    description:\n      name: dio\n    source: hosted\n    version: "5.11.1"\n'
        code="import 'package:dio/dio.dart';\nimport 'package:app/b.dart';\nimport 'package:intl/intl.dart';\nimport 'package:flutter/material.dart';\nimport 'package:flutter_localizations/flutter_localizations.dart';\n"
        status,out=self.plan(pubspec,lock,code,extra=("--packages","go_router"))
        self.assertEqual(status,0,out)
        self.assertIn("KEEP  dio 5.11.1",out)
        self.assertIn("flutter pub add 'flutter_localizations@{sdk: flutter}' go_router intl@any",out)
        self.assertNotIn("dio@",out);self.assertNotIn("app",out.split("pub add")[1])
        status,out=self.plan(pubspec,lock,"import 'package:dio/dio.dart';")
        self.assertEqual(status,0);self.assertIn("Nothing to add.",out)
        newest=json.loads((ROOT/"scripts/tested_versions.json").read_text())["go_router"][1]
        status,out=self.plan(pubspec,lock,extra=("--tested","--packages","go_router"))
        self.assertIn(f"flutter pub add 'go_router@^{newest}'",out)
    def test_dependency_plan_asks_about_other_majors_and_old_sdk(self):
        base="name: app\nenvironment:\n  sdk: ^3.12.0\ndependencies:\n"
        code="import 'package:go_router/go_router.dart';"
        for line,expected in (("go_router: ^99.0.0","newer major"),("go_router: ^14.0.0","older major"),
                              ("go_router: ^17.0.0","older than the tested"),("go_router: any","no version limit")):
            with self.subTest(line=line):
                status,out=self.plan(base+"  "+line+"\n",code=code)
                self.assertEqual(status,1);self.assertIn(expected,out);self.assertIn("Nothing to add.",out)
        status,out=self.plan(base+"  go_router:\n    git:\n      url: https://example.com/x.git\n",code=code)
        self.assertEqual(status,0);self.assertIn("KEEP  go_router: git:",out)
        status,out=self.plan(base.replace("3.12","3.8"),code=code,dart="3.8.1")
        self.assertEqual(status,1);self.assertIn("ask whether to upgrade Flutter",out);self.assertNotIn("pub add",out)
    def test_runner_rejects_non_fixture_and_unsafe_config(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            cmd=[sys.executable,str(ROOT/"scripts/run_validation.py"),str(root),"--mode","checks"]
            self.assertNotEqual(subprocess.run(cmd,capture_output=True).returncode,0)
            generator.prepare_overlay(root)
            (root/generator.MARKER).write_text(json.dumps({"kind":"isolated-flutter-skill-validation","platforms":["android"],"fcm_enabled":False}))
            file=root/"lib/core/configs/prod_config.json"
            data=json.loads(file.read_text());data["host"]="https://example.invalid";file.write_text(json.dumps(data))
            result=subprocess.run(cmd,capture_output=True,text=True)
            self.assertNotEqual(result.returncode,0)
            self.assertIn("unsafe or mismatched",result.stderr)
    def test_runner_android_production_and_release_command_mapping(self):
        spec=importlib.util.spec_from_file_location("runner",ROOT/"scripts/run_validation.py")
        runner=importlib.util.module_from_spec(spec);spec.loader.exec_module(runner)
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);generator.prepare_overlay(root)
            (root/generator.MARKER).write_text(json.dumps({"kind":"isolated-flutter-skill-validation","platforms":["android"],"fcm_enabled":False}))
            issued=[]
            def fake_run(command, **kwargs):
                issued.append(command)
                return subprocess.CompletedProcess(command,0)
            with patch.object(sys,"argv",["run_validation.py",str(root),"--mode","android"]), patch.object(runner.shutil,"which",return_value="/fake/flutter"), patch.object(runner.subprocess,"run",side_effect=fake_run):
                self.assertEqual(runner.main(),0)
            builds=[cmd for cmd in issued if cmd[:3]==["flutter","build","apk"]]
            self.assertEqual([cmd[cmd.index("--flavor")+1] for cmd in builds],["sit","uat","preprod","production","production"])
            self.assertIn("--release",builds[-1])
            self.assertIn("lib/main_prod.dart",builds[-1])
    def test_runner_reports_unavailable_tooling_as_blocked(self):
        spec=importlib.util.spec_from_file_location("runner",ROOT/"scripts/run_validation.py")
        runner=importlib.util.module_from_spec(spec);spec.loader.exec_module(runner)
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            generator.prepare_overlay(root)
            (root/generator.MARKER).write_text(json.dumps({"kind":"isolated-flutter-skill-validation","platforms":["android"],"fcm_enabled":False}))
            with patch.object(sys,"argv",["run_validation.py",str(root),"--mode","checks"]), patch.object(runner.shutil,"which",return_value=None):
                self.assertNotEqual(runner.main(),0)
            report=json.loads((root/"validation-results/summary.json").read_text())
            self.assertTrue(all(check["status"]=="blocked" for check in report))
if __name__=="__main__":
    unittest.main()
