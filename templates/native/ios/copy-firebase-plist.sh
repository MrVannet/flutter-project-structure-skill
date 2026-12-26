#!/bin/sh
# Run only when FCM_ENABLED, CRASHLYTICS_ENABLED, ANALYTICS_ENABLED or
# PERFORMANCE_ENABLED is YES. Fixture never invokes this.
set -eu
case "${APP_ENVIRONMENT:-}" in
    prod) expected="Runner/Config/GoogleService-Info-PROD.plist" ;;
    preprod) expected="Runner/Config/GoogleService-Info-PreProd.plist" ;;
    uat) expected="Runner/Config/GoogleService-Info-UAT.plist" ;;
    sit) expected="Runner/Config/GoogleService-Info-SIT.plist" ;;
    *) echo "Missing or unsupported app environment" >&2; exit 1 ;;
esac
if [ "${FIREBASE_PLIST_FILE:-}" != "$expected" ]; then
    echo "Firebase plist selection does not match app environment" >&2
    exit 1
fi
src="$SRCROOT/$expected"
dst="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH/GoogleService-Info.plist"
test -f "$src" || { echo "Missing actual Firebase plist" >&2; exit 1; }
: "${FIREBASE_PROJECT_ID:?Expected Firebase project ID required}"
: "${FIREBASE_IOS_APP_ID:?Expected Firebase iOS app ID required}"
id=$(/usr/libexec/PlistBuddy -c 'Print BUNDLE_ID' "$src")
project=$(/usr/libexec/PlistBuddy -c 'Print PROJECT_ID' "$src")
app=$(/usr/libexec/PlistBuddy -c 'Print GOOGLE_APP_ID' "$src")
if [ "$id" != "$PRODUCT_BUNDLE_IDENTIFIER" ] || [ "$project" != "$FIREBASE_PROJECT_ID" ] || [ "$app" != "$FIREBASE_IOS_APP_ID" ]; then
    echo "Firebase bundle/project/app identity mismatch" >&2
    exit 1
fi
mkdir -p "$(dirname "$dst")"
cp "$src" "$dst"
