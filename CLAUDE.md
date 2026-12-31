# Castaway

Android app that sets up and controls a Chromecast locally, without Google Home.

- `docs/DESIGN.md`: what it does, protocols, decisions. Update it when the code has to differ.
- `docs/RUNBOOK.md`: the work, split into sessions, with a log. Read the last log entry first; add one at the end.

## Safety

The owner's Chromecast works and is hard to set up again. Never send a factory reset, forget-network
or connect-Wi-Fi request to a real device unless the owner asks for it in this session. Use `fakecast`.

The repo is public: github.com/mirageloop/castaway. Check for secrets and personal data before pushing.

## Build

    ./gradlew test lint assembleDebug     # everything; add --rerun-tasks only if caching is suspect
    scripts/release.sh                    # signed APK; --publish sends it to kraal's F-Droid repo

- In a kraal env, the SDK comes from `kraal.nix` and the JDK from the flake. If Gradle can't
  download anything ("PKIX path building failed"), run `scripts/kraal-java-ca.sh` once.
- Without kraal on NixOS: `nix develop .#android`.
- The release key is in `~/.config/castkeeper/` (the app's first name), never in the repo. Don't regenerate it: kraal and
  Android both refuse updates from a different signer.
- Debug builds have the id suffix `.debug`, so they install next to the published app.

## Modules

- `core`: plain Kotlin, no Android imports. Protocol code and its tests.
- `app`: Android UI and platform code.
- `fakecast`: a pretend Chromecast for tests and emulator runs. Emulators reach it with
  `adb reverse tcp:PORT tcp:PORT` and the address `127.0.0.1`.
