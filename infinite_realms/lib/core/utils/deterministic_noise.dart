import 'dart:math';

class DeterministicNoise {
  final int seed;

  const DeterministicNoise(this.seed);

  /// Fast, deterministic 2D integer hash in [0.0, 1.0].
  double hash2D(int x, int y, [int salt = 0]) {
    int n = x * 374761393 + y * 668265263 + seed * 1442695041 + salt * 2654435761;
    n = (n ^ (n >> 13)) * 1274126177;
    n = n ^ (n >> 16);
    return (n & 0x7fffffff) / 0x7fffffff;
  }

  /// Deterministic Random generator seeded for a specific world coordinate.
  Random randomAt(int x, int y, [int salt = 0]) {
    int h = x * 374761393 ^ y * 668265263 ^ seed * 1442695041 ^ salt * 918273;
    return Random(h & 0x7fffffff);
  }

  double _smoothstep(double t) => t * t * (3.0 - 2.0 * t);

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  /// Smooth 2D value noise in [0.0, 1.0].
  double valueNoise(double x, double y, [int salt = 0]) {
    final int x0 = x.floor();
    final int y0 = y.floor();
    final int x1 = x0 + 1;
    final int y1 = y0 + 1;

    final double sx = _smoothstep(x - x0);
    final double sy = _smoothstep(y - y0);

    final double n00 = hash2D(x0, y0, salt);
    final double n10 = hash2D(x1, y0, salt);
    final double n01 = hash2D(x0, y1, salt);
    final double n11 = hash2D(x1, y1, salt);

    final double ix0 = _lerp(n00, n10, sx);
    final double ix1 = _lerp(n01, n11, sx);
    return _lerp(ix0, ix1, sy);
  }

  /// Multi-octave Fractal Brownian Motion in [0.0, 1.0].
  double fbm(
    double x,
    double y, {
    int octaves = 4,
    double persistence = 0.5,
    double lacunarity = 2.0,
    int salt = 0,
  }) {
    double total = 0.0;
    double frequency = 1.0;
    double amplitude = 1.0;
    double maxValue = 0.0;

    for (int i = 0; i < octaves; i++) {
      total += valueNoise(x * frequency, y * frequency, salt + i * 101) * amplitude;
      maxValue += amplitude;
      amplitude *= persistence;
      frequency *= lacunarity;
    }

    return (total / maxValue).clamp(0.0, 1.0);
  }

  /// Ridged noise useful for continuous winding rivers and mountain ridges.
  double ridged(double x, double y, {int octaves = 3, int salt = 777}) {
    double total = 0.0;
    double frequency = 1.0;
    double amplitude = 1.0;
    double maxValue = 0.0;

    for (int i = 0; i < octaves; i++) {
      final double v = valueNoise(x * frequency, y * frequency, salt + i * 53);
      final double ridge = 1.0 - (v * 2.0 - 1.0).abs();
      total += ridge * ridge * amplitude;
      maxValue += amplitude;
      amplitude *= 0.5;
      frequency *= 2.05;
    }

    return (total / maxValue).clamp(0.0, 1.0);
  }
}