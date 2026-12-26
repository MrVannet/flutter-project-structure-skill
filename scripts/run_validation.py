#!/usr/bin/env python3
"""Run actual Flutter checks only on the generated, isolated fixture."""
import argparse, json, platform, shutil, subprocess, sys, datetime
from pathlib import Path
FLAVORS = ("sit", "uat", "preprod", "prod")
def now():
    return datetime.datetime.now(datetime.timezone.utc).isoformat()
def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("target", type=Path)
    p.add_argument("--mode", choices=("checks","android","ios","all"), default="all")
    a=p.parse_args()
    root=a.target.resolve()
    marker=root/".skill-validation.json"
    if not marker.is_file():
        p.error("refusing non-fixture project; generate a fresh validation project first")
    data=json.loads(marker.read_text())
    if data.get("kind") != "isolated-flutter-skill-validation" or data.get("fcm_enabled") is not False:
        p.error("invalid fixture marker")
    for flavor in FLAVORS:
        config=json.loads((root/f"lib/core/configs/{flavor}_config.json").read_text())
        if (any(config.get(f"{name}_enabled") is not False for name in ("fcm","crashlytics","analytics","performance"))
            or config.get("host")!="http://127.0.0.1:8765/"
            or config.get("root_api")!="http://127.0.0.1:8765/api/" or config.get("env_key") !=
            ("production" if flavor=="prod" else flavor)):
            p.error(f"unsafe or mismatched fixture config: {flavor}")
    test_config=json.loads((root/"test/test_config.json").read_text())
    if test_config != {"host":"http://127.0.0.1:8765/","root_api":"http://127.0.0.1:8765/api/","env_key":"sit"}:
        p.error("test config is not the expected loopback fixture")
    reports=root/"validation-results"
    reports.mkdir(exist_ok=True)
    results=[]
    def record(label, status, code=None, reason=None):
        results.append({"check":label,"status":status,"exit_code":code,"reason":reason,"finished_at":now()})
        (reports/"summary.json").write_text(json.dumps(results,indent=2)+"\n")
        print(f"{status}: {label}" + (f" ({reason})" if reason else ""),flush=True)
    def run(label, cmd):
        if not shutil.which(cmd[0]):
            record(label,"blocked",127,f"missing {cmd[0]}")
            return False
        print(f"RUN: {label}: {' '.join(cmd)}",flush=True)
        with (reports/(label+".log")).open("w",encoding="utf-8") as log:
            result=subprocess.run(cmd,cwd=root,stdout=log,stderr=subprocess.STDOUT,check=False)
        record(label,"passed" if result.returncode==0 else "failed",result.returncode)
        return result.returncode==0
    run("flutter-version",["flutter","--version"])
    run("flutter-doctor",["flutter","doctor","-v"])
    ready=run("pub-get",["flutter","pub","get"])
    checks=a.mode in ("checks","all")
    if checks:
        if ready:
            run("format",["dart","format","lib","test"]) # safe: generated fixture only
            run("analyze",["flutter","analyze"])
            local_tests=["test/app_test.dart","test/utils_test.dart","test/secure_storage_test.dart","test/flavor_config_test.dart","test/token_refresh_test.dart","test/startup_home_test.dart","test/notification_test.dart","test/crash_reporting_test.dart","test/analytics_test.dart","test/performance_test.dart"]
            run("local-tests",["flutter","test",*local_tests])
            run("flavor-guard-tests",["flutter","test","test/flavor_guard_test.dart","--dart-define-from-file=test/test_config.json"])
            run("network-fixture-tests",["flutter","test","test/network_test.dart","--dart-define-from-file=test/test_config.json"])
        else:
            for label in ("format","analyze","local-tests","flavor-guard-tests","network-fixture-tests"):
                record(label,"blocked",reason="pub get failed or unavailable")
    for native in ("android","ios"):
        if a.mode not in (native,"all"): continue
        for flavor in FLAVORS:
            native_flavor = "production" if native=="android" and flavor=="prod" else flavor
            label=f"{native}-{native_flavor}"
            if native not in data.get("platforms",[]):
                record(label,"blocked",reason=f"fixture does not have {native} platform")
                continue
            if native=="ios" and (platform.system()!="Darwin" or not shutil.which("xcodebuild")):
                record(label,"blocked",reason="macOS/Xcode required")
                continue
            if not ready:
                record(label,"blocked",reason="pub get failed or unavailable")
                continue
            cmd=["flutter","build","apk" if native=="android" else "ios","--debug","--flavor",native_flavor,
                 "-t",f"lib/main_{flavor}.dart",f"--dart-define-from-file=lib/core/configs/{flavor}_config.json"]
            if native=="ios": cmd.append("--no-codesign")
            run(label,cmd)
        if native=="android":
            if "android" not in data.get("platforms",[]) or not ready:
                record("android-production-r8-release","blocked",reason="Android fixture or dependency setup unavailable")
            else:
                run("android-production-r8-release",["flutter","build","apk","--release","--flavor","production",
                    "-t","lib/main_prod.dart","--dart-define-from-file=lib/core/configs/prod_config.json"])
    print(f"Report: {reports/'summary.json'}")
    print("Compile-only fixture: Firebase disabled, no app launched, no signing/deployment.")
    # Doctor can report unrelated IDE/web issues; keep report but gate requested checks.
    return int(any(r["status"]!="passed" for r in results if r["check"]!="flutter-doctor"))
if __name__=="__main__":
    sys.exit(main())
