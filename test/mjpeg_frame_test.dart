// =============================================================================
// HYDRA-UMC DSI (Flutter) - test/mjpeg_frame_test.dart
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
//
// Finding the last whole JPEG frame in the bytes read from a camera stream: nothing without both markers, the newest
// frame when several arrived at once, and a start marker that comes after the end marker is not a frame.
// =============================================================================

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:hydra_umc_dsi/ui/widgets/mjpeg_view.dart';

Uint8List _bytes(List<int> values) => Uint8List.fromList(values);

void main() {
  test('bytes without any marker hold no frame', () {
    expect(findLastJpegFrame(_bytes([])), isNull);
    expect(findLastJpegFrame(_bytes([1, 2, 3, 4])), isNull);
  });

  test('a start marker without an end marker is a frame that is not finished', () {
    expect(findLastJpegFrame(_bytes([0xFF, 0xD8, 1, 2, 3])), isNull);
  });

  test('an end marker without a start marker is not a frame', () {
    expect(findLastJpegFrame(_bytes([1, 2, 0xFF, 0xD9])), isNull);
  });

  test('one whole frame is found with its markers, and what follows it is left out', () {
    final data = _bytes([9, 9, 0xFF, 0xD8, 5, 6, 0xFF, 0xD9, 7, 7]);
    final found = findLastJpegFrame(data);
    expect(found, isNotNull);
    expect(found!.start, 2);
    expect(found.end, 8);
    expect(data.sublist(found.start, found.end), [0xFF, 0xD8, 5, 6, 0xFF, 0xD9]);
  });

  test('when several frames arrived together the newest one is taken', () {
    final data = _bytes([0xFF, 0xD8, 1, 0xFF, 0xD9, 0xFF, 0xD8, 2, 0xFF, 0xD9]);
    final found = findLastJpegFrame(data)!;
    expect(found.start, 5);
    expect(found.end, 10);
  });

  test('the buffer limit is a few megabytes', () {
    expect(mjpegMaxBufferBytes, 4 * 1024 * 1024);
  });
}
