// Makes every sound of the app. Run from the project root:
//   dart run tool/make_sounds.dart
// The files are committed; test/sounds_test.dart checks that they are current.
// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const _rate = 44100;

/// File name to WAV bytes. The same bytes on every run.
Map<String, Uint8List> makeSounds() => {
  'pump.wav': _wav(_pump(), peak: 0.5),
  'pumpEmpty.wav': _wav(_pumpEmpty(), peak: 0.25),
  'score.wav': _wav(_score(), peak: 0.7),
  'done.wav': _wav(_done(), peak: 0.6),
  'locked.wav': _wav(_locked(), peak: 0.6),
  'pieceHit.wav': _wav(_pieceHit(), peak: 0.3),
  'targetHit.wav': _wav(_targetHit(), peak: 0.4),
};

void main() {
  makeSounds().forEach((name, bytes) {
    File('assets/sounds/$name').writeAsBytesSync(bytes);
    print('$name  ${(bytes.length / 1024).round()} KB');
  });
}

/// Bubbles over a soft rush of water. Loops: a bubble that runs past the end
/// goes on at the start, and the rush is made of tones that fit the loop.
Float64List _pump() {
  const seconds = 2.0, bubbles = 90;
  final rnd = _Noise(1);
  final out = _silence(seconds);
  for (var b = 0; b < bubbles; b++) {
    final start = (rnd.unit() * out.length).floor();
    final pitch = 350 + 900 * rnd.unit() * rnd.unit();
    final level = 0.3 + 0.7 * rnd.unit();
    final decay = 0.012 + 0.025 * rnd.unit();
    var phase = 0.0;
    for (var i = 0; i < decay * 8 * _rate; i++) {
      final t = i / _rate;
      // A bubble's pitch rises while it nears the surface.
      phase += 2 * pi * pitch * (1 + 3 * t) / _rate;
      out[(start + i) % out.length] +=
          level * _attack(t, 0.002) * exp(-t / decay) * sin(phase);
    }
  }
  for (var n = 0; n < 60; n++) {
    final cycles = (seconds * (150 + 900 * rnd.unit())).round();
    final phase = 2 * pi * rnd.unit();
    for (var i = 0; i < out.length; i++) {
      out[i] += 0.025 * sin(2 * pi * cycles * i / out.length + phase);
    }
  }
  return out;
}

/// A short hiss of air.
Float64List _pumpEmpty() {
  final rnd = _Noise(2);
  final out = _silence(0.28);
  var last = 0.0;
  for (var i = 0; i < out.length; i++) {
    final t = i / _rate, noise = rnd.unit() * 2 - 1;
    // The difference of neighbouring samples keeps the high, airy part.
    out[i] = (noise - last) * _attack(t, 0.02) * exp(-t / 0.07);
    last = noise;
  }
  return out;
}

/// A plastic "tock": three short tones and a grain of noise.
Float64List _score() {
  final rnd = _Noise(3);
  final out = _silence(0.12);
  _tone(out, 0, 1650, 1, 0.014);
  _tone(out, 0, 2730, 0.6, 0.009);
  _tone(out, 0, 4300, 0.35, 0.005);
  for (var i = 0; i < out.length; i++) {
    final t = i / _rate;
    out[i] += 0.4 * (rnd.unit() * 2 - 1) * _attack(t, 0.0005) * exp(-t / 0.002);
  }
  return out;
}

/// Four rising music-box notes: C6 E6 G6 C7.
Float64List _done() {
  final out = _silence(0.95);
  for (final (n, pitch) in const [1046.5, 1318.5, 1568.0, 2093.0].indexed) {
    final start = n * 0.13, ring = n == 3 ? 0.16 : 0.1;
    _tone(out, start, pitch, 1, ring);
    _tone(out, start, pitch * 2, 0.25, ring / 2);
    _tone(out, start, pitch * 5.4, 0.12, ring / 8);
  }
  return out;
}

/// A dull knock.
Float64List _locked() {
  final out = _silence(0.18);
  _tone(out, 0, 210, 1, 0.03);
  _tone(out, 0, 470, 0.5, 0.015);
  return out;
}

/// Two light pieces of plastic click together.
Float64List _pieceHit() {
  final out = _silence(0.06);
  _tone(out, 0, 3100, 1, 0.006);
  _tone(out, 0, 5200, 0.4, 0.003);
  return out;
}

/// A piece knocks on a peg or a rim: lower and harder than [_pieceHit].
Float64List _targetHit() {
  final out = _silence(0.09);
  _tone(out, 0, 1150, 1, 0.01);
  _tone(out, 0, 2480, 0.6, 0.007);
  _tone(out, 0, 3900, 0.3, 0.004);
  return out;
}

Float64List _silence(double seconds) => Float64List((seconds * _rate).round());

/// Adds a tone that starts at [start] and dies away.
void _tone(
  Float64List out,
  double start,
  double pitch,
  double level,
  double decay,
) {
  final from = (start * _rate).round();
  for (var i = from; i < out.length; i++) {
    final t = (i - from) / _rate;
    out[i] +=
        level * _attack(t, 0.001) * exp(-t / decay) * sin(2 * pi * pitch * t);
  }
}

double _attack(double t, double seconds) => min(1, t / seconds);

/// Mono, 16 bits, with the loudest sample at [peak].
Uint8List _wav(Float64List samples, {required double peak}) {
  final loudest = samples.fold(0.0, (m, s) => max(m, s.abs()));
  final size = samples.length * 2;
  final data = ByteData(44 + size);
  void text(int at, String s) {
    for (final (i, c) in s.codeUnits.indexed) {
      data.setUint8(at + i, c);
    }
  }

  text(0, 'RIFF');
  data.setUint32(4, 36 + size, Endian.little);
  text(8, 'WAVEfmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little); // PCM
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, _rate, Endian.little);
  data.setUint32(28, _rate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  text(36, 'data');
  data.setUint32(40, size, Endian.little);
  for (final (i, s) in samples.indexed) {
    data.setInt16(
      44 + i * 2,
      (s / loudest * peak * 32767).round(),
      Endian.little,
    );
  }
  return data.buffer.asUint8List();
}

/// xorshift32. `Random` may give another sequence in another Dart version.
class _Noise {
  _Noise(this._x);
  int _x;

  /// From 0 up to, but not including, 1.
  double unit() {
    _x ^= (_x << 13) & 0xffffffff;
    _x ^= _x >> 17;
    _x ^= (_x << 5) & 0xffffffff;
    return _x / 0x100000000;
  }
}
