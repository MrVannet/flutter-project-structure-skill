#!/bin/sh
# Called by the "Upload Crashlytics symbols" build phase when
# CRASHLYTICS_ENABLED = YES. Makes native iOS crashes readable in Firebase.
set -eu
case "${CONFIGURATION:-}" in
    Release*) ;;
    *) exit 0 ;; # Only release builds send reports.
esac
# Xcode and the Flutter tool keep Swift packages in different folders.
for packages in "${BUILD_DIR%/Build/*}/SourcePackages" "$SRCROOT/../build/ios/SourcePackages"; do
    run="$packages/checkouts/firebase-ios-sdk/Crashlytics/run"
    if [ -f "$run" ]; then
        exec /bin/bash "$run"
    fi
done
echo "warning: Crashlytics symbol upload tool not found; symbols not uploaded"
