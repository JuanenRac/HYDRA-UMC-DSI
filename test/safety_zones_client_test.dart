// =============================================================================
// HYDRA-UMC DSI (Flutter) - test/safety_zones_client_test.dart
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
//
// What the panel does with each answer of the safety service: no verdict yet is not confirmed safe, a missing or wrong
// token and any other answer are named, an answer that is not a verdict is never turned into a made-up state, and a
// service that cannot be reached is unreachable.
// =============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:hydra_umc_dsi/models/system_status.dart';
import 'package:hydra_umc_dsi/network/safety_zones_client.dart';

SafetyZonesClient _client(MockClient mock, {String token = ''}) => SafetyZonesClient(
      host: '127.0.0.1',
      port: 8780,
      token: token,
      client: mock,
      clock: () => DateTime.utc(2030, 1, 1, 12),
    );

Future<SafetyFailure> _failureOf(SafetyZonesClient client) async {
  try {
    await client.read();
  } on SafetyZonesException catch (e) {
    return e.failure;
  }
  fail('the read was expected to fail');
}

void main() {
  test('a 404 means the service has reached no verdict yet', () async {
    final client = _client(MockClient((_) async => http.Response('', 404)));
    final status = await client.read();
    expect(status.noVerdictYet, isTrue);
    expect(status.readAt, DateTime.utc(2030, 1, 1, 12));
    client.close();
  });

  test('a 401 is an unauthorized read and any other status is a failure that is named', () async {
    expect(await _failureOf(_client(MockClient((_) async => http.Response('', 401)))), SafetyFailure.unauthorized);
    expect(await _failureOf(_client(MockClient((_) async => http.Response('', 500)))), SafetyFailure.other);
    expect(await _failureOf(_client(MockClient((_) async => http.Response('', 204)))), SafetyFailure.other);
  });

  test('a body that is not a verdict is a failure, never a made-up state', () async {
    expect(await _failureOf(_client(MockClient((_) async => http.Response('not json', 200)))), SafetyFailure.other);
    expect(await _failureOf(_client(MockClient((_) async => http.Response('[1, 2, 3]', 200)))), SafetyFailure.other);
  });

  test('a service that cannot be reached is unreachable', () async {
    final mock = MockClient((_) async => throw http.ClientException('connection refused'));
    expect(await _failureOf(_client(mock)), SafetyFailure.unreachable);
  });

  test('the token goes in the Authorization header only when there is one', () async {
    final seen = <Map<String, String>>[];
    final mock = MockClient((request) async {
      seen.add(request.headers);
      expect(request.url.path, '/state');
      return http.Response('', 404);
    });
    await _client(mock).read();
    await _client(mock, token: 'secret-value').read();
    expect(seen[0].containsKey('Authorization'), isFalse);
    expect(seen[1]['Authorization'], 'Bearer secret-value');
  });

  test('the exception names the failure', () {
    expect(const SafetyZonesException(SafetyFailure.unauthorized).toString(), 'SafetyZonesException(unauthorized)');
  });
}
