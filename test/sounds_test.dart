import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../tool/make_sounds.dart';

/// Reads a WAV file back: its samples from -1 to 1, and its length in seconds.
({List<double> samples, double seconds}) read(String name) {
  final bytes = File('assets/sounds/$name.wav').readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  expect(String.fromCharCodes(bytes, 0, 4), 'RIFF');
  expect(data.getUint16(22, Endian.little), 1, reason: 'one channel');
  expect(data.getUint16(34, Endian.little), 16, reason: 'bits per sample');
  final samples = [
    for (var i = 44; i < bytes.length; i += 2)
      data.getInt16(i, Endian.little) / 32768,
  ];
  return (
    samples: samples,
    seconds: samples.length / data.getUint32(24, Endian.little),
  );
}

double loudest(List<double> samples) =>
    samples.fold(0.0, (m, s) => s.abs() > m ? s.abs() : m);

void main() {
  test('the script makes every sound file again, byte for byte', () {
    final made = makeSounds();
    final onDisk = {
      for (final f in Directory('assets/sounds').listSync().whereType<File>())
        f.uri.pathSegments.last: f.readAsBytesSync(),
    };
    expect(onDisk.keys.toSet(), {
      'pump.wav',
      'pumpEmpty.wav',
      'score.wav',
      'done.wav',
      'locked.wav',
      'pieceHit.wav',
      'targetHit.wav',
      'nearMiss.wav',
    });
    expect(made.keys.toSet(), onDisk.keys.toSet());
    for (final name in made.keys) {
      // Not `expect(a, b)`: a mismatch would print the whole file.
      expect(
        made[name]!.length == onDisk[name]!.length &&
            made[name]!.indexed.every((e) => onDisk[name]![e.$1] == e.$2),
        isTrue,
        reason: '$name: run `dart run tool/make_sounds.dart`',
      );
    }
  });

  test('the melody of a finished round is shorter than one second', () {
    expect(read('done').seconds, lessThan(1));
  });

  test('sounds are audible, never clip, and start and end without a click', () {
    const names = [
      'pumpEmpty',
      'score',
      'done',
      'locked',
      'pieceHit',
      'targetHit',
      'nearMiss',
    ];
    for (final name in names) {
      final samples = read(name).samples;
      final peak = loudest(samples);
      expect(peak, inExclusiveRange(0.1, 0.95), reason: name);
      expect(samples.first.abs(), lessThan(0.02), reason: name);
      expect(samples.last.abs(), lessThan(0.02), reason: name);
    }
  });

  test('even the hardest hit, and a near miss, are quieter than a score', () {
    final score = loudest(read('score').samples);
    for (final name in ['pieceHit', 'targetHit', 'nearMiss']) {
      expect(loudest(read(name).samples), lessThan(score / 1.5), reason: name);
    }
  });

  test('a near miss sinks, while a finished round rises', () {
    /// How often the sound swings in the part from [from] to [to], both shares
    /// of its length.
    int swings(List<double> samples, double from, double to) {
      var count = 0;
      for (
        var i = (samples.length * from).round() + 1;
        i < samples.length * to;
        i++
      ) {
        if (samples[i - 1] < 0 && samples[i] >= 0) count++;
      }
      return count;
    }

    final nearMiss = read('nearMiss');
    expect(nearMiss.seconds, lessThan(0.3));
    expect(
      swings(nearMiss.samples, 0, 0.3),
      greaterThan(1.5 * swings(nearMiss.samples, 0.5, 0.8)),
    );
    final done = read('done').samples;
    expect(swings(done, 0, 0.1), lessThan(swings(done, 0.45, 0.55)));
  });

  test('the pump sound loops without a jump', () {
    final samples = read('pump').samples;
    var step = 0.0;
    for (var i = 1; i < samples.length; i++) {
      final d = (samples[i] - samples[i - 1]).abs();
      if (d > step) step = d;
    }
    expect((samples.first - samples.last).abs(), lessThanOrEqualTo(step));
  });
}
