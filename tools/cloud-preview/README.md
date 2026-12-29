# Network Notes Cloud preview

Edit the app in `ios/ConferenceNoteAI`. Each build reads the working tree, including uncommitted edits. The adapter copies the theme and selected SwiftUI views into a temporary directory. It uses Swift declarations and view modifiers as markers. Update those markers if you rename or rearrange the corresponding sections.

Home, Study, session summaries, settings and the title form use in-memory examples from `Fixtures.swift`. Capture, storage, playback, transcripts, sharing and live AI are excluded. Reload resets the sample state.

## Rebuild

1. Follow the Cloud Environment iPhone/iPad apps and games skill. Check the managed compiler and private HTTP port. Load the verified bundled runner outside the repository and set `runner` to its path.
2. From the repository root run `build=$(tools/cloud-preview/build.sh "$runner")`. Stop on failure. The script prints a build ID on success and leaves the current preview running.
3. Test the build with the skill’s loopback server on a free port. At phone width, filter sessions, open a summary, expand Detailed notes, reload, open New Session and try Study. Stop the test listener.
4. Follow the skill’s private serving steps with fresh access checks. For an existing preview, replace the current build on the same port. Reload and verify the app and license notices. Reload alone does not compile edits.

Keep all local runtime files outside the repository. Building does not commit or push.
