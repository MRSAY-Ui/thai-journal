import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../constants/app_constants.dart';

/// iOS-style frosted-glass materials (PLAN.md Sections 1 & 3 - ios_materials.dart).
///
/// Used by the floating curved pill toolbar (Phase 3), the multi-tab bar
/// (Phase 5) and the audio replay bar (Phase 6). Mirrors Apple's
/// `ultraThinMaterial` + `backdrop-filter: blur` behavior (DESIGN.md
/// `sub-nav-frosted` / `floating-sticky-bar`).
class IosMaterials {
  IosMaterials._();

  /// Default blur radius for the ultra-thin material.
  static const double blur = 20.0;

  /// Default frosted tint - matches the underlying canvas at ~55% opacity.
  static const Color tint = Color(0x8CF5EFE6);

  /// Dark-mode frosted tint.
  static const Color darkTint = Color(0x8C1C1C1E);

  /// Wraps [child] in a backdrop blur + translucent fill + hairline border +
  /// soft drop shadow (elevation comes from blur, not hard shadows).
  static Widget glass({
    required Widget child,
    Color? color,
    double radius = 28,
    double blur = IosMaterials.blur,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
    BorderRadius? borderRadius,
  }) {
    final BorderRadius shape = borderRadius ?? BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: shape,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: color ?? tint,
            borderRadius: shape,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.35),
              width: 0.5,
            ),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }

  /// The 44pt circular translucent control chip (DESIGN.md
  /// `button-icon-circular`: rgba(210,210,215,0.64), pill radius).
  static Widget circularControl({
    required Widget child,
    VoidCallback? onTap,
  }) =>
      Material(
        color: const Color(0xA3D2D2D7),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: AppConstants.touchTarget,
            height: AppConstants.touchTarget,
            child: Center(child: child),
          ),
        ),
      );
}
