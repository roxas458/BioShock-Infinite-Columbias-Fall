#!/usr/bin/env bash
# Run from the repository root with Godot 4.7.2 and matching Windows templates.
set -euo pipefail
mkdir -p build
touch build/.gdignore
godot --headless --export-release "Windows Desktop" build/ColumbiasFall.exe
godot --headless --script res://tests/licenses.gd
cp LICENSE README.md THIRD_PARTY.md ROADMAP.md CHANGELOG.md build/
mkdir -p build/assets/fonts
cp assets/fonts/*-OFL.txt build/assets/fonts/
test -s build/ColumbiasFall.exe
test -s build/ColumbiasFall.pck
test -s build/Godot-Licenses.txt
