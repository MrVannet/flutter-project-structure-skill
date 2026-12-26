# Analytics configuration

Google Analytics for Firebase counts how the app is used: which screens open and which events happen. It has its own setting, `analytics_enabled`, works with the other Firebase services on or off, and is off in every flavor until the real Firebase registration is supplied. Start with one non-production flavor.

## How it works
- `AnalyticsService.initialize()` runs in mainCommon after ConfigReader and before the router is created. When the setting is false, every method does nothing.
- Screens: `AnalyticsService.navigatorObservers` goes to `ConfigRouter.createRouter(observers: ...)`. Each `GoRoute` needs a `name`; it becomes the screen name. Use fixed names such as `product_detail`, never one with an ID.
- Events: `login` is sent after a successful login. Add others as one method each in `AnalyticsService`, only when asked, and prefer the package's ready-made events (`logViewItem`, `logSearch` and similar).
- Features do not log events that belong to navigation: log them in the callback in `config_router.dart`.
- SIT collects in debug and release builds, so events can be tested. The other flavors collect only in release builds.
- Privacy: never send names, email addresses, usernames, tokens or text the user typed, and do not call `setUserId` without asking. Before release, the user must declare the collection in the privacy policy, the Google Play Data safety form and the App Store privacy details.

## Android
1. Real `google-services.json` per flavor, as in android-flavors.md. Analytics needs no Gradle plugin of its own. It must be linked to the Firebase project: Firebase console > Project settings > Integrations > Google Analytics.
2. Merge the analytics entries from `manifest-merge.xml`: collection, automatic screen reports, advertising ID and ad personalization are all false. Automatic screen reports would only show `MainActivity`.
3. Merge the three `tools:node="remove"` permissions and `xmlns:tools`. The package adds advertising permissions, which must otherwise be declared in Google Play. Keep the permissions only when the app shows ads or measures ad campaigns.

## iOS
1. Real `GoogleService-Info-<FLAVOR>.plist`, as in ios-flavors.md, and `ANALYTICS_ENABLED = YES` for the flavor's Debug, Profile and Release configurations. The copy phase must also run when only Analytics is on.
2. In **every** Info-<flavor>.plist set `FIREBASE_ANALYTICS_COLLECTION_ENABLED`, `FirebaseAutomaticScreenReportingEnabled` and `GOOGLE_ANALYTICS_DEFAULT_ALLOW_AD_PERSONALIZATION_SIGNALS` to false.

Never use the `firebase_analytics_collection_deactivated` or `FIREBASE_ANALYTICS_COLLECTION_DEACTIVATED` keys: the app cannot turn collection on again.

## Test
- `flutter test test/analytics_test.dart` needs no Firebase.
- With the user's approval, on a non-production flavor, turn on debug mode and open Firebase console > Analytics > DebugView. When several devices are connected, select one with `adb -s`.

```bash
adb shell setprop debug.firebase.analytics.app APPLICATION_ID
adb shell setprop log.tag.FA VERBOSE    # optional: also show events in logcat
adb shell setprop debug.firebase.analytics.app .none.    # stop
```

- On iOS, run from Xcode with the launch argument `-FIRDebugEnabled`.
- Open a release build of a disabled flavor too, and check in the log that it sends nothing.
- DebugView is live. The other reports can take up to a day.

Official references:
- https://firebase.google.com/docs/analytics/flutter/get-started
- https://firebase.google.com/docs/analytics/configure-data-collection
- https://firebase.google.com/docs/analytics/debugview
