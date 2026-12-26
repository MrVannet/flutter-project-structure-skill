# Performance Monitoring configuration

Firebase Performance Monitoring measures app start and the response time of every API call on users' devices. It has its own setting, `performance_enabled`, works with the other Firebase services on or off, and is off in every flavor until the real Firebase registration is supplied. Start with one non-production flavor.

## How it works
- `PerformanceService.initialize()` runs in mainCommon after ConfigReader and before the first request. When the setting is false, requests run unchanged.
- Only release builds measure; debug builds are much slower. Debug and profile builds turn collection off again, because the device remembers the last value.
- Firebase does not see Dart requests by itself. `AppService` wraps each request in `PerformanceService.measure`, which sends the method, endpoint, time, status code, content type and size. Requests are not delayed, and a failed measurement never breaks one.
- The token refresh adapter has its own client. Wrap its request too:

```dart
final response = await PerformanceService.measure(
  method: 'post',
  endPoint: refreshEndPoint, // from the documented backend contract
  request: () => refreshClient.post<dynamic>(url, data: body),
);
```

- Privacy: `EndpointHelper.withoutIds` drops the query and replaces numbers and long hexadecimal IDs, so `items/7?q=x` is sent as `items/id`. Check the project's own endpoints: usernames, email addresses, phone numbers or other codes in a path are not recognized and must be replaced as well.
- Calls without a status code, such as timeouts, are dropped by Firebase. 4xx and 5xx count as failures.

## Android
1. Real `google-services.json` per flavor, as in android-flavors.md. The Performance Gradle plugin is not needed: it only measures native requests.
2. Merge `firebase_performance_collection_enabled = false` from `manifest-merge.xml`. Do not use `firebase_performance_collection_deactivated`: the app cannot turn it on again.

## iOS
1. Real `GoogleService-Info-<FLAVOR>.plist`, as in ios-flavors.md, and `PERFORMANCE_ENABLED = YES` for the flavor's Debug, Profile and Release configurations. The copy phase must also run when only Performance is on.
2. Set `firebase_performance_collection_enabled` to false in **every** Info-<flavor>.plist.

## Firebase console
All calls first appear in one row, such as `api.example.com/**`. For one row per endpoint, open Performance > Network requests and create a custom URL pattern for each, for example `api.example.com/auth/login` and `api.example.com/items/id`. A pattern only applies to requests sent after it was created.

## Test
- `flutter test test/performance_test.dart` needs no Firebase.
- With the user's approval, use a release build of a non-production flavor and call each endpoint a few times. To see each time in logcat (tag `FirebasePerformance`), add this inside `<application>` for a local test build only, and remove it afterwards:

```xml
<meta-data android:name="firebase_performance_logcat_enabled" android:value="true" />
```

- Open a release build of a disabled flavor too, and check that it sends nothing.
- The first start after an install has no app start time. The console can take some time to show new data.

Official references:
- https://firebase.google.com/docs/perf-mon/flutter/get-started
- https://firebase.google.com/docs/perf-mon/flutter/custom-network-traces
- https://firebase.google.com/docs/perf-mon/custom-url-patterns
