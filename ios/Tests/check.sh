#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
xcrun swiftc -module-cache-path "$tmp/modules" ConferenceNoteAI/Models/SessionModels.swift \
  ConferenceNoteAI/Services/LocalStore.swift Tests/DeviceLibrary.swift -o "$tmp/check"
"$tmp/check"
xcrun swiftc -module-cache-path "$tmp/modules" ConferenceNoteAI/Models/SessionModels.swift \
  ConferenceNoteAI/Services/KeychainStorage.swift ConferenceNoteAI/Services/APIClient.swift \
  Tests/WorkerFlow.swift -o "$tmp/flow"
cd ../worker
node check-flow.js "$tmp/flow"
