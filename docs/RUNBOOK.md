# Castaway: runbook

## How to run a session

**Start:** open Claude Code in `/work` and say *"Do session N from docs/RUNBOOK.md"*. Read `CLAUDE.md`, the session entry, its listed design sections and the last log entry. Confirm the previous session's tests still pass.

**During:** do only that session's scope. If the design proves wrong, update `DESIGN.md` in the same commit.

**End:** tests pass, work committed locally, session ticked, log entry added (done, deviations, what's untested, next step), emulators created in the session removed.

**If it runs long:** stop at the last working step, commit, and log exactly where to resume. Each session leaves an app that builds.

**Standing rules:** no factory reset, forget-network or connect request to the real Chromecast unless the owner asks in that session. The GitHub repo is public, so check for secrets and personal data before each push.

| # | Session | Depends on | Needs the owner |
|---|---|---|---|
| 1 | Toolchain, skeleton, signing | - | Back up key; allow package in kraal |
| 2 | Setup protocol and fakecast | 1 | - |
| 3 | Discovery and compatibility check | 2 | **Checkpoint A** |
| 4 | Device management | 3 | Try rename |
| 5 | Setup wizard | 3 | - |
| 6 | Cast channel and remote | 3 | **Checkpoint B** |
| 7 | Cast links and files | 6 | Try a video |
| 8 | Slideshow and polish | 7 | Try a slideshow |
| 9 | GitHub CI and Obtainium | 1; best after 8 | Licence, secrets |
| 10 | Real setup test and 1.0 | 5, 9 | **Checkpoint C** |

Sessions 4, 5 and 6 can be done in any order.

### [x] Session 1: Toolchain, skeleton, signing
**Read:** Design 3, 8.
1. `git init`; write `docs/`, `CLAUDE.md`, `.gitignore` (keystores, `local.properties`, build output).
2. `flake.nix` with JDK, Android SDK 36, Gradle. Flakes only see files known to git, so `git add` first.
3. Gradle wrapper, version catalog, three modules, one-screen Compose app, one `core` test. Use mutually compatible stable versions.
4. Create the release key outside the repo; read its path and passwords from a private properties file.
5. Build a signed APK and launch it on an emulator.
6. Once the owner has allowed the package, `kraal apk publish` it.

**Done when:** `nix develop -c ./gradlew test lint assembleRelease` passes, the app opens on an emulator, and the signature is verified. Publishing may stay pending.
**Owner:** back up the key and its passwords; add the package to `android.publish.packages`.

### [ ] Session 2: Setup protocol and fakecast
**Read:** Design 4, 7.
1. Models with every field optional and unknown fields ignored.
2. `PasswordEncryptor`, including the PKCS#1 wrapping.
3. `SetupClient` with probing, pinning, result types and all operations.
4. fakecast setup endpoints and fault switches. Its default device name is "Wilson".
5. `CompatibilityCheck`: info, key parse, saved networks, scan and results only.

**Done when:** tests cover key formats, Unicode and quotes in SSIDs/passwords, HTTP and HTTPS, scan fallback, certificate change, each fault switch, and that the compatibility check sends no changing request.

### [ ] Session 3: Discovery and compatibility check
**Read:** Design 2, 5.
1. Navigation, theme, empty and error states, including the Wilson one (Design 2).
2. `DeviceDiscovery`, device list, manual IP.
3. Device detail screen.
4. Compatibility screen and redacted report, with a redaction test.
5. Check on the emulator against fakecast; publish.

**Done when:** the full flow works on the emulator with screenshots checked.
**Checkpoint A (safe, no reset):** the owner runs the compatibility check on the real Chromecast and pastes the report into the next session. Record real ports, fields and auth values in the design, and make fakecast's defaults match. **If the key or scan is missing, revisit the design before Session 5.**

### [ ] Session 4: Device management
**Read:** Design 4.
1. Rename, reporting opt-out, reboot.
2. Saved networks and forget. Warn strongly when forgetting the network in use.
3. Factory reset: type the device name to confirm, explain the effect.
4. Per-feature "not supported by this firmware".

**Done when:** each action works against fakecast, and tests prove cancelling sends nothing and reboot can never send `fdr`.
**Owner:** optionally try rename and reboot.

### [ ] Session 5: Setup wizard
**Read:** Design 4 (wizard states), 5, and the Checkpoint A results.
1. State machine in plain Kotlin, tested without Android.
2. `HotspotConnector` with both join methods and guaranteed release on success, failure and exit.
3. Wizard screens, including reset instructions, the 2.4 GHz explanation and retry.
4. Verification on the home network.
5. A debug-build-only entry to run the wizard against a manual address.

**Done when:** emulator runs against fakecast cover success, wrong password, dropped save, missing network and cancelling. Log that the real hotspot join is untested.

### [ ] Session 6: Cast channel and remote
**Read:** Design 6.
1. `CastMessage` codec, tested against fixed bytes, partial reads and oversized lengths.
2. `CastChannel`: heartbeat, request matching, reconnect.
3. Receiver and media controllers; fakecast port 8009.
4. Remote screen; hide controls the current app doesn't support. Publish.

**Done when:** tests and the emulator flow pass, including the app being stopped by another phone.
**Checkpoint B:** the owner starts YouTube from its own app, then uses the remote for volume and pause.

### [ ] Session 7: Cast links and files
**Read:** Design 6 (phone files).
1. Launch and load by URL.
2. `MediaServer` with tests for ranges, bad tokens and path tricks.
3. `CastService` with a notification and Stop action.
4. File picker, share target, format warnings. Publish.

**Done when:** fakecast fetches a file with range requests, sharing from another app works, and the server stops with the session.
**Owner:** cast a URL and a phone video with the screen off.

### [ ] Session 8: Slideshow and polish
**Read:** Design 2.
1. Photo selection, interval, shuffle, loop. Correct rotation and scale to 1080p before serving.
2. Accessibility labels, large text, dark theme, rotation.
3. App icon, README with screenshots, known limits and the desktop fallback.
4. Run `/code-review` on the codebase and fix confirmed problems. Publish.

**Done when:** the slideshow runs through a full loop on the emulator and every screen has been checked in light and dark.

### [ ] Session 9: GitHub CI and Obtainium
**Read:** Design 8.
1. Check the whole git history for keys, SSIDs and personal data.
2. **Ask the owner** for a licence. The repo is `mirageloop/castaway`, public, created early.
3. Add `ci.yml` and `release.yml`.
4. Give the owner commands to add the signing key as secrets. They run them.
5. Tag `v0.9.0`.

**Done when:** the release has an APK, its signer matches the kraal build, and Obtainium updates over the F-Droid install without a reinstall.

### [ ] Session 10: Real setup test and 1.0
**Checkpoint C, owner's choice: this wipes the Chromecast's settings.**
1. Before resetting: the compatibility check passes, a computer with the guide's commands is ready, and the Wi-Fi password is at hand.
2. The owner resets the device and runs the wizard; try a wrong password first, then the right one.
3. If it fails, collect the report, recover with the desktop method, then fix and add a fakecast case.
4. Update the README with the tested phone, firmware and result; tag `v1.0.0`.

**Done when:** the real Chromecast is back on Wi-Fi using only the app. If the owner would rather not reset, release as 0.9.x with setup marked untested on real hardware.

## Session log

| Date | Session | Result | Notes for next session |
|---|---|---|---|
| 2026-12-31 | 1 | Done except publishing. Signed APK builds and opens on the emulator (API 37); tests and lint pass. Versions are in `gradle/libs.versions.toml`; lifecycle is 2.10.0 because 2.11 needs compileSdk 37 | Publishing waits for `io.github.mirageloop.castaway` in `android.publish.packages`, then run `scripts/release.sh --publish`. Owner to back up `~/.config/castkeeper`. In a new env run `scripts/kraal-java-ca.sh` first. The flake's `android` shell is untested. `validateDistributionUrl=false` in the wrapper because HEAD requests get a 401 here; the checksum still applies. If adb hangs, run `kraal vm wait phone`. `.git/config` is read-only in the env, so the owner adds the `origin` remote on the host; until then push to `git@github.com:mirageloop/castaway.git` directly. SSH needs GitHub's host keys in `~/.ssh/known_hosts`. Next: session 2 |

---

# Verification of the whole project

Unit tests in `core`, fakecast flows on an emulator every session, then checkpoints A (compatibility), B (remote) and C (real setup). Only C proves the main feature end to end.
