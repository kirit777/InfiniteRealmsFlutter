import 'dart:math';
import 'dart:typed_data';
import 'sound_manager.dart';

/// Generates crisp 16-bit PCM WAV buffers in memory for both SFX and
/// a looping ambient fantasy pad when custom files are not in `assets/audio/`.
class ProceduralSfxBank {
  ProceduralSfxBank._();

  static const int _sampleRate = 22050;

  static Uint8List generate(GameSound sound) {
    switch (sound) {
      case GameSound.swordSwing:
        return _renderWave(
          durationSec: 0.16,
          sampleAt: (t, p) {
            final double env = sin(p * pi) * (1.0 - p * 0.4);
            final double freq = 520.0 - 380.0 * p;
            final double tone = sin(2 * pi * freq * t) * 0.35;
            final double whoosh = _noise(t, 11) * 0.55;
            return (tone + whoosh) * env * 0.72;
          },
        );

      case GameSound.bowShoot:
        return _renderWave(
          durationSec: 0.18,
          sampleAt: (t, p) {
            final double env = exp(-p * 14.0);
            final double freq = 340.0 - 210.0 * p + sin(t * 95.0) * 28.0;
            final double stringTwang =
                (sin(2 * pi * freq * t) + 0.45 * sin(2 * pi * freq * 2.01 * t));
            return stringTwang * env * 0.62;
          },
        );

      case GameSound.arrowHit:
        return _renderWave(
          durationSec: 0.11,
          sampleAt: (t, p) {
            final double env = exp(-p * 24.0);
            final double thud = sin(2 * pi * (185.0 - 90.0 * p) * t) * 0.75;
            final double crack = _noise(t, 23) * exp(-p * 40.0) * 0.45;
            return (thud + crack) * env * 0.75;
          },
        );

      case GameSound.enemyHit:
        return _renderWave(
          durationSec: 0.13,
          sampleAt: (t, p) {
            final double env = exp(-p * 18.0);
            final double punch = sin(2 * pi * (150.0 - 85.0 * p) * t) * 0.8;
            final double grit = _noise(t, 37) * 0.35;
            return (punch + grit) * env * 0.78;
          },
        );

      case GameSound.critHit:
        return _renderWave(
          durationSec: 0.24,
          sampleAt: (t, p) {
            final double env = exp(-p * 10.0);
            final double clang1 = sin(2 * pi * 880.0 * t);
            final double clang2 = sin(2 * pi * 1318.5 * t) * 0.65;
            final double impact = sin(2 * pi * 140.0 * t) * exp(-p * 25.0);
            return (clang1 * 0.5 + clang2 * 0.4 + impact * 0.6) * env * 0.78;
          },
        );

      case GameSound.playerHurt:
        return _renderWave(
          durationSec: 0.22,
          sampleAt: (t, p) {
            final double env = exp(-p * 11.0);
            final double freq = 135.0 - 65.0 * p;
            final double saw = ((t * freq) % 1.0) * 2.0 - 1.0;
            return (saw * 0.55 + _noise(t, 51) * 0.35) * env * 0.72;
          },
        );

      case GameSound.enemyDeath:
        return _renderWave(
          durationSec: 0.28,
          sampleAt: (t, p) {
            final double env = (1.0 - p) * exp(-p * 5.0);
            final double freq = 220.0 * pow(0.32, p);
            return (sin(2 * pi * freq * t) * 0.6 + _noise(t, 67) * 0.4) *
                env *
                0.70;
          },
        );

      case GameSound.bossRoar:
        return _renderWave(
          durationSec: 0.55,
          sampleAt: (t, p) {
            final double env = sin(p * pi);
            final double growl = sin(2 * pi * (68.0 - 22.0 * p) * t) +
                0.5 * sin(2 * pi * 103.0 * t);
            return (growl * 0.55 + _noise(t, 79) * 0.35) * env * 0.78;
          },
        );

      case GameSound.levelUp:
        return _renderWave(
          durationSec: 0.48,
          sampleAt: (t, p) {
            final double freq = p < 0.25
                ? 523.25
                : (p < 0.50 ? 659.25 : (p < 0.75 ? 783.99 : 1046.50));
            final double localP = (p % 0.25) / 0.25;
            final double env = exp(-localP * 4.5) * (1.0 - p * 0.25);
            return (sin(2 * pi * freq * t) +
                    0.35 * sin(2 * pi * freq * 2.0 * t)) *
                env *
                0.62;
          },
        );

      case GameSound.pickup:
        return _renderWave(
          durationSec: 0.12,
          sampleAt: (t, p) {
            final double freq = p < 0.45 ? 740.0 : 1108.73;
            final double env = exp(-p * 14.0);
            return sin(2 * pi * freq * t) * env * 0.58;
          },
        );

      case GameSound.craft:
        return _renderWave(
          durationSec: 0.20,
          sampleAt: (t, p) {
            final double env = exp(-p * 12.0);
            final double anvil = sin(2 * pi * 987.77 * t) * 0.5 +
                sin(2 * pi * 1479.98 * t) * 0.35;
            return anvil * env * 0.68;
          },
        );

      case GameSound.dodge:
        return _renderWave(
          durationSec: 0.14,
          sampleAt: (t, p) {
            final double env = sin(p * pi);
            final double freq = 260.0 + 220.0 * p;
            return (sin(2 * pi * freq * t) * 0.3 + _noise(t, 91) * 0.5) *
                env *
                0.55;
          },
        );

      case GameSound.bgmAdventure:
        // Seamless 8-second gentle ambient harp/pad loop
        return _renderWave(
          durationSec: 8.0,
          sampleAt: (t, p) {
            final double bar = (t % 4.0) / 4.0;
            final double root = t < 4.0 ? 146.83 : 130.81; // D3 -> C3
            final double fifth = root * 1.498;
            final double ninth = root * 2.245;

            final double pad = (sin(2 * pi * root * t) * 0.35 +
                    sin(2 * pi * fifth * t) * 0.25 +
                    sin(2 * pi * ninth * t) * 0.15) *
                (0.7 + 0.3 * sin(2 * pi * 0.25 * t));

            // Gentle plucked chime every 1.0s
            final double beat = t % 1.0;
            const List<double> notes = [
              293.66,
              349.23,
              440.00,
              523.25,
              261.63,
              329.63,
              392.00,
              493.88,
            ];
            final double noteFreq = notes[t.floor() % notes.length];
            final double pluck =
                sin(2 * pi * noteFreq * t) * exp(-beat * 5.2) * 0.24;

            final double fadeEdges = sin(p * pi).clamp(0.0, 1.0);
            return (pad + pluck) * (0.35 + 0.65 * fadeEdges) * (1.0 - bar * 0.05) * 0.42;
          },
        );
    }
  }

  static double _noise(double t, int salt) {
    final int idx = (t * _sampleRate).floor();
    int n = idx * 374761393 + salt * 668265263;
    n = (n ^ (n >> 13)) * 1274126177;
    n = n ^ (n >> 16);
    return ((n & 0x7fffffff) / 0x7fffffff) * 2.0 - 1.0;
  }

  static Uint8List _renderWave({
    required double durationSec,
    required double Function(double t, double progress) sampleAt,
  }) {
    final int numSamples = (_sampleRate * durationSec).round();
    final int dataBytes = numSamples * 2;
    final ByteData buffer = ByteData(44 + dataBytes);

    buffer.setUint32(0, 0x52494646, Endian.big); // "RIFF"
    buffer.setUint32(4, 36 + dataBytes, Endian.little);
    buffer.setUint32(8, 0x57415645, Endian.big); // "WAVE"
    buffer.setUint32(12, 0x666d7420, Endian.big); // "fmt "
    buffer.setUint32(16, 16, Endian.little);
    buffer.setUint16(20, 1, Endian.little); // PCM
    buffer.setUint16(22, 1, Endian.little); // Mono
    buffer.setUint32(24, _sampleRate, Endian.little);
    buffer.setUint32(28, _sampleRate * 2, Endian.little);
    buffer.setUint16(32, 2, Endian.little);
    buffer.setUint16(34, 16, Endian.little);
    buffer.setUint32(36, 0x64617461, Endian.big); // "data"
    buffer.setUint32(40, dataBytes, Endian.little);

    for (int i = 0; i < numSamples; i++) {
      final double t = i / _sampleRate;
      final double progress = i / numSamples;
      final double sample = sampleAt(t, progress).clamp(-1.0, 1.0);
      final int pcm16 = (sample * 32767.0).round();
      buffer.setInt16(44 + i * 2, pcm16, Endian.little);
    }

    return buffer.buffer.asUint8List();
  }
}