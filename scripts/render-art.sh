#!/bin/bash
# Renders docs/menubar.gif from the app's own pixel art (see scripts/render-art/main.swift).
set -euo pipefail
cd "$(dirname "$0")/.."

BIN=.build/render-art
mkdir -p .build
swiftc -O -o "$BIN" Sources/MomoCore/*.swift scripts/render-art/main.swift
"$BIN" docs/menubar.gif
