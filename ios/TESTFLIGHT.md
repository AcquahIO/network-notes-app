# Network Notes · one private iOS build

## Verify before publishing the branch

- Confirm developer team `3NHA92BP2X`, the explicit identifier and the matching App Store Connect numeric app ID. Search both Apple portals by name, identifier and the legacy `com.example.conferencenoteai` first. If there is an existing app, reconcile its identity and build history before proceeding. A changed identifier starts a separate local library and Keychain.
- The proposed identifier is `com.acquah.networknotes`. Only if the record is new and the identifier is available, register it and create the iOS app on that team. Proposed name **Network Notes**, primary language English (US), SKU `NN-IOS-001` if available. Restrict app access to the intended people. Verify Charles has internal tester access and no other group will automatically receive the build.
- No extra capabilities are needed for foreground audio, camera, on-device OCR, app-local storage or the default Keychain. Only microphone and camera prompts are used. PhotosPicker handles selected images. There is no direct Photos library read or write. No third-party iOS dependencies or required-reason API uses were identified in source. Check archive diagnostics and the privacy report. Answer Apple's export compliance questions for the actual binary. No exemption is predeclared.
- Version `0.1.0`, local build `1`. Confirm the next Xcode Cloud build number is unused and above any previous uploads for this version. Record the processed build number.
- Obtain confirmation of the exact Apple record, approved branch and commit before pushing. Recheck branch HEAD before starting Cloud.

## Xcode Cloud

1. Connect only `AcquahIO/network-notes-app` to the verified Apple product. Use the committed `ios/ConferenceNoteAI.xcodeproj` and shared scheme `ConferenceNoteAI`. No XcodeGen step is needed.
2. Configure a single manually started workflow with automatic triggers disabled. Use a current stable Xcode and compatible macOS. Choose Archive for iOS, Release, automatic signing, **TestFlight Internal Testing** only. Leave `NETWORK_NOTES_WORKER_HOST` unset. Supply no credentials, tokens or Worker settings.
3. The executable `ios/ci_scripts/ci_post_clone.sh` lints the plist and runs the synthetic device library checks on the build host. No XCTest target exists. For separate local checks use `node --test worker/worker.test.js` from the root. On macOS with Node 24+, run `npm ci --prefix worker` and `sh ios/Tests/check.sh` for the mocked integration suite.
4. Start once on the approved commit. Verify signing team, identifier, version, icon, iOS 17 minimum and blank Worker host in the archive. Confirm processing as **Internal**. Resolve any validation or compliance issues before inviting anyone. Do not auto-retry, submit for review or enable external distribution.
5. In App Store Connect → TestFlight, manually add the processed build to an internal group limited to Charles. Send one invitation if required. Follow [Apple's internal testing instructions](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/).
6. On iPhone install via TestFlight with the Mac offline. Launch in airplane mode, check microphone and camera denial and recovery, record a synthetic session, photograph a mock slide, save, quit and reopen. Verify playback, slide timing, persistence and unavailable AI. Check iPad rotation and split view separately. Keep personal data out of testing.
