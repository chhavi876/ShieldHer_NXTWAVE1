import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';

class MotionService {
  StreamSubscription<AccelerometerEvent>? _accelSubscription;
  bool _motionDetected = false;

  // Threshold for motion intensity (tune empirically)
  static const double _motionThreshold = 12.0;
  static const double _stillThreshold = 1.5;

  void startMotionDetection({
    required Function(bool) onMotionChanged,
  }) {
    _accelSubscription = accelerometerEvents.listen((event) {
      final x = event.x;
      final y = event.y;
      final z = event.z;

      // Compute magnitude (vector length)
      final magnitude = sqrt(x * x + y * y + z * z);

      // Detect sudden motion spikes (jerk/shake/struggle)
      if (magnitude > _motionThreshold) {
        if (!_motionDetected) {
          _motionDetected = true;
          onMotionChanged(true);
        }
      } else if (magnitude < _stillThreshold) {
        // Reset when device is still
        if (_motionDetected) {
          _motionDetected = false;
          onMotionChanged(false);
        }
      }
    });
  }

  void stopMotionDetection() {
    _accelSubscription?.cancel();
    _accelSubscription = null;
    _motionDetected = false;
  }

  bool get currentMotion => _motionDetected;
}
