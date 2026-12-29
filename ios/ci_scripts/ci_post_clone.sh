#!/bin/sh
# Xcode Cloud runs this beside ConferenceNoteAI.xcodeproj on macOS.
set -eu
cd "${CI_PRIMARY_REPOSITORY_PATH:?}/ios"
plutil -lint ConferenceNoteAI/Resources/Info.plist
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
xcrun --sdk macosx swiftc -module-cache-path "$tmp/modules" \
  ConferenceNoteAI/Models/SessionModels.swift \
  ConferenceNoteAI/Services/LocalStore.swift Tests/DeviceLibrary.swift -o "$tmp/check"
"$tmp/check"
