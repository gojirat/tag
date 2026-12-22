import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Smooth aim controller supporting drag/pan fallback on devices without
/// hardware gyroscopes and direct offset updates for AR play.
class SensorAim extends ChangeNotifier {
  double _yaw = 0;
  double _pitch = 0;
  double sensitivity = 1.0;

  double get yaw => _yaw;
  double get pitch => _pitch;

  void reset() {
    _yaw = 0;
    _pitch = 0;
    notifyListeners();
  }

  void addDelta(double dYaw, double dPitch) {
    _yaw = _normalize(_yaw + dYaw * sensitivity);
    _pitch = (_pitch + dPitch * sensitivity).clamp(-0.55, 0.55);
    notifyListeners();
  }

  void setAim(double yaw, double pitch) {
    _yaw = _normalize(yaw);
    _pitch = pitch.clamp(-0.55, 0.55);
    notifyListeners();
  }

  static double _normalize(double angle) {
    var a = angle;
    while (a > math.pi) {
      a -= math.pi * 2;
    }
    while (a < -math.pi) {
      a += math.pi * 2;
    }
    return a;
  }
}
