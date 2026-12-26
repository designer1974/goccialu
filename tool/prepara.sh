#!/usr/bin/env bash
# Completa le cartelle android/ e ios/ senza toccare i nostri file, poi mette la firma.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter create --org com.designer1974 --project-name goccialu --platforms "${1:-android,ios}" .
rm -f test/widget_test.dart # esempio di Flutter, non serve
python3 tool/firma.py
flutter pub get
