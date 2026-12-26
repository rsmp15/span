import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Frame-driven port of the pinned Reanimated 4.7.1 physics calculations.
/// The engine chooses a critically damped solution for zeta >= 1, not the
/// mathematical overdamped solution. Keeping this branch and relative energy
/// threshold avoids a slower Flutter SpringSimulation chevron.
class SpanSourceSpring extends ChangeNotifier {
  SpanSourceSpring({
    required TickerProvider vsync, required this.position,
    required this.mass, required this.damping, required this.stiffness,
  }) : target = position {
    _ticker = vsync.createTicker(_tick);
  }
  final double mass, damping, stiffness;
  late final Ticker _ticker;
  double position, target, velocity = 0, _initialEnergy = 0;
  Duration _last = Duration.zero;
  bool get active => _ticker.isActive;
  double get _omega0 => math.sqrt(stiffness / mass);
  double get _zeta => damping / (2 * math.sqrt(stiffness * mass));

  void animateTo(double value) {
    if (active && target == value) return;
    _ticker.stop();
    // Pinned Reanimated clips inherited velocity that points away from the
    // next target; retain momentum only when it already assists the change.
    if ((value > position && velocity < 0) || (value < position && velocity > 0)) {
      velocity = 0;
    }
    target = value;
    final displacement = position - target;
    // Source computes initial energy with configured default velocity (zero).
    _initialEnergy = .5 * stiffness * displacement * displacement;
    if (_initialEnergy == 0) {
      snap(value);
      return;
    }
    _last = Duration.zero;
    _ticker.start();
  }

  void snap(double value) {
    _ticker.stop();
    position = target = value;
    velocity = 0;
    notifyListeners();
  }

  void _tick(Duration elapsed) {
    final dt = math.min(math.max((elapsed - _last).inMicroseconds / 1000000, 0.0), .064);
    _last = elapsed;
    final x0 = position - target, v0 = velocity, w0 = _omega0, zeta = _zeta;
    if (zeta < 1) {
      final w1 = w0 * math.sqrt(1 - zeta * zeta);
      final sin1 = math.sin(w1 * dt), cos1 = math.cos(w1 * dt);
      final envelope = math.exp(-zeta * w0 * dt);
      final fragment = envelope * (sin1 * ((v0 + zeta * w0 * x0) / w1) + x0 * cos1);
      position = target + fragment;
      velocity = -zeta * w0 * fragment + envelope * (cos1 * (v0 + zeta * w0 * x0) - w1 * x0 * sin1);
    } else {
      final envelope = math.exp(-w0 * dt);
      final fragment = x0 + (v0 + w0 * x0) * dt;
      position = target + envelope * fragment;
      velocity = envelope * -w0 * fragment + envelope * (v0 + w0 * x0);
    }
    final displacement = target - position;
    final energy = .5 * stiffness * displacement * displacement + .5 * mass * velocity * velocity;
    if (energy / _initialEnergy <= 6e-9) {
      position = target;
      velocity = 0;
      _ticker.stop();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

