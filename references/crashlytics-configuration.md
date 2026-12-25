# Crashlytics configuration

Firebase Crashlytics reports crashes and uncaught errors from users' devices. It has its own setting, `crashlytics_enabled`, and works with FCM on or off. It is off in every flavor until the real Firebase registration is supplied. Start with one non-production flavor.

## How it works
- `CrashReportingService.initialize()` runs in mainCommon right after ConfigReader, so later startup errors are caught too. It does nothing when the setting is false.
- `FirebaseSetup.ensureInitialized()` starts Firebase once for both Crashlytics and FCM, and stops startup when the project or app ID does not match the flavor.
- Only release builds report. Debug and profile builds turn collection off again, because the device remembers the last value.
- Uncaught framework and async errors are sent as fatal. Flutter usually keeps running after one, so the app may not close.
- Errors the code handles, such as a `Failure` result, are not sent. Record one on purpose only when asked.
- Privacy: `describe()` removes URLs and response content from `DioException` and `FormatException`. Other messages are sent as they are. Never put tokens, passwords, payloads or personal data in exceptions, logs, custom keys or the user identifier. Remind the user to cover crash data in the privacy policy and store forms.

## Android
1. Real `google-services.json` per flavor, as in android-flavors.md.
2. Add the Gradle plugin after Google Services. Check the current version against the project's Android Gradle plugin; 3.0.8 works with 9.1.1.

```kotlin
// android/settings.gradle.kts
id("com.google.firebase.crashlytics") version "3.0.8" apply false

// android/app/build.gradle.kts
import com.google.firebase.crashlytics.buildtools.gradle.CrashlyticsExtension

plugins {
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
}
```

   Never apply Google Services without it while `firebase_crashlytics` is a dependency: Firebase starts by itself on Android, and Crashlytics then stops the app in **every** flavor because its build ID is missing.
3. Merge `firebase_crashlytics_collection_enabled = false` from `manifest-merge.xml`. It keeps the flavors that have Crashlytics off from reporting.
4. In each product flavor, upload the R8 mapping only where the setting is true:

```kotlin
configure<CrashlyticsExtension> { mappingFileUploadEnabled = true } // false for the others
```

   Groovy: `firebaseCrashlytics { mappingFileUploadEnabled true }`.

## iOS
1. Real `GoogleService-Info-<FLAVOR>.plist` in Runner/Config, as in ios-flavors.md. The copy phase must also run when only Crashlytics is on.
2. Set `FirebaseCrashlyticsCollectionEnabled` to false in **every** Info-<flavor>.plist, not only in Info.plist.
3. Set `CRASHLYTICS_ENABLED = YES` for the flavor's Debug, Profile and Release configurations.
4. Copy `templates/native/ios/upload-crashlytics-symbols.sh` to ios/scripts/ and add a Run Script phase as the **last** build phase, with "Based on dependency analysis" off:

```sh
if [ "${CRASHLYTICS_ENABLED:-NO}" = "YES" ]; then
  /bin/sh "$SRCROOT/scripts/upload-crashlytics-symbols.sh"
fi
```

   Input files:

```text
${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}/Contents/Resources/DWARF/${TARGET_NAME}
$(TARGET_BUILD_DIR)/$(INFOPLIST_PATH)
```

   Release configurations need `DEBUG_INFORMATION_FORMAT = dwarf-with-dsym`. The script finds the upload tool in Swift Package Manager builds. With CocoaPods, call `"${PODS_ROOT}/FirebaseCrashlytics/run"` instead.

Release builds of an enabled flavor upload symbol files to Firebase. Tell the user before the first one. With `--obfuscate`, the Dart symbols must also be uploaded with `firebase crashlytics:symbols:upload`.

## Test
- `flutter test test/crash_reporting_test.dart` needs no Firebase.
- Build one enabled and one disabled flavor in release, open both on a device or emulator and read the log: `adb shell setprop log.tag.FirebaseCrashlytics DEBUG`. Expect "ENABLED by API" for the first, and only "DISABLED by … manifest flag" for the second.
- A test crash creates a real issue in the Firebase console. Send one only with the user's approval, from a non-production flavor, using a temporary entrypoint that throws after startup. Delete that file afterwards. When several devices are connected, select one with `adb -s`.
- If the report does not arrive, open the app again with internet on. The console can take a few minutes.

Official references:
- https://firebase.google.com/docs/crashlytics/flutter/get-started
- https://firebase.google.com/docs/crashlytics/flutter/customize-crash-reports
