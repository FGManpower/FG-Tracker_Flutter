#!/usr/bin/env bash
set -euo pipefail

if [ -f pubspec.yaml.bak ]; then
  mv pubspec.yaml.bak pubspec.yaml
fi

if [ -f lib/app/Data/Services/Payment/razorpay_gateway_mobile.dart.bak ]; then
  mv lib/app/Data/Services/Payment/razorpay_gateway_mobile.dart.bak lib/app/Data/Services/Payment/razorpay_gateway_mobile.dart
fi

flutter pub get
echo "Restored razorpay_flutter for Android builds."
