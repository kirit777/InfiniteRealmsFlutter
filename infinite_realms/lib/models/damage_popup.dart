import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class DamagePopup {
  final String text;
  final Vector2 position;
  final Color color;
  final bool isCritical;
  double age;
  final double lifespan;

  DamagePopup({
    required this.text,
    required Vector2 origin,
    required this.color,
    this.isCritical = false,
    this.lifespan = 0.85,
  })  : position = origin.clone(),
        age = 0.0;

  bool get isExpired => age >= lifespan;

  void update(double dt) {
    age += dt;
    position.y -= (isCritical ? 46.0 : 34.0) * dt;
  }
}