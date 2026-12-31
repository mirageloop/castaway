# Castaway: design

## 1. Context

Google Home no longer sets up the owner's Gen 1 Chromecast (H2G2-42). The device still works, and has a local setup API that the [EMCOT guide](https://emcot.world/How_To_Connect_a_Gen_1_H2G2_42_Chromecast_Without_Google_Home) drives by hand with curl and Node. Castaway does those steps from a phone and adds the useful local parts of Google Home.

**Decisions made:** Gen 1 is the target, other models best effort and labelled untested. Android 10+. Management, remote and casting all included. Delivery through kraal's F-Droid repo first, then GitHub CI releases for Obtainium.

**Constraints**
- The owner's Chromecast currently works. **Nothing may reset it or change its Wi-Fi without the owner choosing to in that session.**
- No Google account, Play services, analytics or backend.
- Write from scratch. [localst](https://github.com/Procsiab/localst) shows no licence and the [H2G2-42 scripts](https://github.com/joshmadison/Chromecast_H2G2-42) are AGPL: use them for protocol facts, copy no code.

**Not included:** YouTube/Netflix browsing (their own apps still cast), screen mirroring, transcoding, Assistant, speaker groups, iOS.

## 2. Features

| Area | Behaviour |
|---|---|
| **Setup wizard** | Join hotspot, pick network from the Chromecast's own scan, enter password and optional name, send, confirm it's on the home network |
| **Devices** | Discovery plus manual IP. Model, firmware, IP, MAC, signal, uptime where available |
| **Manage** | Rename, reboot, view/forget saved networks, reporting opt-out, factory reset |
| **Remote** | Now playing, play/pause, seek, stop, volume, mute, whichever app started it |
| **Cast** | URL or phone video/audio/image; share-sheet target |
| **Slideshow** | Chosen phone photos on a timer, a stand-in for ambient mode |
| **Compatibility check** | Read-only: which endpoints answer, whether the key is usable, whether scanning works. Indicates if setup should work later, without a reset |
| **Diagnostics** | Copyable report with MAC, SSIDs, IDs and keys redacted |

**Name and running joke:** the app is called Castaway, after the film. Wilson appears twice, and only where it can't confuse anyone: fakecast calls itself "Wilson", and when no Chromecast is found the empty screen says "WILSON!" above the plain explanation and next steps. Never in error messages, confirmations or anything about resetting.

## 3. Architecture

Kotlin, Compose, Material 3, coroutines. minSdk 29, compile/targetSdk 36. Package `io.github.ryanmwright.castaway`.

```
/work
  kraal.nix            env resources, Android SDK, aapt2 override, test phone
  flake.nix            JDK (default shell); `android` shell adds the SDK for use without kraal
  CLAUDE.md            points to docs/, build commands, safety constraint
  docs/                DESIGN.md, RUNBOOK.md
  core/                plain Kotlin, no Android imports
    setup/             SetupClient, PasswordEncryptor, models, CompatibilityCheck
    cast/              CastMessage (codec), CastChannel, ReceiverController, MediaController
  app/
    net/               HotspotConnector, DeviceDiscovery
    media/             MediaServer, CastService
    ui/                devices, wizard, manage, remote, cast, slideshow
  fakecast/            fake Chromecast, runnable and used by tests
  .github/workflows/   ci.yml, release.yml
```

`core` receives a connection/socket factory, so Android can bind traffic to a specific `Network` while tests use loopback. State lives in ViewModels exposing `StateFlow`. Small dependency list: AndroidX, Compose, coroutines, kotlinx.serialization. No DI framework.

## 4. Setup protocol

Base: probe `https://IP:8443`, then `http://IP:8008`. Hotspot IP: `192.168.255.249`. Paths are under `/setup/`.

| Operation | Request | Notes |
|---|---|---|
| Info | `GET eureka_info` | Includes `public_key`. All other fields optional |
| Scan | `POST scan_wifi` | Fall back to GET, as the guide uses |
| Results | `GET scan_results` | Poll every 2 s, up to 30 s. Entries: `ssid, wpa_auth, wpa_cipher, signal_level, ap_list` |
| Connect | `POST connect_wifi` | `{ssid, wpa_auth, wpa_cipher, enc_passwd}` |
| Save | `POST save_wifi` | `{"keep_hotspot_until_connected": true}`, immediately after connect |
| Rename | `POST set_eureka_info` | `{"name": …}` |
| Opt out | `POST set_eureka_info` | `{"opt_in": {"crash": false, "stats": false}}` |
| Saved networks | `GET configured_networks` | Entries include `wpa_id` |
| Forget | `POST forget_wifi` | `{"wpa_id": n}` |
| Reboot | `POST reboot` | `{"params":"now"}` |
| **Factory reset** | `POST reboot` | `{"params":"fdr"}`. Separate method, never a parameter of reboot |

**Rules**
- **Encryption:** RSA PKCS#1 v1.5 over UTF-8 bytes with no newline; single-line base64. The key is base64 PKCS#1 DER, so wrap it in a SubjectPublicKeyInfo header for Java's `KeyFactory`. Accept PEM or SPKI too.
- **Network values:** use `wpa_auth`/`wpa_cipher` from the scan. For a manually typed hidden network default to 7/4 (WPA2-PSK). Open networks omit `enc_passwd`; mark untested.
- **User-Agent:** set a plain `Castaway`. The H2G2-42 scripts report 404s on POSTs with browser-style values, and Android's default is one.
- **TLS:** self-signed certificates accepted in this client only, max TLS 1.2, certificate pinned for the session. First contact is unauthenticated, so say in the README that setup should be done somewhere trusted.
- **Retries:** never automatically resend connect, forget, reboot or reset. Save may be retried once if it gets no reply.
- **Result types:** `Ok`, `Unsupported` (401/403/404), `Unreachable`, `Rejected(status)`, `BadResponse`. `Unsupported` disables just that feature.

### Wizard states

```
Intro -> JoinHotspot -> ReadInfo -> Scanning -> PickNetwork -> EnterPassword
      -> Sending -> Verifying -> Done | WrongPassword? | NotFound
```

- **Verifying:** the connection dropping after save is normal. Watch the hotspot for up to 60 s, then release it and search the home network for up to 60 s, matching on device ID and otherwise on name.
- **Hotspot still up and device not on Wi-Fi:** "The password is probably wrong", return to EnterPassword.
- **Neither found:** check both networks, offer manual IP. Never claim success without seeing the device.
- **Network missing from the list:** explain that Gen 1 supports only 2.4 GHz and can't join WPA3-only networks.

## 5. Android details

- **Hotspot:** `WifiNetworkSpecifier`, SSID prefix `Chromecast`, INTERNET capability removed. Open every setup connection on the returned `Network`; unregister the callback to go back to home Wi-Fi. If a device was renamed, let the user type the SSID. **Fallback:** the user joins in system settings and the app requests the Wi-Fi network without needing internet.
- **No location permission:** the network list comes from the Chromecast, so the app never reads the phone's scans or SSID.
- **Discovery:** `NsdManager`, `_googlecast._tcp`; TXT `fn` name, `md` model, `id`. Resolve one at a time. Remember manual IPs.
- **Permissions:** `INTERNET`, `ACCESS_NETWORK_STATE`, `CHANGE_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `CHANGE_WIFI_STATE`, foreground service (`connectedDevice`), `POST_NOTIFICATIONS` (optional at runtime). Files come from the system picker, so no storage permission.
- **Android 17+:** stay on targetSdk 36. Moving to 37 needs a check of the local-network permission rules.
- **Cleartext** is allowed because device IPs can't be listed in advance.
- **Secrets:** Wi-Fi password only in memory, never logged; `FLAG_SECURE` on that screen; backups disabled.

## 6. Cast protocol

TLS socket to port 8009, self-signed accepted. Each message is a 4-byte big-endian length plus a protobuf `CastMessage`, max 64 KiB:

| Field | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| | version (0) | source_id | destination_id | namespace | payload_type (0 = text) | payload_utf8 |

Namespaces are `urn:x-cast:com.google.cast.` plus `tp.connection`, `tp.heartbeat`, `receiver`, `media`.

1. `CONNECT` to `receiver-0`; `PING` every 5 s and answer pings; treat 15 s of silence as disconnected.
2. `GET_STATUS` gives the running app, `transportId`, `sessionId` and volume.
3. `CONNECT` to the `transportId`, then media `GET_STATUS`, `PLAY`, `PAUSE`, `SEEK`, `STOP`.
4. To cast: `LAUNCH` app `CC1AD845` (Default Media Receiver), wait for its transport, then `LOAD`.
5. Handle `LAUNCH_ERROR`, `LOAD_FAILED`, `LOAD_CANCELLED`, `INVALID_REQUEST`. Match replies by `requestId`, 10 s timeout.

The app skips Google's device authentication, so the certificate expiry behind the 2025 outage shouldn't block it. **Risk:** the media receiver is hosted by Google, so casting media and slideshows stop if it's withdrawn. Setup and management don't depend on it.

**Phone files:** `MediaServer` binds to the Wi-Fi address on a random port, serves only chosen files under a random token, supports `GET`, `HEAD`, `Range` and CORS, and stops with the session. Gen 1 baseline is H.264/AAC MP4 up to 1080p30, VP8 WebM, MP3, JPEG and PNG; warn about HEVC, AV1 and 4K, but allow trying.

## 7. fakecast

A JVM program implementing 8008, 8443 (self-signed) and 8009. It decrypts `enc_passwd` and checks it against an expected password, which proves encryption end to end. Switches: HTTP only, HTTPS only, GET-only scan, 401/404 per endpoint, drop connection on save, wrong password, slow scan, malformed JSON, media load failure. It records requests so tests can assert that nothing destructive was sent.

Emulators can't reach this VM directly, so use `adb reverse` for the three ports and enter `127.0.0.1` in the app. For phone files, `adb forward` lets fakecast fetch from the app's server. Emulators can't exercise the real hotspot join.

## 8. Signing and releases

- **One release key** for both channels, so moving from F-Droid to Obtainium doesn't need a reinstall. Stored outside the repo; the owner backs it up. kraal pins the first signer it sees, so **the first publish must already use this key**.
- **`versionCode`** = minutes since the Unix epoch, passed as a Gradle property. `versionName` from the git tag.
- **CI:** `ci.yml` runs tests, lint and a debug build. `release.yml` runs on `v*` tags, signs from GitHub secrets, attaches the APK and its SHA-256 to a Release. Actions pinned to commit SHAs; the signing job never runs for pull requests.

## 9. Risks

| Risk | Response |
|---|---|
| Firmware lacks or blocks an endpoint | Compatibility check on the real device in Session 3, before building on it |
| Hotspot join varies by phone | Manual-join fallback |
| Setup fails on real hardware | Desktop method from the guide stays documented as a fallback |
| Lost signing key | Owner's backup in Session 1 |
| kraal refuses the package | Owner adds it to the host config; meanwhile sideload the APK |

