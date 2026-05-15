import 'package:flutter/material.dart';

class GameConstants {
  static const double lane0 = -100.0;
  static const double lane1 = 0.0;
  static const double lane2 = 100.0;
  static const List<double> lanes = [lane0, lane1, lane2];

  static const double gravity = 900.0;
  static const double flapForce = -400.0;
  static const double baseSpeed = 450.0;
  static const double speedIncrement = 3.0;

  static const Color neonCyan = Color(0xff00f5ff);
  static const Color neonMagenta = Color(0xffff00ff);
  static const Color neonPurple = Color(0xff9d00ff);
  static const Color bgDeep = Color(0xff0d0221);

  static const List<Map<String, Color>> themes = [
    {'primary': neonCyan, 'secondary': neonMagenta},
    {'primary': Colors.greenAccent, 'secondary': Colors.blueAccent},
    {'primary': Colors.yellowAccent, 'secondary': Colors.orangeAccent},
    {'primary': Colors.pinkAccent, 'secondary': Colors.deepPurpleAccent},
  ];
}
