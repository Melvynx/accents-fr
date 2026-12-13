#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
files=(Sources/Engine.swift Sources/FrenchSpelling.swift Sources/Vocabulary.swift Sources/TypingSession.swift)
swiftc -O "${files[@]}" tests/main.swift -o build/tests
build/tests
if [[ "${1:-}" == "--benchmark" ]]; then
  swiftc -O "${files[@]}" tests/performance/main.swift -o build/benchmark
  build/benchmark "${@:2}"
fi
