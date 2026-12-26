# Android flavor configuration

## Target layout

```text
android/app/
├── build.gradle.kts              # or build.gradle
├── proguard-rules.pro
└── src/
    ├── debug/                    # existing build type
    ├── main/                     # existing shared manifest/resources
    ├── profile/                  # existing build type
    ├── production/
    │   ├── AndroidManifest.xml
    │   ├── google-services.json  # supplied by Firebase, never generated
    │   └── res/values/strings.xml
    ├── preprod/
    │   ├── AndroidManifest.xml
    │   ├── google-services.json
    │   └── res/values/strings.xml
    ├── uat/
    │   ├── AndroidManifest.xml
    │   ├── google-services.json
    │   └── res/values/strings.xml
    └── sit/
        ├── AndroidManifest.xml
        ├── google-services.json
        └── res/values/strings.xml
```

1. Inspect Android Gradle DSL, existing product flavors, namespace, application IDs, plugin versions, minimum SDK, signing, build types and Android manifests. Preserve existing main/debug/profile sources and signing. If an existing Android app has a prod flavor, coordinate its rename to production across source sets, Gradle/CI/IDE tasks and Firebase config; preserve its registered application ID and avoid duplicate flavors. No automatic rename in existing projects.
2. Merge the appropriate product-flavors.gradle.kts or product-flavors.gradle snippet into the existing android block. Use supplied IDs instead of __BASE_ID__. Copy/merge each source set from templates/native/android/app/src. The resource values define app names; do not also define app_name using Gradle resValue. Replace __APP_NAME__ using supplied labels. Merge into existing manifests and strings rather than overwriting. Set main manifest android:label="@string/app_name". Keep secure storage backup rules and notification metadata in main manifest; add flavor-specific overrides only when required.
3. Add supplied launcher icons under each flavor's res/mipmap-* or adaptive icon resources (keep matching resource names across flavors). Do not fabricate app artwork.
4. For any Firebase service, configure Google Services Gradle plugin consistent with project plugin versions. Retrieve each actual google-services.json from its registered Firebase Android app. Put it at android/app/src/{production,preprod,uat,sit}/google-services.json. The included .example files are deliberately nonfunctional placeholders, not Google configuration. Do not rename them, fabricate credentials or use a global fallback. Verify project_info.project_id, client_info.mobilesdk_app_id and android_client_info.package_name against selected flavor config and actual variant application ID. With Firebase disabled, omit Google Services plugin/config in the validation fixture. When Crashlytics is included, its Gradle plugin is required next to Google Services: see crashlytics-configuration.md.
5. Copy app/proguard-rules.pro and merge the appropriate release-proguard Gradle snippet **inside** the existing android/buildTypes/release block, not as a second build type. Fixture enables minify/resource shrinking and references proguard-android-optimize.txt plus app-specific rules. In a real app preserve its existing optimization settings unless a scoped release change is requested; add narrow rules only where documented/reflection evidence requires them. Never blanket -keep all packages or -dontwarn. Preserve existing signing and release policy. Capture mapping.txt for retracing; keep it private if required.
6. Validate merged manifests, labels, IDs, Firebase mappings and release Gradle configuration. For Android production compile only:
```bash
flutter build apk --flavor production --release -t lib/main_prod.dart --dart-define-from-file=lib/core/configs/prod_config.json
```
For sit/uat/preprod use matching native name, main_<flavor>.dart and config file. iOS scheme remains prod, with main_prod.dart and prod_config.json. Never run real production or send production test notifications. Test minified release on an approved non-prod environment before enabling it for an actual app.

Official references:
- https://docs.flutter.dev/deployment/flavors
- https://developer.android.com/build/build-variants
- https://developers.google.com/android/guides/google-services-plugin
- https://developer.android.com/topic/performance/app-optimization/enable-app-optimization
