# FCM configuration

Use official firebase_core and firebase_messaging. The template integrates FcmService.initialize in mainCommon after ConfigReader; FCM is disabled until fcm_enabled=true with supplied registrations. Choose versions with scripts/plan_dependencies.py. No custom FCM package; flutter_local_notifications only displays pushes while the app is open.

## Environment isolation
- Register the Android/iOS applications for each flavor in its designated Firebase project (prefer separate projects for each environment). Use real platform-specific app IDs and project IDs in Dart config; package names/bundle IDs must agree with native files.
- Merge native setup described in android-flavors.md and ios-flavors.md before enabling Firebase. Native Firebase can initialize ahead of Dart, so correct build-time file selection and disabled messaging auto-init are essential; runtime checks are a second layer.
- `FirebaseSetup.ensureInitialized()` initializes the default Firebase app once, shared with the other Firebase services. Identity mismatch stops startup. Never configure default production as a fallback. Use approved non-production apps only for delivery tests.

## Notification lifecycle
- FcmService.requestPermission handles the SDK response; auto-init is enabled only for authorized/provisional access. Persist permission-request state where needed; on Android 13+ denied can also mean not requested. Do not request repeatedly or without context. APNs token may not be available immediately; defer FCM retrieval and retry when ready.
- FcmService.start registers one set of listeners for foreground messages, user-tap events, token rotation, and initial messages. Background handler is a top-level VM entry point and does not touch UI. If the real background task needs Firebase, initialize the correct app within that isolate first. No payload logs or automatic notification sending.
- main.dart supplies onForeground and onTokenRefresh; onTapQueued and onFailure stay unset until the app needs them. The scaffold does not assume a payload or backend: `NotificationRepository` sends nothing and returns false until the token API is documented.
- `NotificationViewModelCubit` asks for permission after sign-in, retries while APNs is not ready, saves the token once, and removes it before logout (`beforeLogout` on AuthViewModelBloc, limited to 5 seconds).
- In the main/app router layer, use takePendingRoute (it receives the push's data map) only after router and session are ready and user authorization is checked; supply a real payload decoder and exact internal route allowlist. Do not accept arbitrary deep links or navigate in the background. Clear pending taps on logout and identity changes.
- Register current/rotated FCM token with the documented backend; remove user associations before clearing auth on logout as appropriate. Do not assume token endpoint or payload. Handle asynchronous registration races and retry according to contract. Never log the token.
- FcmService uses getToken/onTokenRefresh, which firebase_messaging 17 deprecates in favour of register/onRegistered. Keep the scoped ignores until the backend is ready: the new API yields a Firebase Installation ID instead of a token, needs a native opt-in (`firebase_messaging_installation_id_enabled` on Android, `FirebaseMessagingInstallationIdEnabled` on iOS), and turns the token API off once enabled.
- Topic APIs validate names and prefix them by flavor. Only use public/non-sensitive topic content; topics are not access-control boundaries. Unsubscribe user-related public topics on logout where appropriate.
- Dispose listeners with their application owner. Avoid repeated initialization after language or route changes. Test permission denied, APNs delay, foreground/background/terminated, rotation, duplicate listeners, cold-start tap, logout and environment mismatch on an approved non-production device.

## Pushes while the app is open

Firebase shows nothing while the app is open. `LocalNotificationService` shows those pushes with flutter_local_notifications, on Android and iOS:

- Flow: `onMessage` → `NotificationViewModelCubit.onForegroundMessage` (drops it when signed out, denied or without text) → `messages` stream → `LocalNotificationService.show`, connected in main.dart.
- In the background and when the app is closed, the system shows pushes that have a title and body. Never call `show` from the background handler, and do not also enable Firebase's `setForegroundNotificationPresentationOptions`: either one shows the push twice.
- Taps on these notifications call `FcmService.queueTap` with the push's data, the same queue as Firebase taps.
- Sign-out calls `clear()`, which also removes notifications shown by Firebase.
- Android fixes a channel's importance and sound when it is created. To change them, use a new channel id in `LocalNotificationService.channelId` and the manifest.

Native setup, required even though only the open-app case uses the package:

1. `android/app/build.gradle.kts` (Groovy: `coreLibraryDesugaringEnabled true`, `coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'`):

```kotlin
android {
    compileSdk = maxOf(37, flutter.compileSdkVersion)
    compileOptions {
        isCoreLibraryDesugaringEnabled = true
    }
}
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

2. Android Gradle plugin 9.1.1 or later in `android/settings.gradle.kts`. Raise it only if lower, and tell the user. Android SDK platform 37 must be installed.
3. Copy `templates/native/android/app/src/main/res/drawable/ic_notification.xml` and merge the two `default_notification_*` entries of `manifest-merge.xml`, so background pushes use the same channel and icon. The bell is a neutral starter; replace it with the brand's one-colour icon when supplied.
4. `ios/Runner/AppDelegate.swift`, first line of `didFinishLaunchingWithOptions` (with `import UserNotifications`). Without it firebase_messaging hides the notifications while the app is open:

```swift
UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
```

Scheduled notifications, action buttons and full-screen alerts need extra receivers and permissions from the package README; add them only when asked.

Official references:
- https://pub.dev/packages/flutter_local_notifications
- https://firebase.google.com/docs/flutter/setup
- https://firebase.google.com/docs/cloud-messaging/flutter/get-started
- https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages

On iOS, use Runner/Config/GoogleService-Info-PROD.plist, GoogleService-Info-PreProd.plist, GoogleService-Info-UAT.plist and GoogleService-Info-SIT.plist. The flavor-specific app Info plist is separate. Read ios-flavors.md for exact mapping and validated copy phase.
