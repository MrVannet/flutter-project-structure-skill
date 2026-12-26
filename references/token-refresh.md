# Secure automatic access-token refresh

## Files and behavior
- `lib/core/network/token/token_refresh_model.dart`: typed refresh outcomes and adapter signature.
- `lib/core/storage/session_model.dart`: local token pair and session snapshot. Storage owns them so it does not depend on networking.
- `lib/core/network/token/token_refresh_service.dart`: single-flight refresh and short outage cooldown, scoped to the current session.
- `lib/core/network/app_services.dart`: centralized Dio transport; intercepts authenticated resource 401s in its existing request wrapper. No separate interceptor or dependency injection directory.
- `lib/core/storage/secure_storage_service.dart`: serializes credential mutations, stores one encrypted JSON record, and invalidates the session generation on login/logout. JSON here is a local storage format, not a backend payload.
- `test/token_refresh_test.dart` and `test/network_test.dart`: fake adapter and loopback regression cases.

## Configure once at startup

The skill is backend-neutral. Inspect backend documentation for the actual refresh endpoint, method, body, headers, authentication scheme, token parsing, expiry semantics, rotation and revocation errors. Do not infer any of these from illustrative login templates. Confirm which authenticated 401s represent refresh-eligible failures.

Provide a function of type `TokenRefreshAdapter` in the application's existing networking/auth module, then assign it in `mainCommon` before starting the app:

```dart
// actualRefreshAdapter must be supplied by the application.
// AppService.tokenRefreshAdapter = actualRefreshAdapter;
```

The commented line is an integration point, not a fake backend implementation. Leave the adapter null until the API contract is supplied and tested. The template retains its existing Bearer authorization convention; change it only if the documented API requires it.

The adapter receives the current refresh token and returns:
- `TokenRefreshed(TokenPair(...))`: validated access token and usable refresh token; use the returned rotated token, or explicitly retain the old refresh token only when documented.
- `TokenRefreshRejected()`: definitive invalid/revoked/expired refresh credential, per the backend contract.
- `TokenRefreshUnavailable()`: transient network failure, timeout, 5xx, rate limiting or ambiguous/malformed response. Thrown transport errors are also treated as unavailable.

Use a separate Dio instance with bounded connect/send/receive timeouts, disable redirects and use the active flavor's trusted HTTPS origin (loopback HTTP only for isolated tests). Do not call AppService within the adapter, attach its refresh logic to the refresh client's own requests, log token values, or automatically retry refresh-token rotation after an ambiguous transport failure. The adapter must settle promptly and be main-isolate only. When Performance Monitoring is used, wrap the refresh request in `PerformanceService.measure` (performance-configuration.md). No universal JWT decoding or proactive refresh is assumed; this implementation reacts to authenticated 401 responses.

## Request flow

1. Capture the exact secure-storage session snapshot and attach the existing access token.
2. On an authenticated 401 that carried a token, reuse a completed rotation for the same session or join the current refresh future. A login or logout invalidates the old generation.
3. On success, conditionally persist the entire token pair in one record; discard any stale in-flight result. Concurrent requests share that rotation.
4. Replay only a bodyless GET, once, with original query parameters and the new Authorization header. POST/PUT/DELETE, multipart and other data-carrying requests return their original failure, even if credentials were refreshed. Add explicit endpoint-specific idempotency/replay policy only with documented server guarantees and tests.
5. A replay still returning 401 is surfaced; never recursively refresh. Only a documented refresh rejection or the original no-adapter/no-refresh-token fallback clears the session. A transient failure keeps it and suppresses immediate repeat refresh attempts for two seconds. Explicit logout clears locally immediately and invalidates pending refresh.
6. The signed-in notifier drives GoRouter; the auth expiration callback resets the BLoC without invoking a second logout.

## Storage and migration

Use `saveTokens(accessToken: ..., refreshToken: ...)` for login and `clearTokens()` for logout. Do not independently write access or refresh tokens. The v1.4 service migrates legacy access_token/refresh_token keys on first read into auth_session_v1, then removes legacy keys; first-install clearing remains active. A single secure-storage write avoids a split access/refresh update but is not a claim of crash-proof atomic platform storage. On persistent write error, invalidate the session and attempt to wipe credentials. Device storage deletion can fail; the running app stays signed out, but repair/revocation and restart behavior require platform QA. Never store tokens in shared_preferences.

## Required verification

Use the local fake adapter tests and loopback server tests in the fixture. Confirm rotation, parallel 401s, late responses, logout/new login races, rejected refresh, unavailable refresh, malformed success, non-idempotent requests, anonymous requests and retry limits. Then, only after the actual contract is available, use authorized SIT/UAT/PreProd integration tests; never test against production. Server-side rotation, replay detection, revocation and token lifetime require backend verification.
