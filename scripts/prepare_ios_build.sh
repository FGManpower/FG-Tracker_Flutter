#!/usr/bin/env bash
set -euo pipefail

# Strips razorpay_flutter before building the iOS IPA so Apple's binary scanner
# finds zero external payment SDK symbols in the App Store submission.

echo "1) Removing razorpay_flutter from pubspec.yaml for iOS release..."
sed -i.bak '/razorpay_flutter:/d' pubspec.yaml

echo "2) Switching Razorpay adapter to iOS stub..."
cp lib/app/Data/Services/Payment/razorpay_gateway_mobile.dart lib/app/Data/Services/Payment/razorpay_gateway_mobile.dart.bak
cp lib/app/Data/Services/Payment/razorpay_gateway_stub.dart lib/app/Data/Services/Payment/razorpay_gateway_mobile.dart

echo "3) Running flutter pub get & pod install..."
flutter pub get
(cd ios && pod install --repo-update)

echo "Done! You can now run:"
echo "  flutter build ipa --release --dart-define=IS_PROD=true"
echo ""
echo "After building iOS, run ./scripts/restore_android_build.sh to restore Razorpay for Android."
