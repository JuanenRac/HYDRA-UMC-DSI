// =============================================================================
// HYDRA-UMC DSI (Flutter) - state/robot_view_model.dart
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
//
// Single ChangeNotifier every screen listens to via Provider - the same as
// HYDRA-UMC-IOS-CONTROL's own state/robot_view_model.dart (same Dart/
// Flutter stack, reused directly).
// Every write goes through sendAtomicCommand(), which POSTs the real atomic
// POST /api/robot/:id/command endpoint instead of overwriting the whole
// settings tree - see that file's own header comment for the full
// reasoning, unchanged here.
//
// One addition over the iOS version: hydraInfo, a lightweight periodic poll
// of GET /api/hydra-info (hostname/controllerCount/robotCount/uptime) for
// this app's own dedicated Metrics screen (ui/metrics_screen.dart) - the
// iOS/Android apps fold a couple of these numbers into their Dashboard, but
// the DSI spec calls for system metrics as its own catalog entry, so this
// app polls a slightly larger set on its own timer instead of stealing
// dashboard screen space for it.
// =============================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'package:hydra_umc_app_common/hydra_umc_app_common.dart' show LanguagePrefsCore;
import '../l10n/app_localizations.dart';
import '../network/shared_preferences_store.dart';
import '../models/access.dart';
import '../models/can_ota_progress.dart';
import '../models/connection_history.dart';
import '../models/contract_v2.dart';
import '../models/hydra_state.dart';
import '../models/robot_command_contract.dart';
import '../models/server_info.dart';
import '../models/server_security.dart';
import '../models/stop_all_result.dart';
import '../network/listen_only_gate.dart';
import '../network/auth_prefs.dart';
import '../network/client_prefs.dart';
import '../network/hydra_api_client.dart';
import '../network/hydra_websocket.dart';
import '../network/tls_settings.dart';
import '../services/operator_pin.dart';
import '../util/home_reset.dart';
import '../util/pairing_link.dart';
import '../util/panel_config.dart';
import '../util/panel_defaults.dart';
import 'hydra_error.dart';

class SystemMetrics {
  final int cpuLoad;
  final int memoryUsage;
  final double temp;
  final int uptime;
  /// False when the host has no temperature sensor: the server then reports
  /// a made-up 45-55 degrees (temp_is_real: false) that must not be shown as
  /// a reading or coloured with the alarm thresholds.
  final bool tempIsReal;
  SystemMetrics({
    required this.cpuLoad,
    required this.memoryUsage,
    required this.temp,
    required this.uptime,
    this.tempIsReal = true,
  });
}

/// Why the audit record could not be read, for the sentence the screen shows.
enum AuditFailure { forbidden, unavailable, session, network, other }

class RobotViewModel extends ChangeNotifier {
  // injectable for real test coverage of the login/_attemptTokenRefresh/
  // logout() lifecycle - same DI pattern this app already uses for
  // HydraApiClient's own {http.Client? client} and AuthPrefs' own
  // {SecureTokenBackend? secureBackend}. Defaults to a real AuthPrefs()
  // (backed by real platform secure storage) for every actual screen.
  final AuthPrefs _authPrefs;
  final ClientPrefs _clientPrefs = ClientPrefs();
  final TlsPrefs _tlsPrefs = TlsPrefs();

  /// How the app reaches the server and what it trusts (see network/tls_settings.dart).
  TlsSettings tlsSettings = const TlsSettings();
  final LanguagePrefsCore _languagePrefs = LanguagePrefsCore(SharedPreferencesPrefsStore());

  /// The saved language as one the app ships, or null: MaterialApp then follows the language of the system.
  Future<Locale?> _savedLocale() async {
    final code = await _languagePrefs.loadLanguageCode(AppLocalizations.supportedLocales.map((locale) => locale.languageCode));
    if (code == null) return null;
    return AppLocalizations.supportedLocales.firstWhere((locale) => locale.languageCode == code);
  }

  RobotViewModel({AuthPrefs? authPrefs, PanelConfig? config, OperatorPin? operatorPin, Future<String?> Function(String path)? deviceTokenReader})
      : _authPrefs = authPrefs ?? AuthPrefs(),
        _configOverride = config,
        _deviceTokenReader = deviceTokenReader ?? _readTokenFile,
        pin = operatorPin ?? OperatorPin() {
    if (config != null) panelConfig = config;
  }

  /// Reads the file that holds the token of this device; null when it cannot be read. A test hands in its own reader.
  final Future<String?> Function(String path) _deviceTokenReader;

  static Future<String?> _readTokenFile(String path) async {
    try {
      return await File(path).readAsString();
    } catch (_) {
      return null;
    }
  }

  /// The settings file of the panel (util/panel_config.dart): the defaults until [init] has read it.
  PanelConfig panelConfig = PanelConfig.defaults;
  final PanelConfig? _configOverride;

  /// The PIN of the operator that unlocks the panel after the idle lock (services/operator_pin.dart).
  final OperatorPin pin;

  HydraState state = HydraState();
  HydraApiClient? apiClient;
  HydraWebSocket? _ws;
  Timer? _metricsTimer;

  // Per-command-name debounce for _sendAtomicCommand()'s own network send -
  // a dragged Slider's onChanged fires many times a second (setSpeed's own
  // real caller, ui/control_screen.dart), and until this existed every one
  // of those ticks fired its own real POST /api/robot/:id/command, unlike
  // HYDRA-UMC-ANDROID-CONTROL's own equivalent sendAtomicCommand(), which
  // already debounces setSpeed 300ms for exactly this reason - this port
  // (and HYDRA-UMC-IOS-CONTROL's own, fixed the same way) had the same gap
  // the Android app already closed. Keyed by command name so debouncing
  // 'speed' can never coalesce away or delay an unrelated command (e.g. a
  // jog or E-STOP) that happens to fire during the same debounce window.
  final Map<String, Timer> _debounceTimers = {};
  Timer? _hydraInfoTimer;

  // Per-robot generation counter guarding _sendAtomicCommand()'s own
  // rollback-on-failure below. A held jog button fires a new command
  // roughly every 150ms while the API call it's rolling back from can take
  // up to the 5s network timeout - so several commands for the same robot
  // can be in flight at once. Without this guard, an early command failing
  // AFTER later ones already applied (and possibly already succeeded)
  // would restore its own stale pre-mutation snapshot over top of that
  // newer state, silently erasing real progress the operator already
  // made. Same guard as HYDRA-UMC-IOS-CONTROL's own robot_view_model.dart
  // (see the delta-sync design).
  final Map<dynamic, int> _commandGeneration = {};

  // Jog commands on the wire, per robot. A held button repeats every 150 ms;
  // on a slow link the POSTs would pile up and still be applied after the
  // button was released. While one is in flight the next tick is dropped.
  final Map<dynamic, int> _jogsInFlight = {};

  // One session renewal at a time, however many requests and socket events
  // notice the expired token together: the refresh token is single-use, so a
  // second parallel refresh would be refused and end a session that was fine.
  Future<bool>? _renewalInFlight;
  bool _handlingWsAuthFailure = false;

  // The sign-out in progress: a login that starts meanwhile waits for it, or
  // its fresh token would be erased by the logout still running.
  Future<void>? _pendingLogout;

  bool _disposed = false;

  @override
  void notifyListeners() {
    // A request still on the wire can finish after the model was disposed.
    if (_disposed) return;
    super.notifyListeners();
  }

  ServerInfo? activeServer;
  bool isLoggedIn = false;
  HydraError? lastError;
  String connectionStatus = 'disconnected';

  /// The live progress of a flash cycle of a board (WebSocket message `canota_progress`), empty when none runs or the socket is closed.
  /// Read-only: the panel shows the cycle the server reports and starts none.
  final ValueNotifier<CanOtaProgress?> canOtaProgressListenable = ValueNotifier<CanOtaProgress?>(null);
  dynamic selectedRobotId;
  SystemMetrics? metrics;
  Map<String, dynamic>? hydraInfo;

  // Explicit language override (null = follow the OS locale) - persisted
  // via LanguagePrefsCore, loaded in init(), read by main.dart's own
  // MaterialApp.locale and changed from ui/settings_screen.dart.
  Locale? languageOverride;

  Future<void> setLanguage(String? languageCode) async {
    await _languagePrefs.saveLanguage(languageCode);
    languageOverride = await _savedLocale();
    notifyListeners();
  }

  Future<void> init() async {
    panelConfig = _configOverride ?? await PanelConfig.load();
    pin
      ..maxAttempts = panelConfig.pinMaxAttempts
      ..lockoutSeconds = panelConfig.pinLockoutSeconds;
    await pin.load();
    homeResetEnabled = await _clientPrefs.loadHomeReset(RobotCommandContract.homeResetEnabledByDefault);
    pairingEnabled = await _clientPrefs.loadPairing(false);
    languageOverride = await _savedLocale();
    tlsSettings = await _tlsPrefs.load();
    TlsSettingsStore.current = tlsSettings;
    // The controller id of this installation: made once, kept, and adopted here.
    conditionalMode = ConditionalMode.fromKey(await _clientPrefs.loadConditionalMode());
    confirmPlay = await _clientPrefs.loadConfirmPlay();
    listenOnly = await _clientPrefs.loadListenOnly();
    ListenOnlyGate.enabled = listenOnly;
    final storedControllerId = await _clientPrefs.loadControllerId();
    if (isValidControllerId(storedControllerId)) {
      HydraApiClient.controllerId = storedControllerId!;
    } else {
      await _clientPrefs.saveControllerId(HydraApiClient.controllerId);
    }
    final stored = await _authPrefs.loadConnection();
    // An appliance panel talks to the server of its own machine: a connection saved earlier for another host is not restored, so the token of
    // this device is never sent there.
    final saved = (stored != null && panelConfig.appliance && !TlsPolicy.isLoopback(stored.$1)) ? null : stored;
    final token = await _authPrefs.loadToken();
    if (saved != null) {
      final (host, port) = saved;
      // The scheme this server was last seen on: one that answered TLS is not
      // probed over plain http again at start-up.
      final useTls = await _authPrefs.loadUseTls();
      final client = HydraApiClient(host, port, useTls: useTls);
      client.authToken = token;
      apiClient = client;
      activeServer = ServerInfo(host: host, port: port, useTls: useTls);
      isLoggedIn = token != null;
    }
    notifyListeners();
    // A restored session needs the same connect() step login() runs (fetch
    // settings, open the WS, start the polling).
    if (isLoggedIn) await connect();
    // An appliance panel with a token of its own signs in without a person.
    if (!isLoggedIn && await deviceSignIn()) return;
  }

  /// Appliance mode with `device_token_file`: exchanges the token of this device for a short sign-in on this machine's
  /// own server (`POST /api/device/login`). False (and nothing changes) when the mode or the file is not set, the file
  /// cannot be read or holds nothing, or the server refuses the token (the person can still sign in by hand).
  Future<bool> deviceSignIn({String host = panelDefaultHost, int port = panelDefaultPort}) async {
    final path = panelConfig.deviceTokenFile;
    if (!panelConfig.appliance || path.isEmpty) return false;
    final raw = await _deviceTokenReader(path);
    final deviceToken = raw?.trim();
    if (deviceToken == null || deviceToken.isEmpty) return false;
    final previous = apiClient;
    final client = HydraApiClient(host, port);
    try {
      final resp = await client.deviceLogin(deviceToken);
      final token = resp['token'] as String?;
      if (resp['success'] != true || token == null) {
        client.close();
        return false;
      }
      previous?.close();
      client.authToken = token;
      apiClient = client;
      isLoggedIn = true;
      activeServer = ServerInfo(host: host, port: port, useTls: client.usesTls);
      await _authPrefs.saveConnection(host, port);
      await _authPrefs.saveUseTls(client.usesTls);
      await _authPrefs.saveToken(token, 'device', refreshToken: resp['refreshToken'] as String?, replaceRefreshToken: true);
      lastError = null;
      notifyListeners();
      await connect();
      return true;
    } catch (_) {
      client.close();
      return false;
    }
  }

  // The robots of one session are never shown, nor commanded, through the connection of another.
  void _forgetRobots() {
    state = HydraState();
    selectedRobotId = null;
  }

  Future<bool> login(ServerInfo server) async {
    _myUsername = null;
    _forgetRobots();
    // A sign-out still erasing the previous session must finish first.
    await _pendingLogout;
    // Close out any previous session's client before replacing it - each
    // HydraApiClient owns its own http.Client.
    apiClient?.close();
    // A server that already answered over TLS (the one saved, or the one the list probed) is not asked in the clear again.
    final saved = await _authPrefs.loadConnection();
    final savedTls = saved != null && saved.$1 == server.host && saved.$2 == server.port && await _authPrefs.loadUseTls();
    final client = HydraApiClient(server.host, server.port, useTls: server.useTls || savedTls);
    apiClient = client;
    try {
      final resp = await client.login(server.username, server.password);
      final token = resp['token'] as String?;
      if (resp['success'] != true || token == null) {
        lastError = const HydraError(HydraErrorKind.loginFailed);
        notifyListeners();
        return false;
      }
      client.authToken = token;
      isLoggedIn = true;
      // login() resolves the scheme itself, so the server we are now signed in
      // to carries the scheme it really uses.
      activeServer = server.copyWith(useTls: client.usesTls);
      await _authPrefs.saveConnection(server.host, server.port);
      await _authPrefs.saveUseTls(client.usesTls);
      // A login REPLACES the stored refresh token: a server without refresh
      // tokens leaves none behind from the previous account.
      final refreshToken = resp['refreshToken'] as String?;
      await _authPrefs.saveToken(token, server.username, refreshToken: refreshToken, replaceRefreshToken: true);
      lastError = null;
      notifyListeners();
      await connect();
      return true;
    } catch (e) {
      lastError = isTlsFailure(e)
          ? const HydraError(HydraErrorKind.tlsFailed)
          : HydraError(HydraErrorKind.loginError, {'error': '$e'});
      notifyListeners();
      return false;
    }
  }

  void logout() {
    _myUsername = null;
    claims = const [];
    safetyByRobot.clear();
    jogArmedUntil.clear();
    isLoggedIn = false;
    _ws?.disconnect();
    _metricsTimer?.cancel();
    _hydraInfoTimer?.cancel();
    // A pending debounced command (a speed change) would otherwise be sent
    // after sign-out, with no token, and answer with a 401.
    for (final timer in _debounceTimers.values) {
      timer.cancel();
    }
    _debounceTimers.clear();
    _jogsInFlight.clear();
    stopAllResult = null;
    stopAllUnconfirmed = false;
    globalStopLatched = false;
    _forgetRobots();
    // The bearer token also leaves the live client, not just the stored copy.
    final client = apiClient;
    client?.authToken = null;
    _pendingLogout = _finishLogout(client);
    notifyListeners();
  }

  // Strictly in order: read the refresh token, revoke it on the server
  // (best-effort), then erase the stored session.
  Future<void> _finishLogout(HydraApiClient? client) async {
    try {
      final refreshToken = await _authPrefs.loadRefreshToken();
      if (client != null && refreshToken != null) await client.logoutRemote(refreshToken);
    } finally {
      await _authPrefs.clearToken();
    }
  }

  // The session is over for good (the token is dead and could not be
  // renewed): tell the user and sign out completely - socket, polling, timers
  // and stored tokens - not just flip the flag.
  void _forceLogout() {
    if (!isLoggedIn) return;
    lastError = const HydraError(HydraErrorKind.wsAuthRejected);
    connectionStatus = 'disconnected';
    // A STOP that was never answered stays said on the sign-in screen: the robots may still be moving.
    final unconfirmed = stopAllUnconfirmed;
    logout();
    stopAllUnconfirmed = unconfirmed;
    notifyListeners();
  }

  Future<bool> _attemptTokenRefresh() async {
    final client = apiClient;
    final server = activeServer;
    if (client == null || server == null) return false;
    final refreshToken = await _authPrefs.loadRefreshToken();
    if (refreshToken == null) return _renewWithDeviceToken(client);
    try {
      final resp = await client.refresh(refreshToken);
      final newToken = resp['token'] as String?;
      if (resp['success'] != true || newToken == null) return await _renewWithDeviceToken(client);
      client.authToken = newToken;
      final username = await _authPrefs.loadUsername() ?? server.username;
      await _authPrefs.saveToken(newToken, username, refreshToken: resp['refreshToken'] as String?);
      lastError = null;
      notifyListeners();
      return true;
    } catch (e) {
      return _renewWithDeviceToken(client);
    }
  }

  // The session cannot be renewed with its refresh token: an appliance panel that holds the token of its own
  // device asks the server for a new sign-in with it (a revoked or expired device token is refused there).
  Future<bool> _renewWithDeviceToken(HydraApiClient client) async {
    final path = panelConfig.deviceTokenFile;
    if (!panelConfig.appliance || path.isEmpty) return false;
    // The token of this device belongs to the server of this machine: never to another host.
    final current = activeServer;
    if (current != null && !TlsPolicy.isLoopback(current.host)) return false;
    final deviceToken = (await _deviceTokenReader(path))?.trim();
    if (deviceToken == null || deviceToken.isEmpty) return false;
    try {
      final resp = await client.deviceLogin(deviceToken);
      final token = resp['token'] as String?;
      if (resp['success'] != true || token == null) return false;
      client.authToken = token;
      await _authPrefs.saveToken(token, 'device', refreshToken: resp['refreshToken'] as String?, replaceRefreshToken: true);
      lastError = null;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  // The single entry to renewing the session: callers that arrive while a
  // renewal is running share its result instead of starting their own.
  @visibleForTesting
  Future<bool> renewSessionForTest() => _renewSession();

  Future<bool> _renewSession() {
    final inFlight = _renewalInFlight;
    if (inFlight != null) return inFlight;
    final renewal = _attemptTokenRefresh().whenComplete(() => _renewalInFlight = null);
    _renewalInFlight = renewal;
    return renewal;
  }

  // Runs [call] with the session's token. An expired or invalid token (a 403
  // TOKEN_EXPIRED / TOKEN_INVALID, or a 401) renews the session once and
  // repeats the call; any other answer, or a failed renewal, reaches the
  // caller as it came.
  Future<T> _authed<T>(Future<T> Function(HydraApiClient client) call) async {
    final client = apiClient;
    if (client == null) throw HydraApiException('Not connected');
    try {
      return await call(client);
    } on HydraApiException catch (e) {
      if (!e.isSessionProblem) rethrow;
      if (!await _renewSession()) rethrow;
      return await call(apiClient ?? client);
    }
  }

  // The server closed (or announced it would close) the socket because the
  // token is dead: the error frame and the 1008 close that follows it about
  // 100 ms later are ONE event. Renew once and reopen the socket with the new
  // token; only a failed renewal signs the user out.
  Future<void> _onWsAuthFailure(ServerInfo server) async {
    if (_handlingWsAuthFailure) return;
    _handlingWsAuthFailure = true;
    try {
      if (await _renewSession()) {
        final client = apiClient;
        if (client != null && isLoggedIn) _setupWebSocket(server, client.authToken, client.usesTls);
      } else {
        _forceLogout();
      }
    } finally {
      _handlingWsAuthFailure = false;
    }
  }

  Future<void> connect() async {
    final server = activeServer;
    final client = apiClient;
    if (server == null || client == null) return;
    connectionStatus = 'connecting';
    // what another server said does not hold for this one: it says it again on the new socket
    globalStopLatched = false;
    notifyListeners();

    try {
      // Through _authed(): a token that expired while the panel was off is
      // renewed with the refresh token instead of ending the session.
      final settings = await _authed((c) => c.getSettings());
      state = HydraState(settings);
      _ensureSelectedRobot();
      if (client.usesTls) unawaited(_authPrefs.saveUseTls(true));
      notifyListeners();
    } catch (e) {
      lastError = isTlsFailure(e)
          ? const HydraError(HydraErrorKind.tlsFailed)
          : HydraError(HydraErrorKind.fetchFailed, {'error': '$e'});
      connectionStatus = 'error';
      if (e is HydraApiException && e.isSessionProblem) {
        // The token is dead and could not be renewed. Sign out for real and
        // stop here: the socket and the polling for a session that no longer
        // exists only kept running behind the login screen.
        _forceLogout();
        return;
      }
      notifyListeners();
    }

    _setupWebSocket(server, client.authToken, client.usesTls);
    _startMetricsLoop(client);
    _startHydraInfoLoop(client);
  }

  void _setupWebSocket(ServerInfo server, String? token, bool useTls) {
    _ws?.disconnect();
    _ws = HydraWebSocket(
      host: server.host,
      port: server.port,
      useTls: useTls,
      token: token,
      onStatus: (status) {
        if (status == WsStatus.disconnected) canOtaProgressListenable.value = null;
        connectionStatus = switch (status) {
          WsStatus.connecting => 'connecting',
          WsStatus.connected => 'connected',
          WsStatus.disconnected => 'disconnected',
        };
        notifyListeners();
      },
      onSettings: (payload) {
        state = HydraState(payload);
        _ensureSelectedRobot();
        notifyListeners();
      },
      onDelta: _applyRobotDelta,
      onClaims: _applyClaimsPush,
      onStopState: applyStopState,
      onCanOtaProgress: applyCanOtaProgress,
      onError: (error) {
        lastError = error;
        // The server's "Access denied" frame and the 1008 close that follows
        // it (the WS layer's wsAuthRejected) mean the same thing: this token
        // is dead. A client-side connection failure is never an auth one.
        final isAuthFailure = error.kind == HydraErrorKind.wsAuthRejected ||
            (error.kind == HydraErrorKind.serverMessage &&
                ((error.params['message'] ?? '').contains('denied') ||
                    (error.params['message'] ?? '').contains('token')));
        if (isAuthFailure) unawaited(_onWsAuthFailure(server));
        notifyListeners();
      },
    )..connect();
  }

  /// The progress of a flash cycle the server pushed (WebSocket message `canota_progress`). A message with a phase the panel does not know leaves what is shown as it was.
  @visibleForTesting
  void applyCanOtaProgress(Map<String, dynamic> message) {
    final progress = CanOtaProgress.fromMessage(message);
    if (progress != null) canOtaProgressListenable.value = progress;
  }

  static int _asInt(dynamic v) => v is num ? v.toInt() : 0;

  SystemMetrics _metricsFrom(Map<String, dynamic> m) => SystemMetrics(
        cpuLoad: _asInt(m['cpu_load']),
        memoryUsage: _asInt(m['memory_usage']),
        temp: m['temp'] is num ? (m['temp'] as num).toDouble() : 0.0,
        uptime: _asInt(m['uptime']),
        tempIsReal: m['temp_is_real'] != false,
      );

  void _startMetricsLoop(HydraApiClient client) {
    _metricsTimer?.cancel();
    _metricsTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      try {
        // Carries the bearer token: a server run with
        // HYDRA_UMC_INFO_AUTH=required answers 401 to the open read.
        metrics = _metricsFrom(await client.getSystemMetrics());
        notifyListeners();
      } catch (_) {
        // best-effort background poll - a miss doesn't clear the last known reading
      }
    });
    // First reading right away instead of after the first 5 s.
    unawaited(client.getSystemMetrics().then((m) {
      metrics = _metricsFrom(m);
      notifyListeners();
    }).catchError((_) {}));
  }

  void _startHydraInfoLoop(HydraApiClient client) {
    _hydraInfoTimer?.cancel();
    Future<void> poll() async {
      final info = await client.getHydraInfo();
      if (info != null) {
        hydraInfo = info;
        notifyListeners();
      }
    }

    unawaited(poll());
    _hydraInfoTimer = Timer.periodic(const Duration(seconds: 10), (_) => poll());
  }

  /// Applies one {controllerId, robotId, patch, cameraId?, cameraPatch?}
  /// delta in place onto state.raw's own nested Maps, as
  /// HYDRA-UMC-IOS-CONTROL's own robot_view_model.dart does. Looks the robot up
  /// by controllerId + robotId directly rather than via
  /// HydraState.robotById() (which only searches activeController) - a
  /// delta can legitimately target a robot in a non-active controller in a
  /// multi-controller swarm. Validates the robot exists locally BEFORE
  /// touching anything: if it doesn't, the delta is discarded and a full
  /// reload is forced instead of ever creating a "ghost" robot from a
  /// partial patch - the delta-sync design mitigation (b),
  /// non-optional.
  void _applyRobotDelta(Map<String, dynamic> msg) {
    final controllerId = msg['controllerId'];
    final robotId = msg['robotId'];
    final patch = msg['patch'];
    if (controllerId is! String || patch is! Map) return;
    Map<String, dynamic>? targetRobot;
    Map<String, dynamic>? targetCamera;
    for (final c in (state.raw['controllers'] as List? ?? const [])) {
      if (c is! Map || c['id'] != controllerId) continue;
      for (final r in (c['robots'] as List? ?? const [])) {
        if (r is Map && r['id'] == robotId) {
          targetRobot = r as Map<String, dynamic>;
          break;
        }
      }
      final cameraId = msg['cameraId'];
      if (cameraId != null) {
        for (final cam in (c['cameras'] as List? ?? const [])) {
          if (cam is Map && cam['id'] == cameraId) {
            targetCamera = cam as Map<String, dynamic>;
            break;
          }
        }
      }
      break;
    }
    if (targetRobot == null) {
      final client = apiClient;
      if (client != null) {
        unawaited(client.getSettings().then((settings) {
          state = HydraState(settings);
          _ensureSelectedRobot();
          notifyListeners();
        }).catchError((_) {}));
      }
      return;
    }
    targetRobot.addAll(patch.cast<String, dynamic>());
    final cameraPatch = msg['cameraPatch'];
    if (targetCamera != null && cameraPatch is Map) {
      targetCamera.addAll(cameraPatch.cast<String, dynamic>());
    }
    notifyListeners();
  }

  void _ensureSelectedRobot() {
    final robots = state.activeController?.robots ?? const [];
    if (selectedRobotId == null || robots.every((r) => r.id != selectedRobotId)) {
      selectedRobotId = robots.isNotEmpty ? robots.first.id : null;
    }
  }

  /// The camera that shows [robot]: the one whose assignedRobotId is this
  /// robot, else the robot's own id. The server indexes its streams by camera id.
  dynamic cameraIdFor(RobotView robot) {
    for (final cam in state.activeController?.cameras ?? const <Map<String, dynamic>>[]) {
      if (cam['assignedRobotId'] == robot.id && cam['id'] != null) return cam['id'];
    }
    return robot.id;
  }

  /// The base address of the server as the client has learned it (http or https).
  String? get serverBaseUrl => apiClient?.baseUrl ?? activeServer?.baseUrl;

  /// The error was shown to the user: forget it, so the same kind of error
  /// (the const ones are identical objects) is shown again if it happens again.
  void acknowledgeError() {
    lastError = null;
  }

  RobotView? get selectedRobot => selectedRobotId == null ? null : state.robotById(selectedRobotId);
  List<RobotView> get robots => state.activeController?.robots ?? const [];

  void selectRobot(dynamic robotId) {
    selectedRobotId = robotId;
    notifyListeners();
  }

  /// Applies [command]/[params] to [robotId] (defaults to the selected
  /// robot) and, when [propagateToCombined] is true, its own combinedWith
  /// siblings too - locally for instant UI feedback via [localMutate], then
  /// via the real atomic endpoint.
  Future<void> _sendAtomicCommand(
    String command, {
    Map<String, dynamic>? params,
    bool propagateToCombined = false,
    dynamic robotIdOverride,
    Duration debounce = Duration.zero,
    required void Function(RobotView) localMutate,
  }) async {
    if (listenOnly && command != 'stop' && command != 'disable') return;
    final robotId = robotIdOverride ?? selectedRobotId;
    if (robotId == null) return;
    final target = state.robotById(robotId);
    if (target == null) {
      lastError = const HydraError(HydraErrorKind.robotNotFound);
      notifyListeners();
      return;
    }

    final client = apiClient;
    if (client == null) {
      // Nothing to roll back yet (no mutation applied below) - but it must
      // not be a silent no-op with zero feedback, or a stray command
      // fired while disconnected would just vanish with no sign anything was
      // wrong.
      lastError = const HydraError(HydraErrorKind.notConnected);
      notifyListeners();
      return;
    }

    // A jog the server requires to be armed and that is not, or one above the
    // limit it holds for this robot's model, is not sent at all (the server
    // checks both again). Checked before the optimistic change, like the client above.
    if (command == 'jog' || command == 'table') {
      if (jogNeedsArming(robotId)) {
        lastError = const HydraError(HydraErrorKind.jogNotArmed);
        notifyListeners();
        return;
      }
      final amount = params?['amount'];
      // A table move is checked as a whole, and a relative one also by where it ends.
      final double? exceeded;
      if (command == 'table') {
        final xy = target.xyTablePos;
        exceeded = params == null
            ? null
            : tableLimitExceeded(
                params,
                safetyByRobot[robotId]?.jog,
                currentX: (xy['x'] as num?)?.toDouble() ?? 0.0,
                currentY: (xy['y'] as num?)?.toDouble() ?? 0.0,
              );
      } else {
        exceeded = jogLimitExceeded(
          amount is num ? amount.toDouble() : 0.0,
          safetyByRobot[robotId]?.jog,
          absolute: params?['absolute'] == true,
        );
      }
      if (exceeded != null) {
        lastError = HydraError(HydraErrorKind.jogOverLimit, {'limit': formatLimit(exceeded)});
        notifyListeners();
        return;
      }
    }

    final affectedIds = <dynamic>[robotId];
    if (propagateToCombined) affectedIds.addAll(target.combinedWith);

    // Deep-copy snapshot of every affected robot's raw state before
    // mutating: localMutate() writes straight into raw's own nested
    // maps/lists in place, so a shallow copy could not undo anything.
    //
    // Applied unconditionally here, even when `debounce` delays the actual
    // network send below - a dragged Slider still needs instant per-tick
    // visual feedback; only the real POST round-trip is worth coalescing.
    final snapshots = <dynamic, Map<String, dynamic>>{};
    final myGeneration = <dynamic, int>{};
    for (final id in affectedIds) {
      final r = state.robotById(id);
      if (r != null) {
        snapshots[id] = jsonDecode(jsonEncode(r.raw)) as Map<String, dynamic>;
        localMutate(r);
        myGeneration[id] = _commandGeneration[id] = (_commandGeneration[id] ?? 0) + 1;
      }
    }
    notifyListeners();

    final payload = <String, dynamic>{'command': command};
    if (params != null) payload['params'] = params;

    void rollback() {
      for (final entry in snapshots.entries) {
        // Skip the rollback if a newer command for this same robot has
        // already started since this one's snapshot was taken (see
        // _commandGeneration's own header comment) - this failure is stale,
        // and restoring its snapshot now would overwrite whatever that
        // newer command already applied.
        if (_commandGeneration[entry.key] != myGeneration[entry.key]) continue;
        final r = state.robotById(entry.key);
        if (r != null) {
          r.raw
            ..clear()
            ..addAll(entry.value);
        }
      }
    }

    final isStop = command == 'stop';
    final isJog = command == 'jog' || command == 'table';

    Future<void> send() async {
      if (isJog) _jogsInFlight[robotId] = (_jogsInFlight[robotId] ?? 0) + 1;
      try {
        final answer = await _postCommandConditionally(robotId, command, payload);
        final warnings = _commandWarnings(answer);
        if (warnings != null) {
          // The server answered 200 but applied nothing (a speed outside its
          // range, a malformed jog): the same as a failure.
          rollback();
          lastError = HydraError(HydraErrorKind.commandNotApplied, {'command': command, 'reason': warnings});
          notifyListeners();
          return;
        }
        lastError = null;
        // The server disarms the jog on a stop.
        if (isStop) jogArmedUntil.remove(robotId);
        notifyListeners();
      } catch (e) {
        // Catches everything, not just HydraApiException: a plain network
        // failure (timeout, connection refused, DNS failure) throws
        // TimeoutException/SocketException/http's own ClientException, none
        // of which is a HydraApiException. Roll back to the pre-mutation
        // snapshot and surface the failure (see ui/main_screen.dart's own
        // lastError listener) instead of leaving the UI showing a command
        // that never reached the robot.
        rollback();
        // An older server does not have `reset`: remember it, so the button explains instead of sending again.
        if (command == RobotCommandContract.reset && e is HydraApiException && isUnknownCommandAnswer(e.statusCode, e.code, e.serverMessage)) {
          homeResetServerSupports = false;
        }
        lastError = _commandError(command, e);
        // The robot changed since this app read it: read it again so the screen shows what it is now.
        if (e is HydraApiException && e.isRevisionMismatch) unawaited(_refreshRobot(robotId));
        // The arming ended (it times out, or a stop cleared it): the screen offers to arm again.
        if (e is HydraApiException && e.isJogNotArmed) jogArmedUntil.remove(robotId);
        if (e is HydraApiException && e.isSessionProblem) {
          // The renewal inside _authed() already failed: the session is over.
          _forceLogout();
        }
        notifyListeners();
      } finally {
        if (isJog) {
          final left = (_jogsInFlight[robotId] ?? 1) - 1;
          if (left <= 0) {
            _jogsInFlight.remove(robotId);
          } else {
            _jogsInFlight[robotId] = left;
          }
        }
      }
    }

    // Debounced (same real mechanism as HYDRA-UMC-ANDROID-CONTROL's own
    // sendAtomicCommand): cancel any still-pending send for this exact
    // command name, then schedule a new one after `debounce` - a rapid
    // burst of calls for the same command (e.g. every Slider drag frame)
    // collapses into exactly one real POST once the drag settles.
    _debounceTimers.remove(command)?.cancel();
    if (debounce > Duration.zero) {
      _debounceTimers[command] = Timer(debounce, send);
    } else {
      await send();
    }
  }

  // A STOP is posted with short timeouts and, when nobody answers (a network
  // failure, not a refusal), sent again up to 3 times in about a second. An
  // answer from the server, of any kind, is final.
  Future<Map<String, dynamic>> _postWithRetry(
    dynamic robotId,
    Map<String, dynamic> payload, {
    required bool urgent,
    String? ifMatch,
  }) async {
    var attempt = 0;
    while (true) {
      try {
        return await _authed(
          (c) => c.postRobotCommand(
            robotId,
            payload,
            timeout: urgent ? const Duration(seconds: 2) : const Duration(seconds: 5),
            ifMatch: ifMatch,
          ),
        );
      } on HydraApiException {
        rethrow; // the server answered: not a delivery problem
      } catch (_) {
        if (!urgent || attempt >= 2) rethrow;
      }
      attempt++;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }

  // Conditional writes (contract v2, block 2): every write carries the revision of the robot this app last saw
  // (If-Match), and the server refuses it with 412 when the robot changed in between.

  /// Which writes are checked (chosen in the list of reservations); the standard mode by default.
  ConditionalMode conditionalMode = ConditionalMode.standard;

  /// The last revision seen of each robot.
  late final RevisionTracker revisions = RevisionTracker(() => conditionalMode);

  // Whether the server was last seen to understand the `table` command (true until it says otherwise).
  bool _tableCommandSupported = true;

  /// When the server last pushed the reservations (this device's clock); null before the first push.
  DateTime? claimsPushedAt;

  // ---- HOME/RESET ---------------------------------------------------------
  //
  // Takes the selected robot to its zero position through the server's `reset` command (the same as the Android and
  // iOS apps; util/home_reset.dart holds the rules). It moves a real robot, so it is off until the person turns it on
  // and it asks twice.

  /// HOME/RESET switch; off until the person turns it on, the default comes from the contract.
  bool homeResetEnabled = RobotCommandContract.homeResetEnabledByDefault;

  /// False once the server answered that it does not know `reset`; the button then explains instead of sending.
  bool homeResetServerSupports = true;

  /// The confirmation in steps of the reset; shared so the second step must follow the first.
  final HomeResetConfirmation homeResetConfirmation = HomeResetConfirmation(
    steps: RobotCommandContract.homeResetConfirmSteps,
    window: const Duration(milliseconds: RobotCommandContract.homeResetConfirmWindowMs),
  );

  /// Chooses whether HOME/RESET is offered, and keeps the choice. Switching it off also drops a confirmation under way.
  Future<void> setHomeResetEnabled(bool value) async {
    homeResetEnabled = value;
    if (!value) homeResetConfirmation.cancel();
    notifyListeners();
    await _clientPrefs.saveHomeReset(value);
  }

  // ---- pairing by link ----

  /// Pairing by link: off until the person turns it on (see util/pairing_link.dart). [pairingOffer] waits for the answer.
  bool pairingEnabled = false;
  PairingOffer? pairingOffer;

  /// The address the last accepted pairing gave, for the sign-in screen to show; [pairedStamp] changes with every one.
  String? pairedHost;
  int? pairedPort;
  int pairedStamp = 0;

  Future<void> setPairingEnabled(bool value) async {
    pairingEnabled = value;
    if (!value) pairingOffer = null;
    notifyListeners();
    await _clientPrefs.savePairing(value);
  }

  /// A text that may be a pairing link (typed or pasted). False when it is not a pairing link at all. While pairing is off
  /// nothing is read: the person is told. A valid offer is only SHOWN ([pairingOffer]); nothing is kept before [confirmPairing].
  Future<bool> receivePairing(String? text) async {
    if (!PairingLink.looksLikePairing(text)) return false;
    if (!pairingEnabled) {
      lastError = const HydraError(HydraErrorKind.pairingOff);
      notifyListeners();
      return true;
    }
    final result = PairingLink.parse(text);
    if (result.isOk) {
      pairingOffer = result.offer;
    } else {
      lastError = HydraError(HydraErrorKind.pairingProblem, {'problem': result.problem!.name});
    }
    notifyListeners();
    return true;
  }

  /// The text the person typed or pasted: false (and a phrase on screen) when it is not a pairing link at all.
  Future<bool> readPastedPairing(String text) async {
    final taken = await receivePairing(text);
    if (!taken) {
      lastError = HydraError(HydraErrorKind.pairingProblem, {'problem': PairingProblem.notAPairingLink.name});
      notifyListeners();
    }
    return taken;
  }

  /// The person accepted the offer on screen: the address is handed to the sign-in screen and the link always carries the
  /// fingerprint of the certificate, so the connection is set to require TLS and that certificate is pinned (replacing the
  /// one kept before).
  Future<void> confirmPairing() async {
    final offer = pairingOffer;
    if (offer == null) return;
    pairingOffer = null;
    await setTlsSettings(tlsSettings.copyWith(allowPlainHttp: false, allowPlainRemote: false, pinnedFingerprint: offer.fingerprint));
    pairedHost = offer.host;
    pairedPort = offer.port;
    pairedStamp++;
    notifyListeners();
  }

  void dismissPairing() {
    if (pairingOffer == null) return;
    pairingOffer = null;
    notifyListeners();
  }

  /// What stops HOME/RESET of [robotId] right now, from this app's view; [HomeResetBlock.none] when it may go on.
  HomeResetBlock homeResetBlock([dynamic robotId, DateTime? now]) {
    final id = robotId ?? selectedRobotId;
    final robot = id == null ? null : state.robotById(id);
    return homeResetBlockOf(HomeResetSituation(
      switchedOn: homeResetEnabled,
      connected: apiClient != null,
      robotOnline: robot?.online == true,
      robotEnabled: robot?.isEnabled ?? true,
      robotPlaying: robot?.isPlaying == true,
      jogInFlight: id != null && (_jogsInFlight[id] ?? 0) > 0,
      stopInProgress: stopAllInFlight || stopAllUnconfirmed,
      needsArming: id != null && jogNeedsArming(id, now),
      role: jwtRole(apiClient?.authToken),
      hasPose: robot?.raw['pos'] is Map,
      serverSupports: homeResetServerSupports,
    ));
  }

  /// Sends the reset (the selected robot to its zero position) once the confirmation in steps is complete. The screen
  /// calls it only after the last step; the checks run again here, so a robot that started moving between the steps
  /// is not reset. A refusal shows its own phrase and nothing goes out.
  void homeReset() {
    if (listenOnly) return;
    final id = selectedRobotId;
    if (id == null) return;
    final block = homeResetBlock(id);
    if (block != HomeResetBlock.none) {
      lastError = HydraError(HydraErrorKind.homeResetBlocked, {'block': block.name});
      notifyListeners();
      return;
    }
    // The pose is shown at zero at once; the server's answer (or a failure, which restores it) settles it.
    _sendAtomicCommand(RobotCommandContract.reset, params: {'target': 'robot'}, localMutate: (r) {
      for (final axis in const ['x', 'y', 'z', 'a', 'b', 'c']) {
        r.setPosAxis(axis, 0.0);
      }
    });
  }

  /// Sets the jog step of the robot on the server, so every client that shows it uses the same one (the `jogStep`
  /// command). Debounced like the speed: a dropdown can be flicked through.
  void setJogStep(double step) {
    if (!step.isFinite || step <= 0 || step > RobotCommandContract.jogStepMax) return;
    _sendAtomicCommand(
      RobotCommandContract.jogStep,
      params: {'value': step},
      debounce: const Duration(milliseconds: 300),
      localMutate: (r) => r.raw['jogStep'] = step,
    );
  }

  /// A robot is playing a trajectory, or a global STOP is being sent or has not been confirmed. The panel does not
  /// dim or show the screen saver meanwhile (util/idle_policy.dart).
  bool get panelBusy {
    if (stopAllInFlight || stopAllUnconfirmed) return true;
    for (final robot in robots) {
      if (robot.isPlaying && !robot.isPaused) return true;
    }
    return false;
  }

  /// Sets the PIN of the operator (the caller checked it with pinProblemOf) and tells the screens.
  Future<void> setOperatorPin(String value) async {
    await pin.set(value);
    notifyListeners();
  }

  /// Removes the PIN: the idle lock then does nothing.
  Future<void> clearOperatorPin() async {
    await pin.clear();
    notifyListeners();
  }

  /// Runs [call] with the session's token, renewing the session once if it expired (for the System tab).
  Future<T> runAuthed<T>(Future<T> Function(HydraApiClient client) call) => _authed(call);

  /// When on (it is, until the person turns it off), PLAY shows what it is about to start and asks first.
  bool confirmPlay = true;

  /// Chooses whether PLAY asks first, and keeps the choice.
  Future<void> setConfirmPlay(bool value) async {
    confirmPlay = value;
    notifyListeners();
    await _clientPrefs.saveConfirmPlay(value);
  }

  /// Listen-only mode: the panel shows the robots and their data but sends no command. Off by default. STOP (the
  /// global one and the per-robot one) and the safe-mode `disable` keep working, because refusing a stop would
  /// be the unsafe side; every other command is dropped here, whatever screen asked for it.
  bool listenOnly = false;

  /// Switches listen-only mode, and keeps the choice.
  Future<void> setListenOnly(bool value) async {
    listenOnly = value;
    ListenOnlyGate.enabled = value;
    notifyListeners();
    await _clientPrefs.saveListenOnly(value);
  }

  /// Keeps new security settings for the next connections. Returns what is
  /// wrong with them (and keeps nothing) or null when they were saved.
  Future<TlsProblem?> setTlsSettings(TlsSettings value) async {
    final problem = value.validate();
    if (problem != null) return problem;
    final clean = value.normalized();
    tlsSettings = clean;
    TlsSettingsStore.current = clean;
    await _tlsPrefs.save(clean);
    notifyListeners();
    return null;
  }

  /// Chooses which writes are checked, and keeps the choice.
  Future<void> setConditionalMode(ConditionalMode mode) async {
    conditionalMode = mode;
    notifyListeners();
    await _clientPrefs.saveConditionalMode(mode.key);
  }

  /// Runs one write with the revision this app last saw of the robot as If-Match (never for STOP, and only when the
  /// mode and the tracker allow it), keeps the revision of the answer for the next write, and on a 412 keeps the one
  /// the server says the robot is at now. The failure is rethrown for the caller to report.
  Future<Map<String, dynamic>> _withRevision(dynamic robotId, String command, Future<Map<String, dynamic>> Function(String? ifMatch) call) async {
    final ticket = revisions.begin(robotId, command);
    try {
      final answer = await call(ticket.ifMatch);
      revisions.finish(robotId, ticket.seq, revisionOf(answer));
      return answer;
    } catch (e) {
      revisions.finish(robotId, ticket.seq, null);
      if (e is HydraApiException && e.isRevisionMismatch) revisions.learn(robotId, e.revision);
      rethrow;
    }
  }

  /// Posts a command conditionally; a `table` move goes out as the jogs that did the same on a server that has no such command.
  Future<Map<String, dynamic>> _postCommandConditionally(dynamic robotId, String command, Map<String, dynamic> payload) async {
    final params = payload['params'];
    final tableParamsMap = params is Map<String, dynamic> ? params : null;
    if (command == 'table' && !_tableCommandSupported && tableParamsMap != null) {
      return _postTableAsJogs(robotId, tableParamsMap);
    }
    try {
      return await _withRevision(
        robotId,
        command,
        (ifMatch) => _postWithRetry(robotId, payload, urgent: command == 'stop', ifMatch: ifMatch),
      );
    } on HydraApiException catch (e) {
      if (command == 'table' && tableParamsMap != null && isUnknownCommandAnswer(e.statusCode, e.code, e.serverMessage)) {
        _tableCommandSupported = false;
        return _postTableAsJogs(robotId, tableParamsMap);
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _postTableAsJogs(dynamic robotId, Map<String, dynamic> params) async {
    Map<String, dynamic> last = {'success': true};
    for (final jog in tableAsJogs(params)) {
      last = await _postWithRetry(robotId, {'command': 'jog', 'params': jog}, urgent: false);
    }
    return last;
  }

  /// The id of the controller that holds [robotId] in the settings tree, or null.
  String? _controllerIdOf(dynamic robotId) {
    final controllers = state.raw['controllers'];
    if (controllers is! List) return null;
    for (final c in controllers) {
      if (c is! Map) continue;
      final robots = c['robots'];
      if (robots is! List) continue;
      for (final r in robots) {
        if (r is Map && r['id'] == robotId) return c['id'] is String ? c['id'] as String : null;
      }
    }
    return null;
  }

  /// Reads one robot again (GET /api/robot/:id, which also gives the revision to use next) and puts it on screen.
  /// Called after a 412: the robot changed under this app, and what is shown may be behind. Never raises an error.
  Future<void> _refreshRobot(dynamic robotId) async {
    if (apiClient == null) return;
    try {
      final read = await _authed((c) => c.getRobot(robotId));
      if (read == null) return;
      revisions.learn(robotId, read.revision);
      final controllerId = _controllerIdOf(robotId);
      if (controllerId == null) return;
      _applyRobotDelta({'controllerId': controllerId, 'robotId': robotId, 'patch': read.robot});
    } catch (e) {
      if (e is HydraApiException && e.isSessionProblem) _forceLogout();
    }
  }

  /// The reservations the server pushed (WebSocket message `claims`): replaces the list and the arming of this app's own reservations.
  void _applyClaimsPush(Map<String, dynamic> msg) {
    final list = ClaimInfo.listFromJson(msg);
    claims = list;
    final now = DateTime.now();
    claimsPushedAt = now;
    for (final claim in list) {
      if (claim.controllerId != controllerId) continue;
      final until = claim.jogArmedUntil;
      final ttl = safetyByRobot[claim.robotId]?.armTtlMs ?? 60000;
      // The server clock and this device clock may differ: the arming is shown as ending no later than its length allows.
      if (until != null && until > now.millisecondsSinceEpoch) {
        final byServer = DateTime.fromMillisecondsSinceEpoch(until);
        final byLength = now.add(Duration(milliseconds: ttl));
        jogArmedUntil[claim.robotId] = byServer.isBefore(byLength) ? byServer : byLength;
      } else {
        jogArmedUntil.remove(claim.robotId);
      }
    }
    notifyListeners();
  }

  /// Whether the server pushed the reservations recently, so the poll of GET /api/claims can rest.
  bool claimsArePushed([DateTime? now, Duration within = const Duration(seconds: 30)]) {
    final at = claimsPushedAt;
    return at != null && (now ?? DateTime.now()).difference(at) < within;
  }

  // The `warnings` of a 200 answer (the server applied nothing), joined; null when there are none.
  String? _commandWarnings(Map<String, dynamic> answer) {
    final warnings = answer['warnings'];
    if (warnings is! List || warnings.isEmpty) return null;
    return warnings.map((w) => w is Map && w['message'] is String ? w['message'] as String : '$w').join('; ');
  }

  // The user-facing error for a command that failed, by what the server said.
  HydraError _commandError(String command, Object e) {
    if (e is HydraApiException) {
      if (command == RobotCommandContract.reset && isUnknownCommandAnswer(e.statusCode, e.code, e.serverMessage)) {
        return HydraError(HydraErrorKind.homeResetBlocked, {'block': HomeResetBlock.notSupported.name});
      }
      if (command == RobotCommandContract.reset && e.isPermissionDenied) {
        return HydraError(HydraErrorKind.homeResetBlocked, {'block': HomeResetBlock.role.name});
      }
      if (e.isRevisionMismatch) return HydraError(HydraErrorKind.revisionChanged, {'command': command});
      if (e.isJogNotArmed) return const HydraError(HydraErrorKind.jogNotArmed);
      final readOnlyKind = HydraErrorKind.values.asNameMap()['serverReadOnly'];
      if (readOnlyKind != null && e.code == 'server-read-only') return HydraError(readOnlyKind, {'command': command});
      if (e.code == 'global-stop-latched') {
        globalStopLatched = true;
        return HydraError(HydraErrorKind.robotDisabled, {'command': command, 'globalStop': 'true'});
      }
      if (e.isRobotDisabled) return HydraError(HydraErrorKind.robotDisabled, {'command': command});
      if (e.isEnableNotAllowed) return const HydraError(HydraErrorKind.enableNotAllowed);
      if (e.isAdminRequired) return const HydraError(HydraErrorKind.adminRequired);
      if (e.isOtherController) return HydraError(HydraErrorKind.claimOtherController, {'detail': e.serverMessage ?? ''});
      if (e.isControllerIdRequired) return HydraError(HydraErrorKind.claimControllerRequired, {'detail': e.serverMessage ?? ''});
      if (e.isReservedByAnother) {
        return HydraError(HydraErrorKind.robotReserved, {'owner': e.serverMessage ?? ''});
      }
      if (e.isPermissionDenied) return const HydraError(HydraErrorKind.permissionDenied);
      if (e.isRejectedCommand) {
        return HydraError(HydraErrorKind.commandRejected, {'command': command, 'reason': e.serverMessage ?? ''});
      }
      if (e.isSessionProblem) return const HydraError(HydraErrorKind.wsAuthRejected);
    } else if (command == 'stop') {
      return const HydraError(HydraErrorKind.stopNotConfirmed);
    }
    return HydraError(HydraErrorKind.txError, {'command': command, 'error': '$e'});
  }

  void sendCommand(String command) {
    if (command == 'stop' || command == 'disable') {
      jogHalts++;
      notifyListeners();
    }
    switch (command) {
      case 'play':
        _sendAtomicCommand(command, propagateToCombined: true, localMutate: (r) => r.setPlaying(true));
      // Pause and continue are two commands with their own buttons, so a second tap on PAUSE never sets the robot
      // moving again. Both go out as the server's `pause` with the state wanted.
      case 'pause':
      case 'resume':
        final paused = command == 'pause';
        _sendAtomicCommand('pause', params: {'paused': paused}, propagateToCombined: true, localMutate: (r) => r.setPaused(paused));
      case 'stop':
        _sendAtomicCommand(command, propagateToCombined: true, localMutate: (r) => r.stop());
      // Safe mode of the selected robot (only this robot, never its combined group). `disable` stops it and the server
      // then refuses everything but STOP; `enable` brings it back, is off by default on the server and only for an
      // administrator, so the server may answer 403.
      case 'disable':
        _sendAtomicCommand(command, localMutate: (r) {
          r.stop();
          r.setEnabled(false);
        });
      case 'enable':
        _sendAtomicCommand(command, localMutate: (r) => r.setEnabled(true));
      default:
        lastError = HydraError(HydraErrorKind.unknownCommand, {'command': command});
        notifyListeners();
    }
  }

  // ---- Global STOP -------------------------------------------------------
  //
  // One tap, no confirmation, every robot: POST /api/stop-all. It does not
  // wait for any roster refresh and a reservation held by another account
  // never blocks it.

  /// The newest answer of the global STOP, shown until the user closes it.
  StopAllResult? stopAllResult;

  /// Counts the stops asked from this panel: a jog button still held down stops repeating when it changes.
  int jogHalts = 0;

  /// True after a STOP that never got an answer (and until a later one does):
  /// the robots may still be moving, so the app keeps saying so.
  bool stopAllUnconfirmed = false;

  /// Global STOPs on the wire right now.
  int _stopAllInFlight = 0;
  bool get stopAllInFlight => _stopAllInFlight > 0;

  void dismissStopAllResult() {
    if (stopAllResult == null) return;
    stopAllResult = null;
    notifyListeners();
  }

  /// The global stop of the server is in force: it said so (`stop-state`) or it refused a command because of it.
  bool globalStopLatched = false;

  /// The `stop-state` message of the server; anything incomplete leaves what is shown as it was.
  @visibleForTesting
  void applyStopState(Map<String, dynamic> message) {
    final state = message['state'];
    if (message['type'] != 'stop-state' || state is! Map) return;
    final software = state['software'];
    if (software != 'stopped' && software != 'ready') return;
    globalStopLatched = software == 'stopped';
    notifyListeners();
  }

  /// Ends the global stop (administrators only). It moves nothing: each robot is brought back by its own commands.
  Future<void> releaseGlobalStop() async {
    if (listenOnly) return;
    try {
      await _authed((c) => c.postJson('/api/stop-all/release', const Duration(seconds: 5)));
      globalStopLatched = false;
    } catch (e) {
      lastError = _commandError('release', e);
    }
    notifyListeners();
  }

  /// Stops every robot at once. Never throws.
  Future<void> stopAll() async {
    jogHalts++;
    _stopAllInFlight++;
    notifyListeners();
    try {
      StopAllResult? result;
      Object? failure;
      try {
        result = StopAllResult.fromJson(await _postStopAllWithRetry());
      } on HydraApiException catch (e) {
        if (e.isRateLimited || e.isNotFound) {
          // Over the global route's rate limit, or an older server without
          // it: stop the robots one by one instead.
          result = await _stopEachRobot();
        } else {
          failure = e;
        }
      } catch (e) {
        failure = e;
      }

      if (result == null) {
        stopAllUnconfirmed = true;
        lastError = const HydraError(HydraErrorKind.stopNotConfirmed);
        if (failure is HydraApiException && failure.isSessionProblem) {
          // The renewal inside _authed() already failed: the session is over.
          _forceLogout();
        }
        notifyListeners();
        return;
      }

      stopAllUnconfirmed = false;
      jogArmedUntil.clear(); // the server disarms every jog on a global stop
      stopAllResult = result;
      for (final entry in result.robots) {
        if (!entry.stopped) continue;
        for (final c in state.controllers) {
          if (entry.controllerId != null && c.id != entry.controllerId) continue;
          c.robotById(entry.robotId)?.stop();
        }
      }
      notifyListeners();
      _refreshAfterStopAll();
    } finally {
      _stopAllInFlight--;
      notifyListeners();
    }
  }

  // A network failure (not an answer of the server) is tried once more after a
  // short pause; an answer of any kind is final.
  Future<Map<String, dynamic>> _postStopAllWithRetry() async {
    try {
      return await _authed((c) => c.postStopAll());
    } on HydraApiException {
      rethrow;
    } catch (_) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      return await _authed((c) => c.postStopAll());
    }
  }

  // The per-robot "stop" for every robot of every controller, all at once.
  Future<StopAllResult> _stopEachRobot() async {
    final targets = <(String, RobotView)>[
      for (final c in state.controllers)
        for (final r in c.robots) (c.id, r),
    ];
    final entries = await Future.wait(targets.map((t) async {
      final (controllerId, robot) = t;
      try {
        await _authed((c) => c.postRobotCommand(robot.id, {'command': 'stop'}, timeout: const Duration(seconds: 2)));
        return StopAllRobot(robotId: robot.id, controllerId: controllerId, name: robot.name, stopped: true);
      } catch (e) {
        return StopAllRobot(robotId: robot.id, controllerId: controllerId, name: robot.name, stopped: false, error: '$e');
      }
    }));
    return StopAllResult.fromRobots(entries, viaFallback: true);
  }

  // Reads the state again after a STOP (the WebSocket deltas usually got there
  // first); a failure is ignored, the socket keeps the picture up to date.
  void _refreshAfterStopAll() {
    if (apiClient == null) return;
    unawaited(
      _authed((c) => c.getSettings())
          .then((settings) {
            state = HydraState(settings);
            _ensureSelectedRobot();
            notifyListeners();
          })
          .catchError((_) {}),
    );
  }

  // ---- Reservations, safety limits and jog arming (contract v2, block 1) ----
  //
  // Reservations are optional: a robot nobody reserved is commanded as before.
  // The controller id (HydraApiClient.controllerId) is sent with every reserve,
  // release, jog-arm and command, so a reservation belongs to the account AND
  // to this installation.

  /// Every active reservation, as of the last refresh (GET /api/claims).
  List<ClaimInfo> claims = const [];

  /// The limits of each robot's model the server told this app about, by robot id.
  final Map<dynamic, RobotSafety> safetyByRobot = {};

  /// Until when (this device's clock) the jog of each robot is armed from this app.
  final Map<dynamic, DateTime> jogArmedUntil = {};

  /// True while a reservation or arming request is on the wire.
  bool accessBusy = false;

  String get controllerId => HydraApiClient.controllerId;

  /// The reservation of [robotId], if any.
  ClaimInfo? claimOf(dynamic robotId) {
    for (final c in claims) {
      if (c.robotId == robotId) return c;
    }
    return null;
  }

  /// Where [robotId] stands for this installation, from the last list of reservations.
  ClaimStanding claimStandingOf(dynamic robotId) =>
      claimStanding(claimOf(robotId), _myUsername ?? activeServer?.username ?? '', controllerId);

  // The account name of this session: a restored session has no password and
  // so no username on the server entry; the saved one is read once.
  String? _myUsername;

  /// True when the server requires the jog of [robotId] to be armed and it is
  /// not (this app's view of it).
  bool jogNeedsArming(dynamic robotId, [DateTime? now]) {
    final safety = safetyByRobot[robotId];
    if (safety == null || !safety.armRequired) return false;
    final until = jogArmedUntil[robotId];
    return until == null || !until.isAfter(now ?? DateTime.now());
  }

  /// Reads the reservations and the limits of the selected robot's model from
  /// the server. Called when the control screen opens, when the robot changes
  /// and now and then while it is open; it never raises an error on the screen
  /// (the server may simply be an older one).
  Future<void> refreshAccess({bool fromPoll = false}) async {
    if (apiClient == null) return;
    final robotId = selectedRobotId;
    if (_myUsername == null) {
      final named = activeServer?.username ?? '';
      _myUsername = named.isNotEmpty ? named : await _authPrefs.loadUsername();
    }
    // The server pushes the reservations when they change: while a push is fresh the poll does not ask for them.
    if (!(fromPoll && claimsArePushed())) {
      try {
        claims = await _authed((c) => c.getClaims());
      } catch (e) {
        if (e is HydraApiException && e.isSessionProblem) _forceLogout();
      }
    }
    if (robotId != null) {
      try {
        final safety = await _authed((c) => c.getRobotSafety(robotId));
        if (safety != null) {
          safetyByRobot[robotId] = safety;
          final until = safety.jogArmedUntil;
          final now = DateTime.now();
          // The server clock and this device clock may differ: the arming is
          // shown as ending no later than its length allows.
          if (until != null && until > now.millisecondsSinceEpoch) {
            final byServer = DateTime.fromMillisecondsSinceEpoch(until);
            final byLength = now.add(Duration(milliseconds: safety.armTtlMs));
            jogArmedUntil[robotId] = byServer.isBefore(byLength) ? byServer : byLength;
          } else {
            jogArmedUntil.remove(robotId);
          }
        }
      } catch (e) {
        if (e is HydraApiException && e.isSessionProblem) _forceLogout();
      }
    }
    notifyListeners();
  }

  /// Reserves the selected robot for this account on this installation.
  Future<void> claimSelectedRobot() =>
      _runAccessRequest('claim', (c, id) => _withRevision(id, 'claim', (ifMatch) => c.postClaim(id, ifMatch: ifMatch)));

  /// Whether this session is an administrator's (the role in its token; the server checks it again).
  bool get isAdmin => jwtRole(apiClient?.authToken) == 'admin';

  /// Whether the take-over button applies to [robotId]: an administrator, and someone else holds it.
  bool canTakeOver(dynamic robotId) => canTakeOverRobot(jwtRole(apiClient?.authToken), claimStandingOf(robotId));

  /// Takes the selected robot over from whoever holds it (`force: true`; the server accepts it from administrators
  /// only). The screen asks the operator to confirm first; nothing is sent when it does not apply.
  Future<void> takeOverSelectedRobot() {
    if (!canTakeOver(selectedRobotId)) return Future.value();
    return _runAccessRequest('claim', (c, id) => c.postClaim(id, force: true));
  }

  /// Releases the selected robot's reservation. Also ends the arming of its jog, as the server does.
  Future<void> releaseSelectedRobot() => _runAccessRequest('release', (c, id) async {
        final answer = await _withRevision(id, 'release', (ifMatch) => c.postRelease(id, ifMatch: ifMatch));
        jogArmedUntil.remove(id);
        return answer;
      });

  /// Arms or disarms the jog of the selected robot (only needed when the server requires it).
  Future<void> setJogArmed(bool armed) => _runAccessRequest('jog-arm', (c, id) async {
        final answer = await c.postJogArm(id, armed);
        if (armed) {
          final ttl = answer['ttlMs'] is num ? (answer['ttlMs'] as num).toInt() : (safetyByRobot[id]?.armTtlMs ?? 60000);
          jogArmedUntil[id] = DateTime.now().add(Duration(milliseconds: ttl));
        } else {
          jogArmedUntil.remove(id);
        }
        return answer;
      });

  Future<void> _runAccessRequest(String what, Future<Map<String, dynamic>> Function(HydraApiClient, dynamic) call) async {
    final robotId = selectedRobotId;
    if (robotId == null) return;
    if (apiClient == null) {
      lastError = const HydraError(HydraErrorKind.notConnected);
      notifyListeners();
      return;
    }
    accessBusy = true;
    notifyListeners();
    try {
      await _authed((c) => call(c, robotId));
      lastError = null;
    } catch (e) {
      lastError = _commandError(what, e);
      if (e is HydraApiException && e.isRevisionMismatch) unawaited(_refreshRobot(robotId));
      if (e is HydraApiException && e.isSessionProblem) _forceLogout();
    } finally {
      accessBusy = false;
    }
    notifyListeners();
    await refreshAccess();
  }

  // The audit record (contract v2, block 4), for administrators.
  AuditRead? auditRead;

  /// The chain check of the lines in [auditRead] (only after the operator asked to verify); null before.
  ChainCheck? auditChain;
  bool auditBusy = false;
  AuditFailure? auditFailure;

  /// Reads the audit record (administrators only): the newest lines for a filter, and with [verify] the server
  /// checks the whole record while this app checks the chain of the lines it was given. Never raises an error on
  /// the screen: the reason is left in [auditFailure].
  Future<void> refreshAudit({bool verify = false, String? type, dynamic robotId, int limit = 100}) async {
    if (apiClient == null) {
      auditFailure = AuditFailure.network;
      notifyListeners();
      return;
    }
    auditBusy = true;
    notifyListeners();
    try {
      final body = await _authed((c) => c.getAuditBody(AuditRecord.query(limit: limit, type: type, robotId: robotId, verify: verify)));
      final read = AuditRecord.parse(body);
      auditRead = read;
      auditChain = verify ? AuditRecord.checkChain(read.lines) : null;
      auditFailure = null;
    } catch (e) {
      auditRead = null;
      auditChain = null;
      if (e is HydraApiException) {
        auditFailure = e.isSessionProblem
            ? AuditFailure.session
            : e.statusCode == 403
                ? AuditFailure.forbidden
                : e.isNotFound
                    ? AuditFailure.unavailable
                    : e.statusCode == null
                        ? AuditFailure.network
                        : AuditFailure.other;
        if (e.isSessionProblem) _forceLogout();
      } else {
        auditFailure = AuditFailure.network;
      }
    } finally {
      auditBusy = false;
    }
    notifyListeners();
  }

  // Who connects to the server (the list of clients and the latest sign-ins), for every signed-in account.
  List<ConnectionClient>? connectionClients;
  List<ConnectionEvent>? connectionEvents;
  bool connectionsBusy = false;
  ConnectionsFailure? connectionsFailure;

  /// How many of the latest sign-ins the dialog asks for.
  static const int connectionEventsShown = 30;

  /// Reads the list of clients and the latest sign-ins; never raises an error on the screen: the reason is left in [connectionsFailure].
  Future<void> refreshConnections() async {
    if (apiClient == null) {
      connectionsFailure = ConnectionsFailure.network;
      notifyListeners();
      return;
    }
    connectionsBusy = true;
    notifyListeners();
    try {
      final clients = ConnectionHistory.parseClients(await _authed((c) => c.getConnectionClientsBody()));
      final events = ConnectionHistory.parseEvents(await _authed((c) => c.getConnectionEventsBody(connectionEventsShown)));
      connectionClients = clients;
      connectionEvents = events;
      connectionsFailure = null;
    } catch (e) {
      connectionClients = null;
      connectionEvents = null;
      if (e is HydraApiException) {
        connectionsFailure = e.isSessionProblem
            ? ConnectionsFailure.session
            : e.isNotFound
                ? ConnectionsFailure.unavailable
                : e.statusCode == null
                    ? ConnectionsFailure.network
                    : ConnectionsFailure.other;
        if (e.isSessionProblem) _forceLogout();
      } else {
        connectionsFailure = ConnectionsFailure.network;
      }
    } finally {
      connectionsBusy = false;
    }
    notifyListeners();
  }

  // The access options of the server (administrators only).
  ServerSecurityOptions? serverOptions;
  bool serverOptionsBusy = false;
  ServerOptionsFailure? serverOptionsFailure;
  bool serverOptionsSaved = false;

  ServerOptionsFailure _serverOptionsFailureOf(Object e) {
    if (e is! HydraApiException) return ServerOptionsFailure.network;
    if (e.isSessionProblem) return ServerOptionsFailure.session;
    if (e.statusCode == 403) return ServerOptionsFailure.forbidden;
    if (e.isNotFound) return ServerOptionsFailure.unavailable;
    return e.statusCode == null ? ServerOptionsFailure.network : ServerOptionsFailure.other;
  }

  /// Reads the access options of the server; the reason it could not is left in [serverOptionsFailure], never raised on the screen.
  Future<void> refreshServerOptions() async {
    if (apiClient == null) {
      serverOptionsFailure = ServerOptionsFailure.network;
      notifyListeners();
      return;
    }
    serverOptionsBusy = true;
    notifyListeners();
    try {
      final options = ServerSecurityOptions.parse(await _authed((c) => c.getServerConfigBody()));
      serverOptions = options;
      serverOptionsFailure = options == null ? ServerOptionsFailure.other : null;
    } catch (e) {
      serverOptions = null;
      serverOptionsFailure = _serverOptionsFailureOf(e);
      if (e is HydraApiException && e.isSessionProblem) _forceLogout();
    } finally {
      serverOptionsBusy = false;
    }
    notifyListeners();
  }

  /// Saves what changed in [values] (the dialog has already asked about every change that lowers the protection) and keeps the
  /// options as the server now holds them.
  Future<void> saveServerOptions(ServerSecurityValues values) async {
    final current = serverOptions;
    final body = current?.patch(values);
    if (apiClient == null || current == null || body == null) return;
    serverOptionsBusy = true;
    serverOptionsSaved = false;
    notifyListeners();
    try {
      final answer = await _authed((c) => c.putServerConfigBody(body));
      serverOptions = ServerSecurityOptions.parse(answer) ?? current;
      serverOptionsFailure = null;
      serverOptionsSaved = true;
    } catch (e) {
      serverOptionsFailure = _serverOptionsFailureOf(e);
      if (e is HydraApiException && e.isSessionProblem) _forceLogout();
    } finally {
      serverOptionsBusy = false;
    }
    notifyListeners();
  }

  /// The lines of the audit record as the server stores them (`.jsonl`), for sharing; null when they could not be read.
  Future<String?> exportAudit({String? type, dynamic robotId, int limit = 100}) async {
    if (apiClient == null) return null;
    try {
      return await _authed((c) => c.getAuditBody(AuditRecord.query(limit: limit, type: type, robotId: robotId, format: 'jsonl')));
    } catch (_) {
      return null;
    }
  }

  /// True while a jog should not be sent: the previous tick is still on the
  /// wire, or the robot is running a trajectory (the server's playback and a
  /// jog would both write the same setpoint).
  bool jogBlocked([dynamic robotId]) {
    final id = robotId ?? selectedRobotId;
    if (id == null) return true;
    if ((_jogsInFlight[id] ?? 0) > 0) return true;
    final robot = state.robotById(id);
    if (robot == null) return true;
    return robot.isPlaying && !robot.isPaused;
  }

  /// One tick of a held jog button: up to three axes in one go, dropped as a
  /// whole while the previous tick is still on the wire.
  void jogXYZ(String target, int dx, int dy, int dz, double step) {
    if (jogBlocked()) return;
    if (dx != 0) jog(target, 'x', dx * step);
    if (dy != 0) jog(target, 'y', dy * step);
    if (dz != 0) jog('robot', 'z', dz * step);
  }

  void jog(String target, String axis, double amount) {
    if (target == 'xytable' && (axis == 'x' || axis == 'y')) {
      // One atomic "table" move relative to where the table is now: the server checks the whole move against the
      // limits of the model and applies all of it or none of it.
      final move = tableParams(axis == 'x' ? amount : 0.0, axis == 'y' ? amount : 0.0, 'relative');
      if (move == null) return;
      _sendAtomicCommand(
        'table',
        params: move,
        localMutate: (r) => r.setXyTableAxis(axis, (r.xyTablePos[axis] ?? 0.0) + amount),
      );
      return;
    }
    final params = {'axis': axis, 'amount': amount, 'target': target};
    _sendAtomicCommand(
      'jog',
      params: params,
      localMutate: (r) {
        if (target == 'robot') {
          r.setPosAxis(axis, r.posAxis(axis) + amount);
        } else if (target == 'xytable') {
          r.setXyTableAxis(axis, (r.xyTablePos[axis] ?? 0.0) + amount);
        }
      },
    );
  }

  void toggleValve(int index) {
    final r = selectedRobot;
    if (r == null) return;
    final newState = !((r.valves[index] ?? false) as bool);
    _sendAtomicCommand('valve', params: {'index': index, 'state': newState}, localMutate: (r) => r.setValve(index, newState));
  }

  void togglePump(int index) {
    final r = selectedRobot;
    if (r == null) return;
    final newState = !((r.pumps[index] ?? false) as bool);
    _sendAtomicCommand('pump', params: {'index': index, 'state': newState}, localMutate: (r) => r.setPump(index, newState));
  }

  /// Debounced (300ms, matching HYDRA-UMC-ANDROID-CONTROL's own setSpeed) -
  /// a dragged Slider's onChanged (ui/control_screen.dart) fires this many
  /// times a second.
  void setSpeed(double speed, double acceleration) {
    _sendAtomicCommand(
      'speed',
      params: {'speed': speed, 'acceleration': acceleration},
      debounce: const Duration(milliseconds: 300),
      localMutate: (r) {
        r.setSpeed(speed);
        r.setAcceleration(acceleration);
      },
    );
  }

  /// Toggles a robot's vision system on/off from the Camera screen. Takes
  /// an explicit robotId since the camera being browsed isn't necessarily
  /// the globally selected control robot.
  void setVisionEnabled(dynamic robotId, bool enabled) {
    _sendAtomicCommand(
      'vision',
      params: {'enabled': enabled},
      robotIdOverride: robotId,
      localMutate: (r) => r.raw['visionEnabled'] = enabled,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    canOtaProgressListenable.dispose();
    _ws?.disconnect();
    _metricsTimer?.cancel();
    _hydraInfoTimer?.cancel();
    for (final timer in _debounceTimers.values) {
      timer.cancel();
    }
    apiClient?.close();
    super.dispose();
  }
}
