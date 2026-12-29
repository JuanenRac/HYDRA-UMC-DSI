// =============================================================================
// HYDRA-UMC DSI (Flutter) - test/screenshots_test.dart
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
//
// Pictures of the screens with invented data, into build/screenshots. Only the
// screenshots workflow asks for them (HYDRA_UMC_SCREENSHOTS); in every other
// run this test is skipped. No server, robot or panel is used.
// =============================================================================

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hydra_umc_dsi/l10n/app_localizations.dart';
import 'package:hydra_umc_dsi/models/hydra_state.dart';
import 'package:hydra_umc_dsi/models/server_info.dart';
import 'package:hydra_umc_dsi/network/auth_prefs.dart';
import 'package:hydra_umc_dsi/network/hydra_api_client.dart';
import 'package:hydra_umc_dsi/services/operator_pin.dart';
import 'package:hydra_umc_dsi/state/robot_view_model.dart';
import 'package:hydra_umc_dsi/state/system_model.dart';
import 'package:hydra_umc_dsi/ui/main_screen.dart';
import 'package:hydra_umc_dsi/util/panel_config.dart';

class _Backend implements SecureTokenBackend {
  final Map<String, String> store = {};
  @override
  Future<void> write(String key, String value) async => store[key] = value;
  @override
  Future<String?> read(String key) async => store[key];
  @override
  Future<void> delete(String key) async => store.remove(key);
}

Map<String, dynamic> _robot(int id, String name, String role, bool online) => <String, dynamic>{
      'id': id,
      'name': name,
      'model': 'Parol6',
      'manufacturer': 'Example',
      'role': role,
      'online': online,
      'hasCamera': true,
      'hasPnP': true,
      'speed': 100,
      'acceleration': 100,
      'position': <String, dynamic>{'x': 142.0, 'y': 88.0, 'z': 210.0},
      'playbackState': <String, dynamic>{'isPlaying': false, 'isPaused': false, 'activeStep': -1},
      'combinedWith': <dynamic>[],
    };

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final name in files) {
      final file = File('$dir/$name');
      if (file.existsSync()) loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
    await loader.load();
  }

  await load('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
  // The panel asks for the "monospace" family; the Linux runner has it as DejaVu Sans Mono.
  final mono = File('/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf');
  if (mono.existsSync()) {
    final loader = FontLoader('monospace')..addFont(Future.value(ByteData.sublistView(mono.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('pictures of the screens', (tester) async {
    await tester.runAsync(_loadFonts);
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vm = RobotViewModel(authPrefs: AuthPrefs(secureBackend: _Backend()), config: PanelConfig.defaults, operatorPin: OperatorPin(backend: _Backend()));
    vm.apiClient = HydraApiClient('127.0.0.1', 3000, client: MockClient((r) async => http.Response('{}', 404)));
    vm.activeServer = ServerInfo(host: '127.0.0.1', port: 3000);
    vm.isLoggedIn = true;
    vm.connectionStatus = 'connected';
    vm.state = HydraState(<String, dynamic>{
      'activeControllerId': 'c1',
      'controllers': <dynamic>[
        <String, dynamic>{
          'id': 'c1',
          'name': 'Test bench',
          'robots': <dynamic>[_robot(1, 'Robot A1', 'Pick & Place', true), _robot(2, 'Robot A3', 'Inspection', false)],
        },
      ],
    });
    vm.selectedRobotId = 1;
    final system = SystemModel(vm: vm);
    final boundary = GlobalKey();

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: MultiProvider(
          providers: [
            ChangeNotifierProvider<RobotViewModel>.value(value: vm),
            ChangeNotifierProvider<SystemModel>.value(value: system),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(
              brightness: Brightness.dark,
              fontFamily: 'Roboto',
              scaffoldBackgroundColor: const Color(0xFF07090C),
              colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00E5FF), brightness: Brightness.dark, surface: const Color(0xFF12161C)),
              useMaterial3: true,
            ),
            home: const MainScreen(),
          ),
        ),
      ),
    );

    Future<void> shoot(String name) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.runAsync(() async {
        final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await render.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('build/screenshots/$name.png')..createSync(recursive: true);
        file.writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    await shoot('01_dashboard');
    var index = 2;
    for (final label in ['Control', '3D View', 'Settings']) {
      await tester.tap(find.text(label).first);
      await shoot('0${index++}_${label.toLowerCase().replaceAll(' ', '_')}');
    }

    await tester.pumpWidget(const SizedBox());
    system.dispose();
    vm.dispose();
  }, skip: Platform.environment['HYDRA_UMC_SCREENSHOTS'] == null);
}
