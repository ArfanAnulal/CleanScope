// lib/models/reward_model.dart
import 'package:flutter/material.dart';

class Reward {
  final String title;
  final String description;
  final int pointsCost;
  final IconData icon;

  Reward({
    required this.title,
    required this.description,
    required this.pointsCost,
    required this.icon,
  });
}