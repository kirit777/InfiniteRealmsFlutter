import 'package:flutter/material.dart';

enum BiomeType {
  deepWater,
  shallowWater,
  beach,
  grassland,
  forest,
  desert,
  swamp,
  snowyMountains,
}

extension BiomeTypeExtension on BiomeType {
  String get displayName {
    switch (this) {
      case BiomeType.deepWater:
        return 'Deep Waters';
      case BiomeType.shallowWater:
        return 'River Shallows';
      case BiomeType.beach:
        return 'Sandy Shore';
      case BiomeType.grassland:
        return 'Emerald Plains';
      case BiomeType.forest:
        return 'Whispering Woods';
      case BiomeType.desert:
        return 'Sunscorched Dunes';
      case BiomeType.swamp:
        return 'Murky Mire';
      case BiomeType.snowyMountains:
        return 'Frostpeak Highlands';
    }
  }

  bool get isWalkable {
    return this != BiomeType.deepWater;
  }

  double get movementMultiplier {
    switch (this) {
      case BiomeType.deepWater:
        return 0.0;
      case BiomeType.shallowWater:
        return 0.55;
      case BiomeType.swamp:
        return 0.72;
      case BiomeType.snowyMountains:
        return 0.82;
      case BiomeType.desert:
        return 0.90;
      case BiomeType.beach:
        return 0.95;
      case BiomeType.grassland:
        return 1.0;
      case BiomeType.forest:
        return 0.96;
    }
  }

  Color get baseColor {
    switch (this) {
      case BiomeType.deepWater:
        return const Color(0xFF143D66);
      case BiomeType.shallowWater:
        return const Color(0xFF256D9B);
      case BiomeType.beach:
        return const Color(0xFFDCC48E);
      case BiomeType.grassland:
        return const Color(0xFF4A8B4C);
      case BiomeType.forest:
        return const Color(0xFF2F6938);
      case BiomeType.desert:
        return const Color(0xFFE0B463);
      case BiomeType.swamp:
        return const Color(0xFF3A523B);
      case BiomeType.snowyMountains:
        return const Color(0xFFDCE6EE);
    }
  }

  Color get accentColor {
    switch (this) {
      case BiomeType.deepWater:
        return const Color(0xFF1B4F82);
      case BiomeType.shallowWater:
        return const Color(0xFF398AB9);
      case BiomeType.beach:
        return const Color(0xFFCBB178);
      case BiomeType.grassland:
        return const Color(0xFF599B58);
      case BiomeType.forest:
        return const Color(0xFF25572D);
      case BiomeType.desert:
        return const Color(0xFFD1A14E);
      case BiomeType.swamp:
        return const Color(0xFF2B3F2E);
      case BiomeType.snowyMountains:
        return const Color(0xFFBFCFD9);
    }
  }
}