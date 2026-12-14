#!/usr/bin/env bash
# Runs every test suite. Needs Node, Java 21+ (for the Firebase emulators) and Flutter.
# On Windows, Android Studio's Java works: JAVA_HOME="/c/Program Files/Android/Android Studio/jbr"
set -euo pipefail
cd "$(dirname "$0")/.."
echo "== 1/2 Firebase: functions, security rules, AI rules (emulators)"
(cd firebase/functions && npm test 2>&1 | grep -E "^ℹ (pass|fail)")
cd app
echo "== 2/2 Flutter analyze + unit tests"
flutter analyze | tail -1
flutter test | tail -1
