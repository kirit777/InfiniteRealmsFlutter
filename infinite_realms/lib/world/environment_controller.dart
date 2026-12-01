import 'dart:math';
import 'package:flutter/material.dart';
import '../core/config/game_config.dart';
import '../models/biome_type.dart';

enum WeatherType {
  clear,
  rain,
  storm,
  fog,
  snow,
}

extension WeatherTypeExtension on WeatherType {
  String get label {
    switch (this) {
      case WeatherType.clear:
        return 'Clear';
      case WeatherType.rain:
        return 'Rain';
      case WeatherType.storm:
        return 'Storm';
      case WeatherType.fog:
        return 'Dense Fog';
      case WeatherType.snow:
        return 'Snowfall';
    }
  }
}

class EnvironmentController {
  double timeOfDayHours = GameConfig.startHour; // 0.0 .. 24.0
  int dayCount = 1;
  WeatherType currentWeather = WeatherType.clear;
  double _weatherTimer = 0.0;
  final Random _rng;

  EnvironmentController(int seed) : _rng = Random(seed ^ 0x5A17);

  void update(double dt, BiomeType currentBiome) {
    // Advance in-game clock
    const double hoursPerSecond = 24.0 / GameConfig.fullDaySeconds;
    timeOfDayHours += dt * hoursPerSecond;
    if (timeOfDayHours >= 24.0) {
      timeOfDayHours -= 24.0;
      dayCount++;
    }

    // Dynamic weather transitions
    _weatherTimer += dt;
    if (_weatherTimer >= GameConfig.weatherChangeInterval) {
      _weatherTimer = 0.0;
      _rollNextWeather(currentBiome);
    }

    // Adapt precipitation naturally if player enters or leaves snowy peaks
    if (currentBiome == BiomeType.snowyMountains &&
        (currentWeather == WeatherType.rain || currentWeather == WeatherType.storm)) {
      currentWeather = WeatherType.snow;
    } else if (currentBiome != BiomeType.snowyMountains &&
        currentWeather == WeatherType.snow) {
      currentWeather = WeatherType.rain;
    }
  }

  void _rollNextWeather(BiomeType biome) {
    final double roll = _rng.nextDouble();
    if (biome == BiomeType.desert) {
      currentWeather = roll < 0.85 ? WeatherType.clear : WeatherType.fog;
      return;
    }
    if (biome == BiomeType.snowyMountains) {
      if (roll < 0.45) {
        currentWeather = WeatherType.clear;
      } else if (roll < 0.85) {
        currentWeather = WeatherType.snow;
      } else {
        currentWeather = WeatherType.fog;
      }
      return;
    }
    if (biome == BiomeType.swamp) {
      if (roll < 0.35) {
        currentWeather = WeatherType.fog;
      } else if (roll < 0.70) {
        currentWeather = WeatherType.rain;
      } else {
        currentWeather = WeatherType.clear;
      }
      return;
    }

    if (roll < 0.55) {
      currentWeather = WeatherType.clear;
    } else if (roll < 0.78) {
      currentWeather = WeatherType.rain;
    } else if (roll < 0.90) {
      currentWeather = WeatherType.fog;
    } else {
      currentWeather = WeatherType.storm;
    }
  }

  bool get isNight => timeOfDayHours < 5.5 || timeOfDayHours >= 20.0;

  String get formattedClock {
    final int hour = timeOfDayHours.floor();
    final int minute = ((timeOfDayHours - hour) * 60).floor();
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  /// Ambient lighting overlay color for smooth dawn, noon, dusk, and midnight.
  Color get ambientOverlayColor {
    if (timeOfDayHours >= 7.0 && timeOfDayHours <= 17.0) {
      if (currentWeather == WeatherType.storm) {
        return const Color(0xFF101926).withValues(alpha: 0.32);
      }
      if (currentWeather == WeatherType.rain) {
        return const Color(0xFF1A2636).withValues(alpha: 0.18);
      }
      return Colors.transparent;
    }

    // Dawn (5.0 -> 7.0)
    if (timeOfDayHours >= 5.0 && timeOfDayHours < 7.0) {
      final double t = (timeOfDayHours - 5.0) / 2.0;
      return Color.lerp(
        const Color(0xFF0A1026).withValues(alpha: 0.62),
        const Color(0xFFFF9E5E).withValues(alpha: 0.10),
        t,
      )!;
    }

    // Dusk (17.0 -> 20.0)
    if (timeOfDayHours > 17.0 && timeOfDayHours <= 20.0) {
      final double t = (timeOfDayHours - 17.0) / 3.0;
      if (t < 0.5) {
        return Color.lerp(
          Colors.transparent,
          const Color(0xFFE86A33).withValues(alpha: 0.22),
          t * 2.0,
        )!;
      } else {
        return Color.lerp(
          const Color(0xFFE86A33).withValues(alpha: 0.22),
          const Color(0xFF0A1026).withValues(alpha: 0.62),
          (t - 0.5) * 2.0,
        )!;
      }
    }

    // Deep Night (20.0 -> 5.0)
    return const Color(0xFF0A1026).withValues(alpha: 0.62);
  }
}