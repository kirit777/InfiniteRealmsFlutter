import 'package:flame/components.dart';
import 'package:flutter/material.dart';

enum NpcRole {
  storyElder,
  wanderingMerchant,
  rangerScout,
}

class NpcEntity {
  final String id;
  final String name;
  final String title;
  final NpcRole role;
  final Vector2 position;
  final Color cloakColor;
  final Color accentColor;
  final List<String> dialogueLines;
  final List<String> shopItemIds;
  double animPhase;

  NpcEntity({
    required this.id,
    required this.name,
    required this.title,
    required this.role,
    required this.position,
    required this.cloakColor,
    required this.accentColor,
    required this.dialogueLines,
    this.shopItemIds = const [],
    this.animPhase = 0.0,
  });
}