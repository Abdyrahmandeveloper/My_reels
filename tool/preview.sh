#!/usr/bin/env bash
# Renders phone-sized screenshots of the real app into build/preview/.
# Run from the project root:  ./tool/preview.sh
set -euo pipefail
cd "$(dirname "$0")/.."
flutter test test/preview_test.dart
echo
echo "Screenshots written to: $(pwd)/build/preview/"
ls -lh build/preview