import 'package:flame/components.dart';

class AetherRift {
  final String id;
  final String name;
  final Vector2 position;
  final double radius;
  int currentWave;
  final int maxWaves;
  bool isActivated;
  bool isCleared;
  double waveCooldown;
  double animPhase;

  AetherRift({
    required this.id,
    required this.name,
    required this.position,
    this.radius = 44.0,
    this.currentWave = 0,
    this.maxWaves = 2,
    this.isActivated = false,
    this.isCleared = false,
    this.waveCooldown = 0.0,
    this.animPhase = 0.0,
  });
}