# Changelog

## [Unreleased]

### Fixed

- A STOP that was not confirmed stays on the sign-in screen when the session ends by force.
- The robots of a session are forgotten on signing out and on signing in, so another server never receives their numbers.
- The STOP button of the selected robot is always available.
- A jog button held down stops repeating after a stop or when it is switched off.

## [0.4.5] - Separate pause and continue, and the global stop by its name

### Fixed

- **PLAY is off while a trajectory runs.** Paused, the panel offers "Start from point 1" (always asked) and "Continue" (long press), so PLAY no longer takes a paused arm back to its first point without a question.
- **Two taps on PAUSE no longer set the robot moving again:** pause and continue are two separate buttons.
- **The questions of PLAY and HOME, and the Control tab, name the combined robots** that will move too.
- **A global stop is called by its name** instead of "safe mode": a fixed notice stays while it is in force, and an administrator can release it from the panel after a question.
- The shared package is the release 0.8.0.3 of the SDK.

### Added

- Pictures of four screens in the README, in the eight languages, drawn with invented data.
- A workflow that draws the screens of the panel with invented data (`test/screenshots_test.dart`, skipped in every other run).

- READMEs: the safety note says which real machines motion commands have moved (a 3D printer and a pick and place machine, not a CNC or a laser).

### Changed

- The README in all eight languages states that the list of actions includes the flash with a signed update manifest, off by default.

## [0.4.4] - Global STOP tests and SDK 0.8.0.2

- The recorded server answers used by the tests are the current ones of the SDK.

### Added

- Test the global STOP buttons and the result banner.

### Changed

- **The vendored server answers and generated client are refreshed from the SDK:** `test/fixtures/server-answers.json` and `lib/generated/hydra_server_client.dart` now also describe `GET /api/admin/operator-pin` and `POST /api/admin/operator-pin/reset`, as `tools/sync_sdk_answers.py` and `tools/sync_sdk_client.py` copy them (only additions; the app does not call these routes yet).
- The lock of the shared tools records the current text of `tools/status_lights.py` and `tools/universal_readme_check.py`.
- The name and e-mail of the author are now in the file headers.

- **The SDK is pinned to its release 0.8.0.1:** every reference to HYDRA-UMC-SDK in this repository (dependency pins, workflow downloads and the lock file where there is one) names the tag v0.8.0.1.
- **The coverage floor leaves a margin of one point (80 %):** the run counts a few lines more or fewer from one run to the next (between 3279 and 3281 of 4049, about 81 %), so a floor at exactly 81 % failed a run that changed nothing. The floor goes up again when the tests have a point to spare.

- **The shared project tool and validator are refreshed:** `doctor` counts a CHANGELOG note written right under the version heading, and the ecosystem release check reports a clear problem when `repositories` is not a list.

## [0.4.3] - Routes of the Android app update, a higher coverage floor, more tests and no scheduled workflows

- **The README is regenerated from its source:** the iOS app is listed as SwiftUI in the related repositories, in the eight languages.

- **The coverage floor goes from 55 to 81 %:** the tests reach 81 %, so the floor now holds what is already tested.

- **More tests for the camera frame finder and the safety service client:** the last whole JPEG frame of a stream (no markers, an unfinished frame, several frames at once) and every answer of the safety service (no verdict yet, a missing or wrong token, other statuses, a body that is not a verdict, an unreachable service, the header of the token).

- **The shared tool lock no longer names the removed workflow:** `tools/shared_tools.lock.json` drops `dashboard-dispatch.yml`, which is not part of the repository any more.
- **`pubspec.lock` records the commit of the SDK tag:** the resolved commit of `v0.8.0.0` is the one the tag names.

- **No workflow runs on a timer any more:** the scheduled triggers (and the notice sent to the central dashboard, where there was one) are removed, so GitHub Actions only works on the software of this repository when it changes or when a person starts it.

- **The copy of the server client and of the recorded answers has the routes of the update of the Android apps** that the SDK declares. Nothing changes on the screen.

## [0.4.2] - Sync with the server and SDK 0.8.0.0

- **The SDK is pinned to its release 0.8.0.0:** every reference to HYDRA-UMC-SDK in this repository (dependency and workflows) names that tag.

- **The recorded answers of the server include the update from an uploaded file**, as the SDK contract now declares it; nothing the app does changes.

- The server client and the recorded server answers now include the declared tool turn of a language model (a route that is off by default on the server); until the next SDK release the continuous integration fetches that SDK commit.
- **The password field of the sign-in has an eye:** it shows what was typed and hides it again (hidden by default, label in the eight languages). A test covers it and a new check (tools/check_password_eye.py, run by its own workflow) fails when a hidden field without an eye is added.
- The server client and the recorded server answers now come from SDK 0.7.9, and the continuous integration fetches that tag.

## [0.4.1] - The remembered language is kept by the shared keeper of the SDK

- The server client and the recorded server answers now come from SDK 0.7.8, and the continuous integration fetches that tag.

- **The remembered language is kept by the shared keeper of the SDK:** the app takes HYDRA-UMC-SDK v0.7.7 and drops its own copy of the language preferences; the saved choice and its key are the same.

## [0.4.0] - STOP reachable above dialogs and the generated API client

- **The STOP button can be pressed with a dialog or a menu open:** a modal window lays a barrier over the whole screen, the STOP of the top bar included, so a first press only closed it or did nothing. While one is open the global STOP is now drawn above everything, where the one of the bar is, with what it did at the bottom, and no dialog reaches that corner. New `test/stop_guard_test.dart`.

- **The shared API client sees the headers of the answers of the server:** the HTTP transport of the panel dropped them, so `header()` of an answer was always empty (an `ETag`, the `Retry-After` of a refused request); they are passed on now, as the other Flutter app does. No screen of the panel reads one today. Test.

- **Reserving and releasing a robot go through the generated client of the SDK:** `POST /api/robot/{id}/claim` and `POST /api/robot/{id}/release` keep the same request (token, controller id, `If-Match`) and the same errors; an answer without the shape of the contract is now a `HydraApiException`. A server that sends no revision, and the release of a robot that was never reserved (no history), are still accepted.
- **The vendored files follow the SDK contract again:** the SDK is pinned to its newest release and the vendored server client and server answers now include the routes of the watch release notice, so the nightly family check finds no drift.
- **The reservations and the safety limits of a robot go through the generated client of the SDK:** `GET /api/claims` and `GET /api/safety-limits` are no longer written by hand; an answer that does not have the shape of the contract is a `HydraApiException`, and an older server without the safety route still answers null. New `test/typed_claims_limits_test.dart`.

## [0.3.9]

- **The SDK is pinned to its newest release and the generated server client follows it:** the vendored client now includes the route that issues new recovery codes of the second factor and the confirmation proof, and the continuous check compares it with the pinned release.
- **The vendored server answers follow the SDK contract again:** they now include the answers of the route that issues new recovery codes of the second factor, so the nightly family check finds no drift.

- **A new sign-in no longer forgets that the server spoke TLS, and a pinned certificate is never traded for plain http:** signing in to the saved server (or to one the list already probed over TLS) starts on https and does not go back to plain http, and with a certificate fingerprint set a host outside this machine is never reached over plain http whatever the plain-http switches say.

- **The "Require a release signature" switch says what it does here:** this app only announces new versions and downloads nothing, so the text of the switch, in the eight languages, now says it has no effect in this app instead of promising a check.

- **An appliance panel never sends the token of its device to another host:** a connection saved earlier for a server that is not on this machine is not restored in appliance mode, and the sign-in with the device token is only tried against this machine's own server. A test covers the restore.

- **The camera view uses the app's own HTTPS client:** it used a plain client, so a server with a pinned or self-signed certificate that the rest of the app reaches could not show its camera pictures; it now goes through the same client as the other calls.

- Build version synchronized with `hydra-umc.project.json` and the repository-native version source.

## [0.3.8]

- **The settings file of the panel lives in a directory of the panel, and the account of the panel is proved able to read it:** the panel runs as `hydra-dsi`, which cannot enter the shared `/etc/hydra-umc` (mode 0750, group of the agent), and the app takes a settings file it cannot read for no file, so `/etc/hydra-umc/dsi.conf` was ignored without a word (the defaults, every optional feature off). The unit asks systemd for `/etc/hydra-umc-dsi` (`ConfigurationDirectory=`, mode 0750), `HYDRA_DSI_CONFIG` and the default path of `panel_config.dart` point to `/etc/hydra-umc-dsi/dsi.conf`. `kiosk/dsi_config.sh` (installed as `/opt/hydra-umc-dsi/dsi_config.sh`): `prepare` (root, first `ExecStartPre`) makes the directory mode 0750 with the group of the account and copies the file of the earlier place once, never overwriting, never deleting; `check` (the account, second `ExecStartPre`) refuses to start when the directory cannot be entered or a file that is there cannot be read. `install_kiosk.sh` runs both, `check` as the account before it installs the unit, and ends with status 4 (`DSI_CONFIG=REFUSED`) when the account cannot read the file. The shared `/etc/hydra-umc` is never changed. `tools/verify_kiosk_screen.py` gains the tests of the two commands and of the order in the installer. Not run on a CM5.

- **Simulation of a server that goes wrong and comes back:** `test/outage_simulation_test.dart` (4 tests) plays the network with a stand-in: the connection is cut, the server answers 503 or 504, a page that is not JSON or an expired session, in an order drawn from a fixed seed. Every fault reaches the caller as an error and never as a silent success, the global STOP is never reported as done while the server is wrong and is answered once it is back, and after fifty failed calls the first good one is answered. The evidence level is `simulator`; the same outage on a Compute Module 5 with its panel stays pending (the bench steps are in `docs/BENCH_TESTS.md`).

- **The SDK pin moves to `v0.7.1` and the recorded server answers and the generated server client are the ones of that release:** the answers of the voice, claims, safety-limits and audit routes are new, and `tools/sync_sdk_answers.py --check` and `tools/sync_sdk_client.py --check` pass again.
- **The SDK pin is `v0.7.1` and the app sends its first requests through the generated server client:** `pubspec.yaml`, `pubspec.lock` and the workflow point at the tag. `lib/generated/hydra_server_client.dart` is the client the SDK generates from the server contract (classes with fields, `fromJson` and `toJson`); `tools/sync_sdk_client.py --check` keeps it identical to the SDK file and runs in the CI. `network/generated_transport.dart` carries its requests over the HTTP stack of the app, so the pinned TLS policy, the listen-only gate, the renewal of an expired session, the headers and the distinct errors of the server stay as they were. The restart of the services, the restart of the Compute Module and the service actions of the ecosystem (`POST /api/admin/restart`, `/api/system/reboot` and `/api/ecosystem/service/{unit}/{action}`) are the first batch; an answer that does not fit the contract is a `HydraApiException`. STOP and the sign-in stay written by hand on purpose, as do the requests that need a binary body, a text answer or the response headers (the transport refuses those with `UnsupportedError` until it carries them); `docs/rest_routes.json` lists the routes still written by hand. 10 tests in `test/generated_transport_test.dart`.
- **Listen only comes from the shared app package:** `network/listen_only_gate.dart` only names `ListenOnlyGate` of the SDK package now, so the display app no longer keeps its own copy of the rule (what may leave while the mode is on, the 423 refusal, the per-server list and the dimming). The panel inherits the per-server list from the package and keeps its own wording of the refusal. Behaviour is unchanged; the tests of the gate still run against the transport of the app.
- **A notice of a newer version, off by default:** a settings switch "Tell me about new versions" and, while it is on, a button that reads the public list of releases of this app and says whether a newer stable version exists, with the address of its page. The trust decisions (not a draft or pre-release, a stable tag newer than the installed version, HTTPS) are the shared `evaluateReleaseFeed()` of the SDK package, the same as the Android app. Nothing is read from the network until the person turns it on and asks, and nothing is downloaded or installed (this app publishes no installable file). The six texts are in the eight languages; the tests cover the rules, an unreachable feed, the switch and the texts.
- **The SDK pin and the shared tools are up to date:** the SDK dependency names the newest release tag, and the shared tools are the canonical copies again.
- **The common words of the apps come from the SDK:** the eight ARB files carry the `common<Id>` entries that `tools/i18n_common.py render arb` writes (100 words in all, written once in HYDRA-UMC-SDK), and the own keys that said exactly the same word in the eight languages (40 keys) are gone: the screens read the common entry instead. `tools/extra_checks.py` checks that the entries are the ones of the SDK when the SDK is at hand; the keys that differ in form or in meaning (capitals, a longer wording) or that the interface specification names stay as they are.
- **A downloaded release can be checked against its signature, with a switch that is off by default:** the shared app package of the SDK (`v0.6.5`) applies the digest rule of the Android app (the `sha256:` digest of the release feed must match the bytes; a feed without one cannot be compared) and, only when the new settings switch "Require a release signature" is on, also the Ed25519 signature of the release (`<asset>.sig`, base64, over the exact bytes) against the pinned public key of the releases; a missing, malformed or invalid signature is refused. Ed25519 and SHA-512 are plain Dart in that package (no platform code; `update/release_verifier.dart` only names them for the app) and the switch is kept in the preferences (`hydra_require_release_signature`). Nothing changes while the switch is off. The package tests cover SHA-512 at the padding limits, RFC 8032, a signature made by the Python reference of the firmware tools and keys made at run time; the app tests cover every verdict, the switch and its eight languages. The shared package and its contracts are pinned to `v0.6.5`.
- **The dashboard shows the live progress of a CAN flash cycle:** the server pushes `canota_progress` (phase, pages sent and total, percent, reason of a failure) to every connected administrator while a board is flashed, and the panel ignored it. A card above the robots now shows the phase, a bar with the percent, the pages while the image is sent and the reason when the cycle fails; it clears when the socket closes, and a message with a phase the panel does not know leaves what is shown as it was. It is read-only: the panel starts no flash. The reading lives in the shared Dart package of the SDK and the texts are in the eight languages. Tests: the view model, the card and the delivery through a real local socket (`test/can_ota_progress_test.dart`, `test/can_ota_socket_test.dart`). Same as the Android and iOS apps.

- **The TLS rules come from the shared app package:** the settings (HTTPS first, plain HTTP only when allowed, pinned fingerprint, custom CA), the clients built from them and the reading of a server certificate were a copy of the package of the SDK, line for line; they now come from it, and the app only keeps where the settings are stored (the preferences of the display). Same keys, same behaviour.
- **The search for servers on the network comes from the shared app package:** the mDNS query and the sweep of the local subnets now run in the SDK package, and the app only supplies the probe that reads `GET /api/hydra-info`; the scan dialog and its result are unchanged, except that a server found by the mDNS query that answers over HTTPS alone is now recorded as such, as the sweep already did. Tests: the probe turns a server answer into the server record, anything else or no answer into nothing, and leaves the client of a sweep open (`test/discovery_probe_test.dart`).
- **The shared app package and the contracts of the SDK are pinned to `v0.6.4`, and the tests replay its newest server answers:** `pubspec.yaml`, `pubspec.lock` and the workflow point at the tag; the package now carries the reading of the digest of a release asset and the live progress of a CAN flash cycle, ready for the screens that need them, and the recorded answers include the last health frame of a controller board (`GET /api/ecosystem/node-health`).

- **The vendored server answers and the stand-in server are the ones of the current SDK:** the copies the tests replay now equal the files the SDK generates from the server inventory, including the routes of the program updates.

- **The shared tools and the CI jobs have time limits:** the project tool, the validators and the build test pass a timeout to every child process (`HYDRA_UMC_GIT_TIMEOUT_S`, 120 s by default, and `HYDRA_UMC_COMMAND_TIMEOUT_S`, 3600 s by default; a value that is not a positive number means the default), and the baseline and notify jobs of the workflows carry `timeout-minutes`, so a stuck step ends with a message instead of holding a runner.
- **A test of the remembered language and a coverage floor:** the saved language comes back as its own locale for each of the eight shipped languages, saving nothing removes the override and a code the app does not ship is ignored. The coverage step of the CI now keeps a floor at the measured value (55 % of the lines).
- **A parity test for the eight language files and the command contract:** the keys, the placeholders and the locale of the eight ARB files are compared with the English one, no text may be empty, and the generated command contract (commands, numbered and continuous ones, limits and the HOME/RESET rules) is compared with the JSON it comes from.
- **The CI measures the coverage of the tests:** the Flutter test run writes the coverage and a step prints the lines covered by each file and the total (report only, no floor yet); the floor will be fixed with the measured number.
- **A read-only server is told apart from a robot in safe mode (text in the eight languages):** a 423 `server-read-only` now reads "The server is in read-only mode: the command was not sent. Only STOP and the safe-mode disable go through. An administrator can switch it off." instead of the safe-mode sentence of a single robot. The wording and the mapping are in place; they take effect with the SDK release that carries the new error kind (until then the old sentence is shown). `test/server_read_only_text_test.dart` and a case in `test/robot_view_model_safe_mode_test.dart`.

- Build version synchronized with `hydra-umc.project.json` and the repository-native version source.

## [0.3.7] - The display interface shared with the STM32H757 firmware, the optional PIN pad and camera thumbnail, listen-only mode and the device token sign-in

All notable changes to this project are documented here.

- **Widget tests of the audit dialog:** 6 tests against a real local server (a recorded line, the check of the chain when asked, the filters that ask the server again, an empty record, a record the server keeps off, a refusal shown as a sentence); no behaviour changes.
- **Widget tests of the server options dialog:** 5 tests against a real local server (a row for every option the server sends, the one it fixes cannot be switched, save is off until something changes, a change that lowers a protection asks first and sends nothing when refused, a refusal of the server shown as a sentence); no behaviour changes.
- **The shared screen data points the signals of the Jetson at the frames of its link (`docs/ui/`):** the copy of the display interface data now names the status and camera picture frames of the SPI link (defined in HYDRA-UMC, in simulation) instead of pending contracts. Nothing ran on a display or a Jetson.

- **The shared screens gain the optional PIN pad, a camera thumbnail and the landscape-only rule (`docs/ui/`):** the data of the display interface now has a modal PIN pad screen opened by the banner (the PIN is optional and off by default, and STOP never asks for it), a still camera thumbnail instead of nothing, and a closed schema that allows only the landscape orientation; the parity test checks that the new texts linked to this app (`lockTitle`, `lockHint`, `pinPadOk`) are the same in every language and that the PIN pad has its counterpart here (`lib/ui/widgets/pin_pad.dart`). Nothing ran on a display.

- **Tests of the words of the connections and server options dialogs:** 6 tests that read every kind of client, action, failure, "ago" unit, protection that is lowered and source of an option in the eight languages and check that none is empty or repeated; no behaviour changes.
- **Tests of the PIN dialogs:** widget tests of `askPin`, `setNewPin` and `confirmCurrentPin` on the pad (title, hint and error, the digits returned, cancel, a PIN that is too short, two different entries, the tries left after a wrong PIN, no PIN set); no behaviour changes.
- **Translations read again:** the new platform text reads naturally in Chinese and Portuguese (technical term for a hung machine, one gender for the Jetson, punctuation).
- **The screens and texts of the display interface are shared with the firmware of the STM32H757 (`docs/ui/`, `tools/sync_ui_spec.py`, `test/ui_spec_parity_test.dart`):** the data of the screens and the eight languages of the interface that will run on the controller are kept here as a copy of the HYDRA-UMC files; a test checks that a text claimed to be the same as one of the app is, in every language, that every screen of the panel has a screen of the app (the alarms screen is the panel's own) and that the STOP button is on every screen of the panel. Nothing ran on a display.


- **README: today's role and the target role:** the description says that the app runs on the touch display of the CM5 pilot bench today and that, in the target design, the DSI display hangs from the STM32H757 (which is meant to run the whole interface) while the Jetson hosts vision, AI and the server; it is a design and the app stays the one of the pilot bench.
- **README: the platform statement:** the description says what this project serves today (the CM5 pilot bench) and that the target platform of HYDRA-UMC, an NVIDIA Jetson Orin NX 16 GB, is a design that has not been built or tested.
- **Listen-only mode (off by default):** a switch in Settings makes the panel show the robots and their data without sending any command. While it is on, the jog pad, the speed and acceleration sliders, valves and pumps, PLAY, PAUSE, the enable of a robot, HOME/RESET and the vision switch are disabled and a banner on the Control tab says so; the view model also drops every command except STOP and the safe-mode disable, whatever screen asks for it, because refusing a stop would be the unsafe side. The choice is kept across restarts. Texts in the eight languages; 4 tests. The same switch also refuses, at the door of the network, every other write to the server (settings, push and presence registration, files) with a 423 that never leaves the panel, except STOP and the sign-in (`network/listen_only_gate.dart`, 3 more tests).

- **An appliance panel can sign in with the token of its own device (off by default):** `device_token_file` in the settings file names a file (readable by the panel account only) that holds the token an administrator of the server issued for this screen. In appliance mode the panel exchanges it for a short sign-in with `POST /api/device/login` at start-up when no session was saved, and again whenever the session cannot be renewed with its refresh token, so nobody types a password at an unattended screen. A refused token (revoked, expired, wrong, or the server's device tokens switched off) leaves the panel signed out and the person can still sign in by hand. `test/device_sign_in_test.dart` covers the key, the sign-in, the cases where nothing is tried, a refused token and the fall-back from a refused refresh token (5 tests).

- **Each card of the System tab listens to its own readings:** the safety, ecosystem and tool arms cards were redrawn whenever any of the three was read or an action ran; each now follows a counter of its own that goes up only when what it draws changes (and the age limit of the safety verdict from the settings). `selector_rebuild_test` has one more test that bumps each counter and checks that only that card is redrawn.

- **The sign-in screen listens to the fields it draws, not to the whole view model:** it is redrawn when the panel layout, the keyboard setting, the address of a pairing or the last error change, and no longer for the metrics tick or the robots; `test/selector_rebuild_test.dart` checks both directions (1 more test; 373 in all).

- **The global STOP is tested to be on screen where robots are driven:** `test/stop_presence_test.dart` (2 widget tests) checks that the Control tab carries the large global STOP once a robot is selected and that the main screen carries the one of its bar, with or without a robot.

## [0.3.6] - The control screen is redrawn only for what it shows (a first step of the selectors): it used to listen to the whole view model, so every reading of the server's load and every change of anything else redrew the jog pad, the sliders and the buttons. It now lis

- **The control screen is redrawn only for what it shows (a first step of the selectors):** it used to listen to the whole view model, so every reading of the server's load and every change of anything else redrew the jog pad, the sliders and the buttons. It now listens to one text that holds exactly what it draws or decides from (the robots, the reservations, the limits and the arming of the jog, the requests under way, the switches of PLAY and HOME/RESET, the role and the state of the STOP), so a reading of the load redraws nothing, and each of those changes still redraws it. `test/selector_rebuild_test.dart` counts the widgets Flutter rebuilds for the readings and for nine changes that must redraw the screen (1 more test).

- **The reservation panel is tested to never show a value that is no longer true:** `test/access_panel_fresh_data_test.dart` (5 widget tests) changes, after the panel is drawn, every field of the view model that it reads (the list of reservations and so who holds the robot, a request on the wire, the limits of the model and the jog arming, the countdown of the arming with the clock of the screen, the list shown and the conditional-write mode) and checks that the new value, and the state of every button, is on the screen at once. This guards the move of the control screen to selectors that listen only to what each part draws, which stays to do.
- **The backlight is tested against a made-up sysfs folder:** `BacklightControl` takes the folder of the backlight class (default `/sys/class/backlight`) so a test can point it at a temporary one; a driver that reports no range or a range of zero is no longer driven, and 8 new tests cover the percentage of the reported range (255 and 31), the clamping at 0 and 100, a missing or empty folder, a host that is not Linux, an unreadable or zero range, a brightness file that cannot be written, the cached device and the day/evening/night schedule. The panel itself is still to be tried on a real screen.

- **A tool arms card in the System tab (off by default):** `tool_arms_panel = on` in the settings file adds a read-only card that lists, from `GET /api/tool-arms`, which URTC tools are armed, with the report's author and age, the dangerous rows first. An old report is never drawn as safe: an armed tool with a stale report is a warning, a disarmed one is unknown, and a row also turns stale when it grows older than the time to live of the reports while the panel shows it. A missing route (404), a server without the safety service (502/503/504), a refused session (401/403) and an answer outside the closed shape of the contract read "not available" and never an empty list, and a reading that fails drops the list it had. The texts are in the eight languages and `tests/tool_arms_test.dart` covers the strict reading, the stale rules, the failures and the texts.

- **The kiosk is checked on a virtual screen by a manual workflow:** `kiosk-headless.yml` starts cage (the compositor of the panel's unit) and weston headless at the panel's size in a Debian trixie container, reads the output back, and runs `udevadm verify` on the backlight rule and `systemd-analyze verify` on the unit. No GPU, seat or DSI panel is involved, so the run on the board stays pending.

- **The HTTP client talks through the shared package of the SDK:** `HydraApiClient` extends the shared `HydraApiCore` over a small `PackageHttpTransport` adapter and keeps its public API; it now numbers its motion commands and renews an expired session like the iOS app (the renewal needs an owner that sets `tokenRenewer`). The error type (`HydraError`), the connection history (times are milliseconds with `DateTime` views; `ConnectionHistory.agoDates` replaces the date form of `ago`), the server access options and the preferences (`ClientPrefs`, `AuthPrefs`) come from the same package, with this app's own wording and storage adapters.

## [0.3.5] - The stored session follows the rules shared with the other mobile apps: AuthPrefs keeps the host, the port, the scheme and its other flags, and hands the token, the user name and the refresh token to SessionStore of the shared... (and 1 more changes)

- **The stored session follows the rules shared with the other mobile apps:** `AuthPrefs` keeps the host, the port, the scheme and its other flags, and hands the token, the user name and the refresh token to `SessionStore` of the shared Dart package, so a fix to the handling of the session lands in every app. A save that fails half way now reverts the user name as well as the token, and a save without a refresh token no longer drops the one kept in memory. The SDK is pinned to the commit that carries it.

- **The server entry and the views over the settings tree come from the shared package of the SDK:** `ServerInfo`, `HydraState`, `ControllerView` and `RobotView` are no longer kept as a copy in the app (the file re-exports them), so the two Flutter apps cannot drift apart on them; no change in behaviour.

## [0.3.4] - The whole app no longer redraws on every message of the model: the root of the app listens only to the language the person chose (it used to redraw the application shell with every robot state and metric that arrived).... (and 1 more changes)

- **The whole app no longer redraws on every message of the model:** the root of the app listens only to the language the person chose (it used to redraw the application shell with every robot state and metric that arrived). Together with the screens that already listened to their own fields, only the control screen still listens to the whole model.

- **Pairing by link on the panel (off by default):** a switch on the sign-in screen opens a box where the link of the admin page of the server (`hydra-umc://pair?host=..&port=..&fp=..&name=..`) is typed or pasted with the on-screen keyboard. The link is read by the shared package of the SDK (a host, a port, a SHA-256 fingerprint of the certificate, a bounded name, no repeated fields; a link without the fingerprint is refused), the panel shows the name, the address and the fingerprint and asks before it keeps anything, and accepting sets the connection to require TLS and pins that certificate. Nothing is read while the switch is off; the box is not drawn on an appliance panel, whose address is fixed. The texts are in the eight languages and eight tests cover the view model, the refusals and the sign-in screen.

## [0.3.3] - A test signs in against the one stand-in server of the SDK: fakeserversessiontest.dart starts the vendored hydrafakeserver.py as a process (skipped without Python) and drives the real client through sign-in, a refused password... (and 3 more changes)

- **A test signs in against the one stand-in server of the SDK:** `fake_server_session_test.dart` starts the vendored `hydra_fake_server.py` as a process (skipped without Python) and drives the real client through sign-in, a refused password and the global STOP; `tools/sync_sdk_answers.py` keeps the copy identical to the SDK.

- **The second contract, the HOME/RESET rules and the WebSocket client come from the shared package of the SDK:** the conditional writes, the `table` command, the audit chain, the reservations and safety limits, the rules of HOME/RESET and the live-sync socket moved to `clients/dart_app_common` (pinned to a commit of the SDK), which the iOS app and the panel app now share instead of keeping a copy each; what stays here is the prefix of the controller id, the phrase for each HOME/RESET reason (it needs the localizations of this app) and the mapping of the socket errors to the errors this app shows. A new test checks the contract of the continuous commands, the prefix and the address of the socket, and the vendored server answers follow the SDK file again.

- **The build test of the repository compiles only on CI or when allowed:** for the stacks that compile (`rust`, `go`, `android`, `flutter`, `firmware-c`), `tools/build_test.py` prints `BUILD_TEST=SKIPPED` with exit status 2 on a plain PC, never a pass; `ALLOW_LOCAL_BUILD=1` allows it and a CI runner always may. The `python` and `node` stacks are not locked.

- **The code the two Flutter apps copied by hand comes from one package:** the SHA-256 of the audit chain, the result of the global STOP and the rules of the PLAY confirmation are read from `hydra_umc_app_common` (in the SDK, pinned to a commit) through the same file paths as before; a workflow now analyzes and tests the app on every push.

## [0.3.2] - The models are tested with the answers the SDK generates from the server inventory: test/serveranswerstest.dart replays a minimal and a full body of the server-information, stop-all, ecosystem-status and sign-in routes and a... (and 4 more changes)

- **The models are tested with the answers the SDK generates from the server inventory:** `test/server_answers_test.dart` replays a minimal and a full body of the server-information, stop-all, ecosystem-status and sign-in routes and a refusal of the sign-in against the app's models; the vendored `test/fixtures/server-answers.json` is kept identical to the SDK file by `tools/sync_sdk_answers.py --check`, which the CI validator runs.

- **The System tab lists the breached zones:** next to the safety verdict the panel shows each zone an object is in (danger in red, warning in amber, with the object), how many more there are, and how many stop requests the service made, from the new `breaches`, `breachCount` and `estopRequestCount` of its `GET /state` (a service without them shows the verdict as before). 8 languages, 4 new tests.
- **The server routes the app calls are fixed and checked:** `tools/check_rest_routes.py` lists the `/api/...` routes found in the sources, compares them with `docs/rest_routes.json` (a route can only be added or dropped on purpose) and, when the shared contracts are next to the repository, fails if a route is not in the server contract. The CI validator runs it.
- **The kiosk unit is declared:** `hydra-umc-dsi.service` moved to `systemd/` and the manifest names it as the `systemd_unit` of the app (no port: the app serves no HTTP), so the registry of services knows the unit that the HDMI kiosk installer of HYDRA-UMC-OS mentions. The unit now restarts with a limit (5 starts in 5 minutes), and the program it starts is read from `HYDRA_DSI_APP`, which the optional file `/etc/hydra-umc/dsi.env` can change. New `docs/KIOSK_INSTALL.md` explains the installation; not run on a Compute Module yet.
- **Bench test script:** `docs/BENCH_TESTS.md` lists the checks that need a Compute Module 5 and a DSI panel (non-root unit, appliance mode, on-screen keyboard, backlight, idle lock, take control, saved session), all marked not executed.

## [0.3.1] - Appliance mode with an on-screen keyboard, an inactivity lock with an operator PIN, dimming and a screen saver, a System tab with security and restart, and a home pose that says why it was refused

- **One settings file for the panel:** every tunable lives in `/etc/hydra-umc/dsi.conf` (or the path in `HYDRA_DSI_CONFIG`), documented key by key in `kiosk/dsi.conf.example`; every key is off by default, a line that makes no sense keeps the default of its key, and the installer creates the file once and never overwrites it.
- **Appliance mode and on-screen keyboard:** with `appliance = on` the panel is a screen of its own Compute Module (address `127.0.0.1`, no network scan, the saved session is used at start-up); with `virtual_keyboard = on` the sign-in screen has an on-screen keyboard that types into the field touched last. A panel account issued by the server for an unattended sign-in is not built yet.
- **Idle lock, operator PIN, dimming and screen saver:** after the configured time without a touch the panel dims, shows a screen saver and locks until the operator types the PIN. The PIN is set by an administrator in Settings, kept only as a salted digest, counted (wrong tries lock the pad for a time that doubles each round) and optional (without it the panel never locks). The global STOP stays on the saver and the lock screen, the touch that wakes the panel is not also a press, and dimming and the saver wait while a robot plays a trajectory or a STOP is unconfirmed. One owner for the backlight keeps the schedule by time of day from undoing the dimming.
- **System tab (off by default):** the safety panel shows the verdict of HYDRA-UMC-SAFETY-ZONES (read only; only a current READY is green, a stale, missing or unreadable verdict reads "not confirmed", and a shield on the top bar shows it on every tab); the ecosystem view lists the services of the server and lets an administrator start, stop or restart one after confirming; the restart buttons (operators and administrators, each after a confirmation and written to an audit trail and to the journal) restart this screen or the server, and the whole Compute Module only when the settings file chose it on purpose, from the panel that runs on it, with two confirmations.
- **HOME/RESET and the jog step of the server:** the same as the Android and iOS apps and from the same command contract (`docs/robot_command_contract.json`, turned into `lib/models/robot_command_contract.dart` by `tools/gen_command_contract.py`, which the CI check refuses to see out of date). The jog step is the one the server keeps for the robot; HOME/RESET is off until it is turned on in Settings, asks twice and says in plain words why it is refused.
- **Fewer redraws:** the metrics, settings, camera and 3D screens and the STOP banner listen to the fields they draw instead of the whole view model, and the control screen no longer redraws every second when nothing counts down; a test counts the widgets Flutter rebuilds.
- **The panel no longer runs as root:** the installer creates the account `hydra-dsi` (groups `video`, `render`, `input`), the unit is hardened (no new privileges, no capabilities, private `/tmp`, read-only system, restricted address families) and a udev rule lets the `video` group set the backlight. Written and checked as text only; it has not run on a CM5.
- **Wording aligned with STUDIO:** eleven texts that read differently from STUDIO although they mean the same (arm the jog, the reservations, the CPU load, the memory usage, the unreachable server, the ended session and others) now use the words of STUDIO in every language.

## [0.3.0] - Steadier silent-refresh test

- **Steadier silent-refresh test:** the fake server of the test ignores a request that was cut off when the test closes it by force (the app may still be sending its logout, and dart:io then reported "Connection closed while receiving data" as a failure of the test), and the waits for the reconnect and for the forced logout have a limit that a loaded machine cannot reach; they still end as soon as the effect shows.

## [0.2.9] - One local screen at a time, who connects to the server, the access options of the server for administrators and the version of the client in its identity

- **The client identity carries the version:** every request now sends `X-Hydra-Client: dsi/<version>` (for example `dsi/0.2.8`) instead of the bare type, as the Android app does. The server compares the type only, so access is opened and closed exactly as before, and keeps the version apart for the history of connections. A version the server would not take (1 to 24 of `0-9 A-Z a-z . _ -`) is left out and the header is just `dsi`. New `test/client_header_test.dart` (the value, what the server reads of it, versions that are refused, every request and the headers of the camera stream).
- **The server options dialog also shows the password of an IP camera handed over through the environment of its process and TLS switched on by a new installation:** each with where its value comes from, locked when the server environment fixes it, and asking before the protection is lowered. Texts in the eight languages.
- **One local screen at a time:** the kiosk installer installs the app only when the setting `HYDRA_LOCAL_SCREEN` is `dsi` (`sudo kiosk/install_kiosk.sh --screen dsi` saves it in `/etc/hydra-umc/local-screen.conf`); the default is `hdmi`, the HDMI kiosk of HYDRA-UMC-OS, and `none` leaves the console to nobody. Installing also takes back the autologin that the HDMI kiosk puts on `tty1`, a value that is none of the three stops the installer, and the unit skips its start, without a failure, unless the setting is `dsi`, so the two kiosks never claim `tty1` together. `tools/verify_kiosk_screen.py` (run by the CI) tests it against stubs. It has not run on a CM5.

- **Who connects to the server:** a Connections button in the access panel opens a simple list of the apps the server has seen (kind, user, version, local network or from outside, the sessions open now, the sign-ins that worked or were refused, how long ago) and the latest sign-ins, refused sign-ins, sign-outs and ended sessions, read from the connection routes of the server. An administrator sees every entry and any other account only its own; no password or token is in either list, and an address appears only if the server was told to keep it. It says so plainly when the server is too old to offer them.

- **Access options of the server (administrators only):** a button of the access panel opens seven switches read from the server configuration: the health route without a sign-in, the announcement of the global stop, keeping the address of each client in the history of connections, the camera pictures without a ticket, a token in the WebSocket address, the blanking of secrets in the log and the signature of a spoken confirmation. Each shows where its value comes from (default, saved from a screen, or fixed by the environment of the server, which locks it); only what changed is sent; and every change that lowers the protection asks first, listing what it opens. A server that does not offer an option does not show it. Texts in the eight languages.

## [0.2.8] - Safe mode of a robot, HTTPS first with a certificate you can trust, the machine the panel is mounted on at sign-in and the version moved by the shared project tool

- **Safe mode of a robot:** the control bar has a button to disable the selected robot (hold to confirm, like STOP): the robot stops, its valves and pumps go off and the server refuses everything but STOP. A disabled robot shows the button in green; an administrator can hold it to enable the robot again. The server keeps enabling off by default, so the refusal says so in its own words (enabling not allowed, administrator required), and a command sent to a disabled robot says the robot is in safe mode, in the eight languages.

- **The version is moved by the shared project tool alone:** `python tools/hydra_project_tool.py bump` raises the build number and rewrites `lib/app_version.dart` itself, and the Dart script `tool/bump_version.dart` is gone. The version name keeps three components and the build number (the part after `+`) a plain counter, in the form Flutter accepts.
- **HTTPS first, plain HTTP only when allowed, and a certificate you can trust:** the panel used to probe plain HTTP first and could fall back to it without asking. Now every connection (REST and WebSocket) starts over HTTPS. Plain HTTP is a second try only to this same machine (the default `127.0.0.1`, which never leaves it) or, when the new **Security** window allows it, to a server on the local network (outside it, only when that is allowed too); a server once seen over TLS is never retried in plain HTTP. A server with a self-signed certificate is trusted by its SHA-256 fingerprint: **Security** reads it from the server, shows it, and keeps it only after you trust it and save; from then on only a certificate with exactly that fingerprint is accepted. A CA certificate can be given instead. Security is reachable from the sign-in screen and from Settings, in all eight languages, and a failed secure connection now says so and points to it. Tests added, including a real TLS server with a self-signed certificate (203 in all).

- **The sign-in screen offers the machine the panel is mounted on:** the server address is pre-filled with `127.0.0.1` (port 3000) instead of an address of some other network, since the panel is fixed to the Compute Module that runs the server. A panel meant for another server still types the address or scans for it. The on-screen keyboard for the touch panel is not part of this change. 2 tests.
- **README in the universal layout:** the README and its seven translations follow the layout that the four families share (22 sections in a fixed order), with an architecture picture and a repository-structure picture drawn from `docs/architecture.json` and `docs/structure.json`; the CI validator checks both pictures and the file tree.

- **The layout of the README is checked in the CI:** the validator runs `tools/universal_readme_check.py` and lists, as a warning, what differs from the universal layout of the README.

## [0.2.7] - PLAY asks first and conditional writes

### Firmware and protocol

- **Audit record for administrators.** An Audit record button under the reservations opens the lines the server wrote down about the changes that matter, newest first, with a filter by type, robot and number of lines. Verifying checks the chain of SHA-256 hashes twice: the server over the whole record and the program over the lines it was given (a changed line, a replaced line whose successor still names the old one; a filtered window only shows gaps). The lines can be copied as stored (`.jsonl`). Says why when it can not read (not an administrator, older server, expired session, no network, record switched off or locked off).
- Tests for the three rules (`contract_v2_test.dart`, with SHA-256 vectors) and for the behaviour against a local server (`robot_view_model_conditional_test.dart`: the header, the 412, the table, the older server, the audit record).
- The live connection no longer falls back to `/ws?token=`: the token travels only as the `hydra.bearer` subprotocol, which every server since the subprotocol was added answers and which the server now requires (it refuses the address form by default). A server that does not answer it is reported as a failed connection instead of being handed the token in the address. A token that a subprotocol cannot carry is reported as rejected and no connection is attempted; `ServerInfo.wsUrl()` (unused) is gone. Three tests replace the one that expected the fallback.
- The README and the architecture notes describe the subprotocol as the only form.

### Programs and windows

- New test of the per-robot STOP: a real long press (as a finger on the touch panel gives it) reaches the command through the Tooltip that wraps the button, a quick tap does not, and a stop that is not available does nothing. It checks the widget, not the panel: it has not been tried on the real touch screen.
- **PLAY asks first.** Before a trajectory starts the app shows the robot, its recorded points, the speed and who has it reserved (a robot reserved by someone else says the server will refuse the command). It is on by default and is turned off in Settings; a robot that is already playing is not asked again, and the choice is kept. In the eight languages, with tests of the rules, the option and the dialog (cancelling sends nothing).
- **Conditional writes.** Every reservation, release and robot command carries the revision of the robot this program last saw (`If-Match`, kept per robot from the answers of the server and from `GET /api/robot/:id`). When someone else changed the robot in between, the server answers 412: nothing is applied, the change on screen is undone, the robot is read again so the screen shows what it is now, and the message says so in the eight languages. STOP is never conditional, a write is not conditional while another write to the same robot is on its way, and a take-over is never conditional. A choice in the list of reservations (kept on this computer) selects Standard (reservations, the table and the one-off commands; the default), Strict (everything but STOP) or Off.
- **The server pushes the reservations** (WebSocket message `claims`): the list and the arming of the jog follow at once and the 15 second poll of the Control screen rests while a push is recent.
- **Reservations.** The Control screen shows who holds the selected robot (nobody, this display, your account on another device, another account), reserves and releases it, and lists every reservation of the server. Reservations stay optional.
- **Controller id.** The display keeps one controller id for the installation and sends it with every reserve, release, jog-arm and command (body and `X-Controller-Id` header), so a reservation belongs to the account and to this display. The refusals of the server read differently: another account, your account on another device or window, controller id required, and jog not armed.
- The notes in `lib/network/discovery.dart` say what was really run (Windows desktop, and a Linux build under WSL2) instead of contradicting the README.
- **Take control (administrators only).** On a robot someone else holds, an administrator's session shows a **Take control** button that asks for confirmation and then reserves the robot with `force: true`. The role comes from the session token (the server checks it again); an operator never sees the button and nothing is sent if it is asked for anyway. Texts in the eight languages and unit tests for the role, the rule and the request.

### Tests, builds and checks

- CI builds the Linux app (`flutter build linux --release`) after installing the desktop build dependencies, so a change that breaks the native build or a plugin is caught before a release.
- The eight languages carry the new texts, with their tests.
- Building no longer changes the version; raising it is the explicit `bump` command (`python tools/hydra_project_tool.py bump`). The build scripts only report the version they built, and CI fails if a build script runs a bump.
- Added `tools/hydra_project_tool.py`: the same `validate`, `test`, `version`, `status` and `bump` commands in every repository. The checks run with `HYDRA_UMC_CI=1` and fail if the version changes; only `bump` changes it.

### Documentation

- The README, in the eight languages, names HYDRA-UMC-SERVER (not STUDIO) as the server the panel talks to.

### Other changes

- **The XY table jog is one atomic `table` command**, relative to where the table is (checked as a whole against the limits of the model before it is sent and counted as a jog for the arming of the jog); a server that predates the command is detected and gets the jogs that did the same before.
- **Safety limits.** The limits of the robot's model are read from the server: a jog step above the limit is not sent (it says which limit), and when the administrator requires it the jog waits for an explicit **Arm jog** (with a countdown) that ends by itself, with STOP, or on release.
- The banner follows the animated style of the ecosystem banners, with the name, the kind and the technologies of the project.
- Removed the unused `postSettings` and `HydraState.merge`.

## [0.2.6]

- Maturity is functional: nothing here has been verified on real hardware yet.
- The READMEs say, in the eight languages, what is planned and what has only been tested against fakes, emulators or fixtures, and carry a short safety and security status note.

## [0.2.5] - Reconnect back-off that stays a back-off, and tolerant readers of server data

- **Reconnect back-off:** the wait before a reconnect was `3 s x 2^(failed attempts - 1)` computed in 64-bit integers, which overflows at 62 consecutive failed attempts (about half an hour with a server that stays down): the wait fell to zero and the app reconnected every fraction of a second until the server came back. The doubling now stops at 10 steps, so the wait is always between 3 s and 30 s.
- **Settings tree:** a robot, controller or camera whose fields have the wrong type (a number for a name, a text for a flag, an entry that is not an object) no longer throws a cast error from the model getters and takes the screen down; each field reads as its default and entries that are not objects are skipped.
- **HTTP answers:** a `200` whose body is JSON but not an object (a list, `null`, a number) is a `HydraApiException` instead of a cast error, a discovery answer whose `product`, `appVersion` or `hostname` is not text no longer breaks the scan, and a STOP answer with a count that is not a finite number (JSON `1e999`) keeps its robots instead of failing.
- Tests: 26 new (98 in all, line coverage of the app code up from 26 % to 35 %): tolerant readers, HTTP answers, STOP answer, back-off, frames of the wrong shape on the WebSocket, and the error texts in the 8 languages. The sign-out test no longer depends on how fast the first WebSocket close arrives.

## [0.2.4]

- Build version synchronized with `hydra-umc.project.json` and the repository-native version source.
- The licence is written as GPL-3.0-or-later in every header and in the package metadata.

## [0.2.3] - One-tap global STOP

- **Global STOP:** a big red **STOP** button at the right end of the top bar, on every tab, stops every robot of every controller with one tap: no long press and no confirmation. It calls `POST /api/stop-all` at once (bearer token and client header, no body), without waiting for any refresh, and works for an admin and an operator account. A robot reserved by another account is stopped too.
- **Screen-cleaning mode:** its one-tap STOP now makes the same global call, and the result (or the "not confirmed" warning) is shown inside the overlay.
- **Result robot by robot:** a banner under the top bar lists each robot (stopped or not, the reason, "reserved by ..." when someone else holds it), turns red with a warning when a robot failed or the server could not save the stop, and is closed by the user. The state is read again afterwards.
- **STOP that gets through:** a network error is retried once with a short timeout; a server over its rate limit (429) or without the route (404) is answered with the per-robot stop of every robot; when nothing answers, a persistent "STOP not confirmed" banner with a Retry button stays until a later STOP gets an answer.
- **Control tab:** the long-press E-STOP of the selected robot is replaced by a big one-tap global STOP; the round per-robot stop next to play/pause keeps its long-press protection.
- STOP, its descriptions and the result texts in the 8 languages; 8 new tests (72 in all) against a local server: the request, the per-robot answer, a failed/unsaved/reserved robot, the 429 and 404 fall back, the retry, the persistent state and the token renewal.

## [0.2.2] - Home pose no longer crashes the Control screen, session renewal, TLS servers, clear server refusals

- **The Control screen no longer disappears at the home pose:** the server writes whole numbers without decimals, so a joint at 0 arrived as an integer and `as double` threw, replacing the whole Control tab (STOP, jog, play) with Flutter's grey box. Joint angles are now read as numbers whatever their form, and an error outside the build pipeline reaches the screen (a snackbar, and a recovery screen with "copy error details") instead of only the log.
- **One renewal for one expired token:** the server's "Access denied" frame and the 1008 close that follows it are one event; they used to start two refreshes with the single-use refresh token, and the second one signed the panel out. Renewals are single-flight, an expired token found by a REST call or a command is renewed with the refresh token and the request repeated, and only a failed renewal signs out, completely (socket, polling, hydra-info poll, timers, stored session), instead of leaving them running behind the login screen.
- **TLS servers work:** the client learns whether the server answers https (login, settings and the scan resolve the scheme; the camera and the socket follow it) and remembers it, so a server started with `TLS_CERT_PATH`/`TLS_KEY_PATH` is no longer unreachable and is never probed over plain http again.
- **Clear refusals:** a robot reserved by another account (409), a command the server does not have (400), a missing permission (403) and a 200 answer with warnings each have their own message in the 8 languages, and the optimistic change is undone. Errors are detected by status and code, not by looking for "401" in a message.
- **Pause is explicit:** it is sent as `{paused: true|false}` computed once, so a combined pair cannot drift apart.
- **Jog that stops when released:** while one jog is on the wire the next tick of a held button is dropped instead of piling up behind a slow link, and nothing jogs while a trajectory is running.
- **STOP that gets through:** a stop is sent with 2 s timeouts and, when nobody answers, again up to 3 times; if it still fails the message says the STOP was not confirmed. The screen-cleaning mode now shows a one-tap STOP button on top of its touch-blocking layer.
- **Token out of the address:** the WebSocket sends the token as the `hydra.bearer` subprotocol (a server that refuses it gets `?token=` automatically), pings every 20 s to notice a dead link, reconnects with a growing back-off and ignores binary frames; every full snapshot is applied (the "same as the last one" filter hid changes made by deltas in between).
- **Camera:** the stream carries the bearer header, a non-200 answer is shown as such, the newest frame is the one drawn, the picture buffer is capped, the camera is chosen through `assignedRobotId`, and the Camera tab does nothing until it is shown.
- **Smaller fixes:** system metrics carry the bearer token and a host without a temperature sensor shows `--` instead of a made-up value, the Dashboard grid no longer rebuilds on every metrics tick, a relative XY-table jog no longer writes `pos.tx`/`pos.ty`, a login replaces the stored refresh token, the same error shown twice is shown twice, the scan finishes even if one host answers with something unexpected, the build scripts have a shebang and keep a single exit pause that asks only in a terminal, and the Windows build is credited to the project and its GPL-3.0 licence.
- **Docs:** the session token is documented as living in the platform's secure storage (on a panel without a keyring service the session lasts until the app restarts), `enable`/`disable` are gone from the docs, and the Portuguese README is linked from every language bar.
- 20 new tests (see `test/robot_view_model_server_errors_test.dart`, `test/hydra_websocket_token_test.dart` and `test/session_storage_test.dart`).

## [0.2.1] - Portuguese interface and README, translation parity tests

- **Portuguese interface:** the app is now available in Portuguese (`lib/l10n/app_pt.arb`, all 82 strings), selectable in `Settings > Language` and picked automatically when the system locale is Portuguese; the interface now covers 8 languages and a README in Portuguese (`README_por.md`) joins the other translations.
- **Translation tests:** the localization tests now check that Portuguese resolves and that every language file defines exactly the same keys and placeholders as the English one, so a missing or misspelled placeholder fails the test instead of showing up on the panel (44 tests).

## [0.2.0] - Reconnect delivery test coverage, narrowed Dashboard rebuilds

- **Reconnect test coverage:** the existing WS reconnect test proved a
  second real connection was accepted after an abrupt drop, but never
  proved data delivery actually resumed on it. Added a test that sends a
  real settings payload on the first socket, forces a drop, then sends a
  new real payload on the reconnected socket and asserts both are
  delivered in order.
- **Dashboard rebuild scope:** `DashboardScreen` used one
  `context.watch<RobotViewModel>()` at its root, so any change on the
  shared view model (a metrics tick every 5s, a robot's live telemetry,
  a WS status change) rebuilt the metrics bar AND every robot card in
  the grid together. Split into independently-`Selector`ed widgets for
  the metrics bar and the robot grid, and wrapped each robot card in its
  own `RepaintBoundary`, so an update to one side no longer rebuilds or
  repaints the other.

## [0.1.9] - Honesty check section in every README

Added a "Honesty check" paragraph right after the intro badges in
`README.md` and all 6 translated READMEs, naming the real, tested
networking/state modules (`hydra_api_client.dart`,
`hydra_websocket.dart`, `discovery.dart`, `auth_prefs.dart`,
`robot_view_model.dart`, `hydra_error.dart`) and the real test count
(41 passing across `test/*.dart`; `flutter analyze` clean). States
plainly that the 3D View screen is a native isometric indicator, not a
real 3D renderer, and that `flutter build linux` has only ever been
verified under WSL2 (x86_64), never on the CM5's real aarch64
hardware, with the `kiosk/hydra-umc-dsi.service` autostart unit still
completely unverified. Also fixed a stale `test/` directory-listing
comment that was missing 3 real test files
(`robot_view_model_silent_refresh_test.dart`, `auth_prefs_test.dart`,
`hydra_websocket_test.dart`). Documents the real, current state of
what's implemented vs. planned; no behavior changed.

## [0.1.8] - Real coverage for cancelling an in-flight robot order

Found while re-checking test coverage after every existing
`_sendAtomicCommand` test started from an idle robot - none exercised the
real "cancel an order actually in flight" case, untested in every client
except the internal voice relay. The same real gap was closed in
HYDRA-UMC-ANDROID-CONTROL's own
`RobotViewModelSendAtomicCommandTest.kt`. 2 new tests: cancelling an
in-flight order optimistically stops both the target robot and its
`combinedWith` sibling immediately, and a failed cancel rolls both back
to still-playing.

## [0.1.7] - silent recovery from a WS 1008 close via a real refresh token

Follow-up to 0.1.6: stopping the retry loop and surfacing `wsAuthRejected`
was correct, but still forced a real logout on the single most common
real cause of a 1008 - the access token's own real time-based expiry, not
an actual account revocation. This app never stores a password (unlike
HYDRA-UMC-ANDROID-CONTROL's own "remember me", which does), so recovery
here mirrors HYDRA-UMC-STUDIO's own client instead: `HydraApiClient`
gains `refresh()`/`logoutRemote()` against HYDRA-UMC-SERVER's own new
`POST /api/refresh`/`POST /api/logout` (HYDRA-UMC-SERVER 0.6.2);
`AuthPrefs` stores the real opaque refresh token `POST /api/login` now
also returns, through the same secure-storage-only policy (never a
plaintext fallback) `hydra_token`/`hydra_username` already use.
`RobotViewModel._attemptTokenRefresh()` tries this before falling through
to today's forced logout - which still happens exactly when it should
(no refresh token on file, a genuinely revoked session, or a server
predating this feature). `RobotViewModel` gained an optional injectable
`authPrefs` constructor parameter (same DI pattern `HydraApiClient`/
`AuthPrefs` themselves already use) specifically so this whole
login->1008->refresh->reconnect lifecycle could get real end-to-end test
coverage against a real local HTTP+WebSocket server, not just the
storage layer in isolation. `flutter analyze`/`flutter test` both clean;
39 tests (8 new).

## [0.1.6] - A rejected session token no longer retries forever, silently

`network/hydra_websocket.dart`'s own header comment already claimed a
1008 close was "treated as sign in again" - it wasn't; `onDone` always
rescheduled a reconnect, unconditionally. Real gap: server.ts closes the `/ws` upgrade with RFC 6455 code 1008
for a missing/invalid/expired token and never sends a message frame
first, so the existing `{"error": "..."}` check could never catch this
case - the app just spun forever in "connecting" -> "disconnected" with
no visible error. Now checks the real close code and, on a 1008, stops
retrying and surfaces a new, localized `wsAuthRejected` error (all 7
languages) that `RobotViewModel` treats as a forced logout, same as a
server-relayed "denied"/"token" message. Same fix ported from
HYDRA-UMC-IOS-CONTROL's own copy of this file. Real end-to-end
regression test against a real local WebSocket server
(`test/hydra_websocket_test.dart`).

## [0.1.5] - a failed logout or a half-written session could resurrect an old token

A second review pass found two real gaps by static
inspection of `AuthPrefs` (`network/auth_prefs.dart`): `clearToken()`
caught a failed secure-storage `delete()` and only logged it, so a real
logout could return successfully while the old token was still sitting
in secure storage - a later `loadToken()` (a real restart, say) could
resurrect the "cleared" session. Separately, `saveToken()` wrote the
token and username as two separate secure-storage calls; if the token
write succeeded but the username write then failed, the catch block
reported the whole session as in-memory-only while secure storage was
actually left holding a real, orphaned token with no matching username.

Fixed with a plain, non-secret `hydra_logged_out` marker in ordinary
SharedPreferences - the real, persistent source of truth `loadToken()`/
`loadUsername()` now check FIRST, set BEFORE `clearToken()` ever
attempts the real secure delete (so a failed delete can never
un-invalidate a real logout), and cleared only by a fresh, successful
`saveToken()`. `saveToken()` itself now reverts (best-effort) whatever
it did manage to write if a later step in the same call fails, so
secure storage never holds half of a session. Same real fix ported to
HYDRA-UMC-IOS-CONTROL's own `AuthPrefs`.

## [0.1.4] - real regression found by independent revalidation

A second review pass reproduced a real gap in v0.1.3's own
fix (against a real fake `SecureTokenBackend`, no real platform
channel):

- `saveToken()` wrapped every secure-storage write so a
  failure fell back to writing the token in PLAIN `SharedPreferences` -
  exactly the failure of the protection mechanism itself silently
  removing the guarantee was meant to provide. A UI-level
  biometric/lock-screen gate would still do nothing to protect that
  plaintext copy underneath it. Fixed: a secure-storage write failure now
  keeps the session in memory ONLY, for the current app run - never
  written to disk in plaintext. A real restart/power-cycle on a device
  whose secure storage is genuinely broken now requires logging in
  again, rather than the token quietly living in a plaintext file. Never
  regresses a device where secure storage genuinely works (this app's
  real, intended kiosk deployment target). A earlier legacy plaintext
  token is still migrated in and read normally - that is reading
  pre-existing data, not a new plaintext write.
- 2 new regression tests (one asserting the plaintext file is never
  touched, one proving a fresh app instance genuinely cannot recover an
  in-memory-only session - the real, deliberate trade-off this fix
  makes); the 2 existing tests that used to assert the old plaintext
  fallback as correct behavior were rewritten to assert the fix instead.
  `flutter analyze`/`flutter test` both clean.

## [0.1.3] - real secure storage for the session token

- 
  the session token lived in the same plain `SharedPreferences` file as
  host/port - not a secrets vault, and a UI-level biometric/lock-screen
  gate (if this kiosk ever grows one) would not protect the persistent
  copy underneath it. `network/auth_prefs.dart` now reads/writes the
  token through a new `SecureTokenBackend`, backed by
  `flutter_secure_storage` (libsecret's Secret Service on Linux - this
  app's real deployment target). A bare kiosk image may not run a Secret
  Service provider at all, so every secure call is wrapped: on any
  failure it falls back to the exact same `SharedPreferences`-backed
  behavior this file had before this fix, logging a clear, token-free
  warning instead of silently losing a real session. A token saved under
  the old plain key is migrated into secure storage (and the old copy
  removed) the first time it is read back. 7 new tests
  (`test/auth_prefs_test.dart`) cover the real round trip, the migration,
  and the no-regression fallback path, all against a fake backend (no
  real platform channel). Not yet verified against a real Secret Service
  provider on the actual CM5 kiosk image - that remains real, tracked
  future verification.
- removed the 6 remaining references to private
  internal planning documents across
  `CHANGELOG.md`, `docs/ARCHITECTURE.md`, `network/discovery.dart`,
  `test/robot_view_model_test.dart` and `tool/bump_version.dart` - the
  reasoning each one supported is now stated in place instead of pointing
  at a document outside this repository.
- **New `test/hydra_websocket_test.dart`** (5 tests) - found while
  hardening this: `network/hydra_websocket.dart`
  (175 lines, real Timer-based reconnection) had no dedicated test - this
  app's other tests (uptime formatting, localization, the view model)
  never touch reconnection state. Real end-to-end tests against a real
  local `dart:io` WebSocket server (`HttpServer` + `WebSocketTransformer`),
  not a mock - `WebSocketChannel.connect()` is a real `dart:io` socket
  under the hood on this platform, so a real local server is what
  actually exercises the real `onDone`/`onError`/`_scheduleReconnect`
  logic. Covers: the real handshake gating `WsStatus.connected`, a real
  settings payload delivered end to end, automatic reconnection after a
  real connection drop, `disconnect()` cancelling a pending reconnect for
  good, and the real error reported when nothing is listening (found
  live: `web_socket_channel`'s own stream can report a refused connection
  via `onError` before `HydraWebSocket`'s own `await channel.ready` gets
  a chance to throw - both are the same real outcome from a caller's own
  point of view, so the test accepts either).

## [0.1.2]

- **Verified the `build.sh`/`build_linux.sh` exit-trap fix from 0.1.1 with
  a real re-run**: `build_linux.sh` invoked again end to end, non-
  interactively (closed stdin), now correctly reports exit code 0 for a
  genuinely successful build instead of the stale exit code 1 the
  unfixed trap used to report.

## [0.1.1]

- **First real `flutter build linux` verification** - until now, only
  `flutter build windows` had ever actually been run against this code (no
  Linux build toolchain was available in the original working
  environment). A real Ubuntu 24.04 WSL2 environment with the full Linux
  desktop toolchain (`cmake`, `ninja-build`, `libgtk-3-dev`, `clang`) now
  runs `build_linux.sh` end to end and produces a genuine
  `build/linux/x64/release/bundle/hydra_umc_dsi` - confirmed to actually
  launch (not just compile: it stayed running under a real X11 display,
  not just a passing exit code). The real CM5's aarch64 hardware itself,
  and the `kiosk/hydra-umc-dsi.service` autostart flow, remain unverified
  - see README.md's "Known Follow-ups".
- Fixed `build.sh`/`build_linux.sh`'s own exit-trap: under `set -e`, the
  final "press any key to close" `read` failed (and was mistaken for a
  build failure, exit code 1) whenever either script ran without an
  interactive terminal attached (stdin closed, as in CI or a piped
  invocation) - it now tolerates that case instead of masking a real
  build success as a failure.

## [0.1.0]

- **Full 7-language UI localization** - this app had no `intl`/
  `flutter_localizations` at all before this release; every screen showed
  hardcoded English regardless of device locale, unlike the rest of the
  ecosystem's UIs. Added the standard `flutter gen-l10n` pipeline
  (`lib/l10n/app_*.arb`, one real translation per key - Spanish, French,
  German, Italian, Japanese, Chinese, no placeholders) covering every
  screen's chrome including the screen-cleaning-mode overlay and the
  dedicated Metrics screen, plus a persisted language override
  (`Settings > Language`, `LanguagePrefs` via `shared_preferences`) that
  defaults to the OS locale when unset.
- **Business-logic error messages now localizable too**: `RobotViewModel.
  lastError` was a raw English `String` built inside a `ChangeNotifier`
  with no `BuildContext` to localize from. Replaced with a typed
  `HydraError` (kind + raw parameters, never pre-formatted text), same
  seam HYDRA-UMC-IOS-CONTROL's own 0.0.9 release introduced - the UI layer
  resolves it via `AppLocalizations` only when it actually renders a
  message, and a server-relayed WS error message is correctly left
  untouched (already resolved server-side).
- **Human-readable uptime on the Dashboard** (`ui/dashboard_screen.dart`'s
  new `formatUptime()`) - was a raw hours-with-one-decimal figure, now the
  same "2d 4h 15m" format `ui/metrics_screen.dart`'s own dedicated Metrics
  screen already used, fixing an inconsistency within this same app.
- Real test coverage: `test/localization_test.dart` builds an actual
  widget tree under `Locale('es')`/`Locale('ja')` and asserts on resolved
  strings and interpolated placeholders; `test/format_uptime_test.dart`
  covers the minutes-only/hours-and-minutes/days-hours-minutes/zero-day-
  boundary cases. `flutter analyze`: 0 issues. `flutter test`: all
  passing.

## [0.0.9] - Debounced the speed/acceleration slider's real network send

- **`lib/state/robot_view_model.dart`** - `setSpeed()` now debounces its
  real `POST /api/robot/:id/command` send by 300ms, matching
  HYDRA-UMC-ANDROID-CONTROL's own `sendAtomicCommand(..., debounceMs =
  300)` and the same real fix just applied to HYDRA-UMC-IOS-CONTROL
  (this repo's own upstream port source - the omission propagated here
  too). Every drag frame of the speed/acceleration `Slider`
  (`ui/control_screen.dart`) used to fire its own real network request -
  the local optimistic UI update still applies instantly every frame
  (unchanged), only the actual round-trip is now coalesced into one real
  send once the drag settles, cancelling any still-pending send for the
  same command name (`_sendAtomicCommand`'s new `debounce` parameter,
  backed by a per-command `Timer` map). Every other real-time control
  (jog, E-STOP/play/pause/stop, valve/pump toggles) already sent
  immediately and is unaffected.

## [0.0.8] - Fixed a real version-drift bug in build.bat's own step order

- **`build.bat`** - it ran `bump_manifest_version.py` (a real, independent
  bump) *before* `dart run tool/bump_version.dart`, the real source of
  the app's own native version (`pubspec.yaml`). That let the manifest
  advance to a version the compiled app hadn't reached yet - exactly the
  drift class this ecosystem's version-mirror convention exists to
  prevent. `build.sh`/`build_linux.sh` already had the correct order;
  `build.bat` now matches: `dart run tool/bump_version.dart` first, then
  `bump_manifest_version.py --sync` to align the manifest to what the
  app build actually produced. Verified with a real `flutter build
  windows` run through the fixed script.

## [0.0.7] - Removed the hardcoded admin/admin credential default

- **`server_info.dart`/`login_screen.dart`** - the login screen no longer
  pre-fills `admin`/`admin`. Every real HYDRA-UMC-SERVER now refuses to
  seed that source-known default account on a real production first
  start (see that repo's own changelog: production requires explicit
  `HYDRA_UMC_BOOTSTRAP_ADMIN_USERNAME`/`_PASSWORD`) - pre-filling a
  credential that no longer exists on a real deployment was actively
  misleading, not a convenience. `_submit()` now also refuses to send an
  empty username or password rather than letting an empty field reach
  the server as a real login attempt.
- `SECURITY.md` documents the real expectation: the kiosk never carries
  a built-in credential: the operator enters what the server bootstrap
  process actually issued, and should clear it before the display
  changes hands.
- Verified: `flutter analyze` clean, `flutter test` 6/6 passing.

## [0.0.6] - Removed dead enable/disable command plumbing

- Found on code review: `state/robot_view_model.dart`'s
  `sendCommand()` had `'enable'`/`'disable'` cases that POSTed
  `command: "enable"`/`"disable"` to `/api/robot/:id/command` and
  optimistically flipped the robot `online` flag locally via
  `RobotView.setOnline()`. HYDRA-UMC-SERVER's real handler for that
  endpoint has no `"enable"`/`"disable"` case in its command `switch` -
  only `stop`/`play`/`pause`/`jog`/`tool`/`valve`/`pump`/`speed`/`vision`
  - and always responds `{ success: true }` regardless of whether any
  case matched, so either command would have silently done nothing
  server-side (no state change, no broadcast to other clients) while
  this app's own screen flipped online/offline as if it had worked.
  `control_screen.dart` never called `sendCommand('enable'/'disable')`
  and grep found no other call site, so the cases were dead, unreachable
  code - but they were a real trap for whoever wired a future
  online/offline button to it. Removed both cases from `sendCommand()`
  and the now-unused `RobotView.setOnline()` helper it was the only
  caller of; `robot_view_model_test.dart`'s optimistic-mutation/rollback/
  combinedWith-propagation coverage now exercises the same
  `_sendAtomicCommand()` machinery through `sendCommand('play')` instead,
  a real command the server and `control_screen.dart` both already
  support. A real online/offline toggle, if ever needed, would require
  adding a matching case to HYDRA-UMC-SERVER's own command handler first
  - out of scope here.

## [0.0.5]

- Build version synchronized with `hydra-umc.project.json` and the repository-native version source.

## [0.0.5+6] - Adaptive backlight by time of day

- New `services/backlight.dart` - writes to Linux's own
  `/sys/class/backlight/*/brightness` (globbed rather than a hardcoded
  device name, since the real driver directory depends on which panel/
  bridge chip the actual board uses), scaled against that device's own
  `max_brightness` rather than a fixed 0-255 assumption. A fixed
  day/evening/night schedule (100% / 60% / 30%) is checked once at
  startup and every 15 minutes in `MainScreen`. Every failure path
  (no `/sys/class/backlight` at all, no device registered, an
  unwritable file) degrades to a no-op rather than a crash - this is a
  cosmetic feature, not something that should ever take the kiosk app
  down.
- NOT verified against a real DSI panel (no CM5 available this
  session) - the schedule math and the defensive non-Linux no-op path
  were both verified with a real `dart run` (all boundary hours check
  out, `setBrightnessPercent()` correctly returns `false` without
  throwing on this Windows dev machine). `flutter analyze` clean, real
  `flutter build windows` succeeded.

## [0.0.4+5] - Screen-cleaning mode

- New cleaning-services icon button in the top nav bar - locks touch
  input for 30s (a real `AbsorbPointer` overlay, not just a visual dim)
  so an operator wiping the panel down mid-shift can't accidentally jog
  a robot or hit E-STOP through the cloth. Auto-dismisses when the
  countdown reaches zero; a long-press on the overlay itself ends it
  early (a stray accidental tap during cleaning must not dismiss it, so
  a deliberate long-press is required, not a plain tap).
- Verified with `flutter analyze` (no issues) and a real `flutter build
  windows` (dev-machine verification target per this project's own
  `build.bat` - the real CM5/Linux target needs `build_linux.sh` run on
  actual Linux hardware).

## Earlier history

### 0.0.0+1 and prior (pre-versioning-policy history)

- **Initial commission** - Commissioned alongside HYDRA-UMC-EDITOR-URDF;
  full spec received in the same message. Stack decision (Flutter vs.
  Python/Kivy) deliberately left open until implementation start.
- **Hardware spec correction** - The real DSI panel resolution is
  1280x720 (not 1280x800 as originally documented), identical at both the
  5" and 7" physical sizes - one fixed layout serves both, no breakpoints
  needed. Corrected across this project's own docs and the "Related
  Projects" block of all 10 sibling repos (5 languages each).
- **Initial implementation** - Repo actually created from scratch
  (`flutter create --platforms=linux,windows`, Flutter SDK 3.47.0).
  Stack decision made: **Flutter**, reusing HYDRA-UMC-IOS-CONTROL's
  already-written Dart REMOTE_API.md client, state model, and several UI
  widgets directly (same language, same framework) - a Kivy/Python stack
  would have meant rewriting all of that from scratch with no ecosystem
  precedent. (Found and corrected a stale claim along the way: contrary to
  what the original commission said, HYDRA-UMC-IOS-CONTROL never actually
  had a `linux/` folder - its real target is iOS, Windows only for
  Mac-less verification. HYDRA-UMC-DSI is the ecosystem's first Flutter
  app with a real `linux/` target.) All 6 catalog screens implemented and
  wired to the real REMOTE_API.md contract: login, dashboard, manual
  control (real long-press E-STOP/STOP protection), camera (hand-rolled
  dependency-free MJPEG parser, ported), 3D view (deliberately a native
  isometric X/Y/Z `CustomPainter` indicator, NOT a WebView - no Linux
  desktop `webview_flutter` implementation exists, and a full browser
  engine is too heavy for this embedded panel), and metrics (new
  dedicated tab, unlike iOS/Android which fold it into the Dashboard).
  `X-Hydra-Client: dsi` sent (new value, not yet server-recognized for
  per-client remote-access gating - out of scope, needs a STUDIO-side
  change). Verified for real: `flutter analyze` clean, `flutter build
  windows` produced a running `.exe`, `flutter test` passed 1 smoke test.
  `flutter build linux` (the real target) honestly documented as
  unverifiable from this Windows machine (no WSL distro installed).
  Full documentation pass: README.md + 4 translations, LICENSE,
  `docs/ARCHITECTURE.md`, all build/run scripts. Ecosystem-wide: the other
  10 project READMEs (5 languages each, 50 files) updated from
  "planned/not started yet" to this repo's real scaffolded state, and the
  stale 1280x800 resolution fixed wherever it still lingered
  (URTC-FLASHER, URTC, HYDRA-UMC).
- **Second pass** - a critical review of what was actually actionable
  without real hardware. 2 items resolved:
  - **Real mDNS discovery** ported directly from HYDRA-UMC-IOS-CONTROL's
    own `network/discovery.dart` (`multicast_dns` package, same version),
    with an honest header noting the iOS-only Apple entitlement caveat
    doesn't apply here, but real-Linux-hardware verification still does.
    `login_screen.dart`'s "Scan local network" dialog now runs mDNS and
    subnet scan in parallel, deduplicated.
  - **Kiosk autostart** on the CM5 (`kiosk/hydra-umc-dsi.service`,
    `kiosk/install_kiosk.sh`) - a systemd unit launching the build via
    [`cage`](https://github.com/cage-kiosk/cage) fullscreen on `tty1`,
    `Restart=always`. Chosen over `flutter-pi` because it reuses
    `build_linux.sh`'s own output unmodified. Runs as root deliberately
    (documented), never tested against real hardware (documented).
  1 item reduced in scope (not eliminated): `robot_view_model_test.dart`
  added (5 tests: atomic-command rollback, optimistic mutation,
  `combinedWith` propagation, `lastError` clearing) using `http`'s
  `MockClient` - no widget-level tests added, matching iOS-Control's own
  current coverage.
  3 items evaluated and deliberately left alone: the `dsi` client-type
  server-side gate (needs a STUDIO change, out of scope), a more complete
  native 3D view (no mature precedent to port from, and inventing one
  fresh would go against this project's own "reuse, don't invent" rule),
  and encrypted credential storage via `flutter_secure_storage` (Linux
  backend needs a D-Bus secret-service session a minimal `cage` kiosk very
  plausibly won't have running - risk of a silently broken save/load on
  real hardware that can't be checked from this machine, so documented
  instead of implemented blind). Reverified: `flutter pub get`, `flutter
  analyze` clean, `flutter test` 6/6 passing, `flutter build windows`
  succeeding. `flutter build linux` still unverifiable from this machine.
