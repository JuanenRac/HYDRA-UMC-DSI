// =============================================================================
// HYDRA-UMC DSI (Flutter) - test/joystick_halt_test.dart
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
//
// A jog button held down stops repeating when it is switched off or a stop is
// asked, without the finger being lifted.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hydra_umc_dsi/ui/widgets/joystick_pad.dart';

void main() {
  Future<void> check(WidgetTester tester, {required bool enabled, required int haltSignal}) async {
    var ticks = 0;
    Widget pad({required bool enabled, required int haltSignal}) => MaterialApp(
          home: Scaffold(body: Center(child: JoystickPad(enabled: enabled, haltSignal: haltSignal, onJog: (_, __, ___) => ticks++))),
        );
    await tester.pumpWidget(pad(enabled: true, haltSignal: 0));
    final finger = await tester.startGesture(tester.getCenter(find.byIcon(Icons.north)));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(ticks, greaterThan(1));

    await tester.pumpWidget(pad(enabled: enabled, haltSignal: haltSignal));
    final before = ticks;
    await tester.pump(const Duration(seconds: 2));
    expect(ticks, before);
    await finger.up();
  }

  testWidgets('switching the pad off ends a held jog', (tester) => check(tester, enabled: false, haltSignal: 0));

  testWidgets('a stop ends a held jog', (tester) => check(tester, enabled: true, haltSignal: 1));
}
