# Network Notes · one private iOS build

## Registered Apple product

- Use the existing [Network Notes record](https://appstoreconnect.apple.com/apps/6853444134) (Apple ID `6853444134`, SKU `NN-IOS-001`, English UK). The company team is `W6F9NMB996` and the explicit bundle ID is `io.acquah.networknotes`. Do not register another app.
- Verify Charles has internal tester access and no other group will automatically receive this build. A changed identifier starts a separate local library and Keychain.
- No extra capabilities are needed for foreground audio, camera, on-device OCR, app-local storage or the default Keychain. Only microphone and camera prompts are used. PhotosPicker handles selected images. There is no direct Photos library read or write. No third-party iOS dependencies or required-reason API uses were identified in source. Check archive diagnostics and the privacy report. Answer Apple's export compliance questions for the actual binary. No exemption is predeclared.
- Version `0.1.0`, local build `1`. Confirm the next Xcode Cloud build number is unused and above any previous uploads for this version. Record the processed build number.
- Before starting Cloud, verify that the head of `prep/private-testflight` matches the approved commit. Leave the public 1.0 draft unchanged.

## Xcode Cloud

1. Connect only `AcquahIO/network-notes-app` to the verified Apple product. Use the committed `ios/ConferenceNoteAI.xcodeproj` and shared scheme `ConferenceNoteAI`. No XcodeGen step is needed.
2. Configure a single manually started workflow with automatic triggers disabled. Use a current stable Xcode and compatible macOS. Choose Archive for iOS, Release, automatic signing, **TestFlight Internal Testing** only. Leave `NETWORK_NOTES_WORKER_HOST` unset. Supply no credentials, tokens or Worker settings.
3. The executable `ios/ci_scripts/ci_post_clone.sh` lints the plist and runs the synthetic device library checks on the build host. No XCTest target exists. For separate local checks use `node --test worker/worker.test.js` from the root. On macOS with Node 24+, run `npm ci --prefix worker` and `sh ios/Tests/check.sh` for the mocked integration suite.
4. Start once on the approved commit. Verify signing team, identifier, version, icon, iOS 17 minimum and blank Worker host in the archive. Confirm processing as **Internal**. Resolve any validation or compliance issues before inviting anyone. Do not auto-retry, submit for review or enable external distribution.
5. In App Store Connect → TestFlight, manually add the processed build to an internal group limited to Charles. Send one invitation if required. Follow [Apple's internal testing instructions](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/).
6. On iPhone install via TestFlight with the Mac offline. Launch in airplane mode, check microphone and camera denial and recovery, record a synthetic session, photograph a mock slide, save, quit and reopen. Verify playback, slide timing, persistence and unavailable AI. Check iPad rotation and split view separately. Keep personal data out of testing.
