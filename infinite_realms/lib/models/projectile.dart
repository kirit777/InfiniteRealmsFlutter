import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class ProjectileEntity {
  final String id;
  final bool fromPlayer;
  final Vector2 position;
  final Vector2 velocity;
  final double damage;
  final double critChance;
  final Color color;
  final double radius;
  final bool isArrow;
  double lifeRemaining;

  ProjectileEntity({
    required this.id,
    required this.fromPlayer,
    required this.position,
    required this.velocity,
    required this.damage,
    this.critChance = 0.15,
    required this.color,
    this.radius = 5.0,
    this.isArrow = true,
    this.lifeRemaining = 1.6,
  });
}