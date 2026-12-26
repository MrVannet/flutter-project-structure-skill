# iOS flavor configuration

## Requested target layout

```text
ios/Runner/
├── Assets.xcassets/
├── Base.lproj/
├── Config/
│   ├── GoogleService-Info-PROD.plist
│   ├── GoogleService-Info-PreProd.plist
│   ├── GoogleService-Info-UAT.plist
│   └── GoogleService-Info-SIT.plist
├── AppDelegate.swift
├── Info.plist
├── Info-prod.plist
├── Info-preprod.plist
├── Info-uat.plist
└── Info-sit.plist
```

| Scheme | Runner Info file | Runner/Config Firebase file |
|---|---|---|
| prod | Info-prod.plist | GoogleService-Info-PROD.plist |
| preprod | Info-preprod.plist | GoogleService-Info-PreProd.plist |
| uat | Info-uat.plist | GoogleService-Info-UAT.plist |
| sit | Info-sit.plist | GoogleService-Info-SIT.plist |

1. Open actual Runner Xcode workspace/project; inspect deployment target, dependencies, signing, capabilities and Flutter xcconfig includes. Preserve Swift Package Manager/CocoaPods choice. Do not replace project.pbxproj.
2. Create shared lowercase Xcode schemes sit, uat, preprod, prod for existing Runner target. Duplicate Debug, Profile, Release configurations for each flavor (e.g. Debug-sit, Profile-sit, Release-sit). Run/Test/Analyze=Debug, Profile=Profile, Archive=Release for the respective scheme.
3. Clone the project's existing Runner/Info.plist into the four exact Info files. Preserve original Info.plist and custom URL schemes, scene manifest, usage descriptions, orientation, ATS, background modes, and existing configuration-specific requirements. The packaged Info files are generic starter examples; prefer copying the actual SDK-generated or existing app Info.plist to avoid losing newer Flutter keys. Use APP_DISPLAY_NAME and PRODUCT_BUNDLE_IDENTIFIER substitutions, and keep Firebase auto-init and the Crashlytics, Analytics and Performance collection disabled until the app opts in. Do not add any Info plist to Copy Bundle Resources.
4. Include matching templates/native/ios/<flavor>.xcconfig settings in existing Flutter based configuration files. Set INFOPLIST_FILE to Runner/Info-<flavor>.plist in all three build configurations. Replace supplied bundle identifiers and labels; do not discard generated Flutter/Pods includes. Preserve signing and entitlements. If using CocoaPods, merge Podfile-mapping.rb and run supported pod install workflow; do not create a Podfile for SPM solely because of flavors.
5. Download each actual GoogleService-Info.plist for its registered iOS bundle ID from the correct Firebase project. Save under Runner/Config using the exact case in the table. The included .plist.example files are deliberately nonfunctional placeholders; do not rename them or fabricate Firebase IDs. The real files must not all be members of the Runner target or copied directly into bundle resources. The app Info plist is not a Firebase config.
6. For a target with any Firebase service enabled, copy templates/native/ios/copy-firebase-plist.sh to ios/scripts/copy-firebase-plist.sh. Add a Run Script build phase after Copy Bundle Resources (before signing), command:
```sh
if [ "${FCM_ENABLED:-NO}" = "YES" ] || [ "${CRASHLYTICS_ENABLED:-NO}" = "YES" ] || \
   [ "${ANALYTICS_ENABLED:-NO}" = "YES" ] || [ "${PERFORMANCE_ENABLED:-NO}" = "YES" ]; then
  /bin/sh "$SRCROOT/scripts/copy-firebase-plist.sh"
fi
```
Declare input paths:
```text
$(SRCROOT)/scripts/copy-firebase-plist.sh
$(SRCROOT)/$(FIREBASE_PLIST_FILE)
```
Declare output:
```text
$(TARGET_BUILD_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)/GoogleService-Info.plist
```
Set FCM_ENABLED, CRASHLYTICS_ENABLED, ANALYTICS_ENABLED and PERFORMANCE_ENABLED in the xcconfig to match the Dart config. Crashlytics also needs a symbol upload phase: see crashlytics-configuration.md. The selected xcconfig's FIREBASE_PLIST_FILE and APP_ENVIRONMENT must agree. Set FIREBASE_PROJECT_ID and FIREBASE_IOS_APP_ID from the registered app, matching the non-secret Dart environment config. The script validates BUNDLE_ID, PROJECT_ID and GOOGLE_APP_ID against build settings and copies only the chosen file into the bundle under the SDK's canonical name GoogleService-Info.plist. Do not add an unvalidated fallback or bypass shell-script sandboxing; use declared inputs/outputs. Inspect the built bundle for duplicates or stale files. For builds without Firebase omit this build phase; the compile-only fixture leaves it out. Do not put APNs private keys or Firebase service-account credentials in the app.
7. Enable Push Notifications capability and relevant Background Modes (Remote notifications) for real FCM integration. Configure APNs via authorized Apple/Firebase accounts. Preserve required swizzling and signing. Verify effective build settings and scheme mappings; compile using:
```bash
flutter build ios --flavor prod -t lib/main_prod.dart --no-codesign --dart-define-from-file=lib/core/configs/prod_config.json
```
Repeat with the other three schemes. Production compile-only; no production runtime tests or push sends. Unsigned build does not validate signing, actual notification delivery or App Store readiness.

Official references:
- https://docs.flutter.dev/deployment/flavors-ios
- https://firebase.google.com/docs/projects/multiprojects
- https://developer.apple.com/documentation/xcode/build-settings-reference
