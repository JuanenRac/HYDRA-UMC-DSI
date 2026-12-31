# HYDRA-UMC DSI - Architecture

**Status: real, working scaffold + core screens.** `flutter analyze` is
clean, `flutter build windows` produces a running binary, `flutter test`
passes. The real Linux target (`flutter build linux`) has not been built
on real hardware from this repo's own working environment - see "Build
verification" below for exactly what was and wasn't possible to check here.

## 1. What this app is

A native Flutter touch UI for HYDRA-UMC's own 5"/7" DSI touchscreen,
running directly on the HYDRA-UMC's Compute Module 5 - controlling the
same [HYDRA-UMC STUDIO](https://github.com/JuanenRac/HYDRA-UMC-STUDIO)
server the browser UI, SUITE, Android, and iOS clients all talk to,
without needing a browser, monitor, keyboard, or mouse attached to the CM5.
Both physical panel sizes (5" and 7") share the exact same 1280x720 pixel
resolution, so this app ships one fixed layout, not a responsive one. This
was corrected from an earlier 1280x800 assumption before this app's own code
existed.

This app is one of **two coexisting control surfaces** on the same board:
the CM5 also drives an HDMI output for a full external monitor running the
browser UI. This DSI app complements that path with a direct, always-on
touch console at the board itself - it does not replace the browser UI,
and deliberately does not try to reproduce every one of its panels (see
section 4 below for the one screen where that trade-off is most visible).

## 2. Why Flutter, and why Linux (not Kivy)

The stack decision considered two options: a Python/Kivy stack in the style of
KlipperScreen, or Flutter. Flutter was chosen for one concrete reason:
[HYDRA-UMC-IOS-CONTROL](https://github.com/JuanenRac/HYDRA-UMC-IOS-CONTROL)
already has a complete, working Dart implementation of everything this
app also needs - the REMOTE_API.md client (`hydra_api_client.dart`,
`hydra_websocket.dart`), the state layer (`robot_view_model.dart`,
`hydra_state.dart`), and several UI patterns (jog pad, digital readouts,
status LED, MJPEG viewer) - all directly portable with zero rewrite
required, since this app runs the same language on the same framework.
A Kivy stack would have needed all of that rewritten from scratch in
Python with no existing precedent anywhere in this ecosystem. Per
[[No reference -> reuse, don't invent]], reusing the working Dart code
was the concrete, low-risk choice over introducing a brand-new toolkit.

**Correction to the record:** an earlier note that informed this
implementation described HYDRA-UMC-IOS-CONTROL as already using "a real
embedded Linux target." That was inaccurate - `HYDRA-UMC-IOS-CONTROL` has only
`ios/` and `windows/` platform folders; it has never had a `linux/` folder,
because its own real target is iOS and Windows exists there purely to
verify app logic without a Mac (see that repo's own README "Why Flutter,
not native Swift" section). This app is the first one in the ecosystem to
actually add a `linux/` platform folder, because it is the first Flutter
app here whose real deployment target genuinely is Linux (the CM5's own
OS), not a stand-in for a platform this dev machine can't build.

## 3. Wi-Fi transport - REMOTE_API.md, same contract as every other client

Identical contract to HYDRA-UMC-IOS-CONTROL's own (see that repo's own
`docs/ARCHITECTURE.md` section 2 for the endpoint-by-endpoint breakdown,
not repeated here to avoid drift) with exactly one difference: this app's
own `network/hydra_api_client.dart` sends `X-Hydra-Client: dsi/<version>` instead of
`ios`/`android`/`suite`.

HYDRA-UMC-SERVER's `serverPolicy.ts` recognizes `suite`, `android`, `ios`,
`watch` and `dsi`, so the owner can switch this app's remote access off on
its own (Config > Remote Access); `REMOTE_API.md` section 1 still lists only
the first three, which is a documentation lag on the server side, not a
behaviour of this app.

The details the other clients share also hold here: `GET /api/settings`
needs a bearer token (either role); the token reaches `/ws` as the
`hydra.bearer` subprotocol (never in the address; a server that does not
answer it is a failed connection); a server answering 400 (a command it does not have), 409 (a
robot reserved by another account) or 200 with `warnings` (nothing applied)
is shown to the operator and the optimistic change is undone; and
`GET /api/system/metrics` carries the bearer token, with `temp_is_real:
false` shown as `--`.

The **global STOP** is `POST /api/stop-all` (no body, any signed-in account).
One tap on the red STOP button at the right end of the top bar - visible on
every tab, also on the Control tab and, through the same call, in the
screen-cleaning overlay - calls `RobotViewModel.stopAll()` at once, without
waiting for any refresh, with the bearer token and the client header. The
answer (`success`, `stoppedCount`, `failedCount`, `persisted`, and per robot
`stopped`, `valvesOff`, `pumpsOff`, `reservedBy`, `error`) is shown robot by
robot under the bar; a failed robot or an unsaved stop is a warning and a
robot reserved by another account is marked (the server stops it anyway). A
network error is retried once with a 2 s timeout; a 429 (rate limit) or a 404
(older server) is answered with the per-robot `stop` for every known robot; if
nothing answers, a persistent "STOP not confirmed" banner stays until a later
STOP gets an answer. The state is read again afterwards.

While the global stop is in force (the server says so in `stop-state`, or it
refuses a command with `global-stop-latched`) a fixed notice stays under the
bar. An administrator can end it there, after a question, with
`POST /api/stop-all/release`; it moves no robot.

PLAY is off while a trajectory runs. Pause and continue are separate buttons
(continue needs a long press), and a paused robot also offers "Start from
point 1", which is always asked.

## 4. The one screen that isn't a straight port: 3D View

`ui/three_d_screen.dart` does NOT embed HYDRA-UMC STUDIO's real Three.js
scene in a WebView the way the iOS and Android apps both do. Two
independent reasons, either sufficient on its own:

1. **`webview_flutter` ships no Linux desktop implementation at all** -
   only Android/iOS/macOS (see that package's own pub.dev "Platform
   Support" table). Embedding it would compile fine on this Windows dev
   machine but throw `MissingPluginException` the moment this screen
   opened on the real CM5 - the actual target this app ships to.
2. **A full browser engine rendering a live 3D scene is a meaningfully
   heavier runtime load** than the rest of this app combined - a real
   concern on a low-power embedded CM5 driving a touchscreen directly,
   unlike a phone/tablet with its own dedicated GPU driver stack.

Instead, this screen draws a small native, dependency-free isometric
axis/position indicator (`CustomPainter`, no 3D engine, no mesh data) for
the selected robot's live X/Y/Z - useful for an at-a-glance "where is the
tool head right now," with an explicit on-screen note pointing to the real
3D scene on this same board's HDMI-connected monitor rather than silently
shipping a degraded substitute with no explanation. See
`ui/three_d_screen.dart`'s own header comment for the full reasoning, and
the root README's own "Known Follow-ups" section for what a real native
3D renderer for this screen would need.

## 5. Horizontal touch navigation, not a phone-style bottom nav

`ui/main_screen.dart` uses a persistent horizontal bar of 6 large icon+label
tabs across the top of the fixed 1280x720 frame (Dashboard/Control/Camera/
3D View/Metrics/Settings) instead of Android/iOS's own bottom
`NavigationBar` - matching the "menu tactil horizontal similar en espiritu
a KlipperScreen" the project owner asked for directly. Metrics is a new, dedicated tab (not present as its own screen on iOS/
Android, which fold a couple of those numbers into a corner of their own
Dashboard) since the DSI spec explicitly calls out system metrics as its
own catalog entry - see `ui/metrics_screen.dart`'s own header comment.

## 6. Real source layout

```text
lib/
├── main.dart
├── models/        server_info.dart, hydra_state.dart, stop_all_result.dart
├── network/       hydra_api_client.dart, hydra_websocket.dart, discovery.dart, auth_prefs.dart
├── state/         robot_view_model.dart
└── ui/            login_screen.dart, main_screen.dart, dashboard_screen.dart,
                   control_screen.dart, camera_screen.dart, three_d_screen.dart,
                   metrics_screen.dart, settings_screen.dart, widgets/
```

See the root README's own "Repository Structure" section for what each
file does - not duplicated here to avoid the 2 documents drifting apart.

## 7. Build verification - what was and wasn't actually run

This repo was originally authored on a Windows machine with no Linux build
toolchain available. That gap has since been closed: a real Ubuntu 24.04
WSL2 distro, its own Flutter SDK built from source under `~/flutter`
(kept separate from the Windows-side SDK), and the Linux desktop toolchain
(`cmake`, `ninja-build`, `libgtk-3-dev`, `clang`) installed via `apt`.
What has now actually been run for real, on this exact codebase:

- `flutter analyze` - clean, 0 issues.
- `flutter build windows` - succeeds, produces a running
  `build/windows/x64/runner/Release/hydra_umc_dsi.exe`.
- `flutter build linux --release` (from WSL2) - succeeds, produces a real
  `build/linux/x64/release/bundle/hydra_umc_dsi` (a genuine ELF binary,
  not a stub), linked against `libapp.so` and `libflutter_linux_gtk.so`
  alongside it. Launched under a real X11 display (WSLg) and stayed
  running rather than exiting immediately (observed consuming real
  CPU/memory) - the only console output was the expected
  software-rendering warnings for a VM with no GPU passthrough, no fatal
  errors.
- `flutter test` - the one smoke test in `test/widget_test.dart` passes.

`flutter create --platforms=linux,windows` generated the real `linux/`
platform folder (CMake + GTK runner code), and `linux/runner/my_application.cc`
was hand-edited for the fixed 1280x720/non-resizable window - that code
path has now actually been compiled and run, not just read.

**What remains unverified:** WSL2's Ubuntu 24.04 userspace is x86_64, not
the CM5's real aarch64 Raspberry Pi OS - a successful WSL2 build confirms
the Dart/Flutter side and the CMake+GTK runner code are sound against a
real Linux toolchain, but it is not the same as an actual CM5 run.
Whoever runs `build_linux.sh` and the `systemd/hydra-umc-dsi.service`
autostart unit for the first time on the real CM5 (or any other aarch64
Linux box) should still treat that as the real first hardware validation
of this platform target, not a formality - see the root README's own
"Known Follow-ups" section.

**One local screen at a time.** The HDMI kiosk of HYDRA-UMC-OS and this app both want `tty1` and the seat of the
console, so the installers share one setting, `HYDRA_LOCAL_SCREEN` = `hdmi` | `dsi` | `none`, read by
`kiosk/local_screen.sh` from the environment, then from `/etc/hydra-umc/local-screen.conf`, then `hdmi` (the
default). `kiosk/install_kiosk.sh` installs only for `dsi` (`--screen dsi` saves the choice and takes back the
autologin of the HDMI kiosk), a value that is none of the three stops it, and the unit skips its start, without a
failure, unless the saved setting is `dsi`. Tested against stubs (`tools/verify_kiosk_screen.py`); it has not run
on a CM5.

## 8. Relationship to the rest of the ecosystem

See the root [`README.md`](../README.md)'s own "Related Projects" section.
Same REMOTE_API.md contract as
[HYDRA-UMC SUITE](https://github.com/JuanenRac/HYDRA-UMC-SUITE),
[HYDRA-UMC-ANDROID-CONTROL](https://github.com/JuanenRac/HYDRA-UMC-ANDROID-CONTROL),
and [HYDRA-UMC-IOS-CONTROL](https://github.com/JuanenRac/HYDRA-UMC-IOS-CONTROL)
(the last of which this app borrows the most Dart code from directly),
served by [HYDRA-UMC STUDIO](https://github.com/JuanenRac/HYDRA-UMC-STUDIO),
which is the human-facing side of
[HYDRA-UMC](https://github.com/JuanenRac/HYDRA-UMC) itself - the same
board this app's own binary runs on.

## 9. The settings file, the idle behaviour and the System tab

Every tunable of the panel lives in one settings file (`/etc/hydra-umc-dsi/dsi.conf`,
or the path in `HYDRA_DSI_CONFIG`), read by `util/panel_config.dart`: `key = value`
lines, every default is the conservative one (the feature is off), a bad line keeps
the default of its key. `kiosk/dsi.conf.example` documents every key and a test keeps
the list of keys and the example in step.

* **Appliance mode** (`appliance`): the panel is a screen of its own Compute Module.
  The address is `127.0.0.1`, there is no network scan, the saved session is used at
  start-up. With `device_token_file` the panel signs in by itself with the signed token
  of its own device (`POST /api/device/login`, issued by an administrator of the server)
  at start-up and when its session cannot be renewed; without it the person signs in once.
* **Idle behaviour** (`ui/widgets/idle_gate.dart` over `util/idle_policy.dart`): after
  the configured time without a touch the backlight is dimmed, then a screen saver
  takes over, and the panel locks until the PIN of the operator is typed
  (`services/operator_pin.dart`). The lock exists only when a PIN was set, never waits
  for a robot, and leaves the global STOP on the lock screen and on the saver. Dimming
  and the saver wait while a robot plays a trajectory or a STOP is unconfirmed. The
  backlight has one owner (`services/panel_backlight.dart`) so the schedule by time of
  day does not undo the dimming.
* **System tab** (`ui/system_screen.dart`, state in `state/system_model.dart`, kept
  apart from the view model so its readings never redraw the control screens): the
  verdict of HYDRA-UMC-SAFETY-ZONES (`GET /state`, read only; only a current READY is
  green), the services of `GET /api/ecosystem/status` (an administrator can start, stop
  or restart one), the tool arms of `GET /api/tool-arms` (read only, off by default with
  `tool_arms_panel`; `models/tool_arms.dart` reads the closed shape of the contract, an old
  report is never shown as safe and a 404, 502, 503 or 504 reads "not available", never
  an empty list), and the restart buttons. A restart is asked of the role first, then
  of the person, and is written to an audit trail and to the journal. The screen restart
  closes the app for the service supervisor to start again; the server restart uses
  `POST /api/admin/restart` (administrators); the whole Compute Module
  (`POST /api/system/reboot`, loopback only) needs `reboot_action = host` and
  `reboot_host_allowed = on` in the file, the panel being the one that runs on it, and
  two confirmations.
* **Shared contract with the phone apps**: the command names and limits, the jog step
  that the server keeps and HOME/RESET come from `docs/robot_command_contract.json`
  (an identical copy of the one the Android and iOS apps use), turned into
  `lib/models/robot_command_contract.dart` by `tools/gen_command_contract.py`, which
  the CI check refuses to see out of date.
* **Screen listening**: the screens listen to the fields they draw (`context.select`),
  not to the whole view model; `test/selector_rebuild_test.dart` counts the widgets
  Flutter rebuilds.

## 10. The same screens on the controller

In the target design the display hangs from the STM32H757, which runs the whole interface so that the panel keeps showing the state and stopping the machine when the host stops answering (the design is in `docs/DSI_EN_H757.md` of the HYDRA-UMC repository). This app and that firmware are two renderers of the same screens: `docs/ui/ui_spec.json` (closed schema `ui_spec.schema.json`) lists the screens, widgets, signals and actions and `docs/ui/i18n.json` the texts in eight languages. They are a copy of `src/ui_h757/spec` of HYDRA-UMC, kept by `tools/sync_ui_spec.py`, and `test/ui_spec_parity_test.dart` checks that the texts linked to a key of this app (`lib/l10n`) are the same in every language and that every screen of the panel has a screen here, except the alarms screen, which the panel alone has. What the app has and the panel does not: the live camera video, the 3D scene, the server options, the ecosystem restart, the pairing and the audit view. The panel is landscape only, shows a still thumbnail of the camera (the video stays in this app) and has an optional operator PIN, off by default, that never gates STOP; its pad is the modal screen `unlock`, whose counterpart here is `lib/ui/widgets/pin_pad.dart`. None of this has run on a display.
