#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
test_dir=$(mktemp -d "${TMPDIR:-/tmp}/magictrick-peek.XXXXXX")
trap 'rm -rf "$test_dir"' EXIT
swiftc -module-cache-path "$test_dir/module-cache" -o "$test_dir/peek-tests" \
  MagicTrick/Models/{Card,Deck,TrickPhase}.swift \
  MagicTrick/ViewModels/TrickViewModel.swift tests/PeekLifecycleTests.swift
"$test_dir/peek-tests"
