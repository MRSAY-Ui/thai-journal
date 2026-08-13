import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'web_bridge.dart';

/// Haptic feedback (PLAN.md Section 1 - haptic_service.dart).
///
/// iOS Safari does not expose `navigator.vibrate`, so on web the service
/// falls back to the standard Flutter `HapticFeedback` API. The settings
/// toggle gates every call (settingsProvider.hapticsEnabled).
class HapticService {
  HapticService._();

  /// Short light tap (tool switches, lasso select).
  static Future<void> light() async {
    if (kIsWeb) {
      WebBridge.vibrate(5);
    } else {
      await HapticFeedback.lightImpact();
    }
  }

  /// Medium tap (stroke commit).
  static Future<void> medium() async {
    if (kIsWeb) {
      WebBridge.vibrate(12);
    } else {
      await HapticFeedback.mediumImpact();
    }
  }

  /// Strong tap (destructive actions, snap success).
  static Future<void> heavy() async {
    if (kIsWeb) {
      WebBridge.vibrate(25);
    } else {
      await HapticFeedback.heavyImpact();
    }
  }

  /// Selection tick (scrolling, slider drag).
  static Future<void> selection() async {
    if (kIsWeb) {
      WebBridge.vibrate(3);
    } else {
      await HapticFeedback.selectionClick();
    }
  }

  /// Notification-style buzz (success).
  static Future<void> success() async {
    if (kIsWeb) {
      WebBridge.vibrate(18);
    } else {
      await HapticFeedback.vibrate();
    }
  }
}
