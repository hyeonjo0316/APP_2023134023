import 'package:flutter/material.dart';

/// Constrains wide viewports into a centered 9:16 mobile portrait frame while
/// letting native portrait devices fill the screen edge-to-edge.
class MobilePortraitFrame extends StatelessWidget {
  /// Creates a [MobilePortraitFrame] wrapping [child].
  const MobilePortraitFrame({super.key, required this.child});

  /// Target mobile portrait width-to-height aspect ratio (`9:16`).
  static const double portraitAspectRatio = 9 / 16;

  /// Application subtree rendered inside the portrait viewport.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth || !constraints.hasBoundedHeight) {
          return child;
        }

        final maxWidth = constraints.maxWidth;
        final maxHeight = constraints.maxHeight;
        if (maxWidth <= 0 || maxHeight <= 0) {
          return child;
        }

        final currentRatio = maxWidth / maxHeight;
        if (currentRatio <= portraitAspectRatio) {
          return child;
        }

        final verticalPadding = maxHeight >= 680 ? 20.0 : 0.0;
        final frameHeight = maxHeight - verticalPadding * 2;
        final frameWidth = frameHeight * portraitAspectRatio;
        final radius = BorderRadius.circular(verticalPadding > 0 ? 28 : 20);

        return ColoredBox(
          color: const Color(0xFF1E2230),
          child: Center(
            child: Container(
              width: frameWidth,
              height: frameHeight,
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 32,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                  width: 1.5,
                ),
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(size: Size(frameWidth, frameHeight)),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
