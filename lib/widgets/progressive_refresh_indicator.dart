import 'package:custom_refresh_indicator/custom_refresh_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/theme.dart';

/// A modern refresh indicator that progressively "builds up" as you pull down.
/// The loading circle arc grows proportionally to the pull distance.
class ProgressiveRefreshIndicator extends StatelessWidget {
  final Widget child;
  final Future<void> Function() onRefresh;
  final double displacement;

  const ProgressiveRefreshIndicator({
    super.key,
    required this.child,
    required this.onRefresh,
    this.displacement = 45,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return CustomRefreshIndicator(
      onRefresh: () async {
        HapticFeedback.mediumImpact();
        // Run refresh with minimum duration so spinner is visible
        await Future.wait([
          onRefresh(),
          Future.delayed(const Duration(milliseconds: 400)),
        ]);
      },
      triggerMode: IndicatorTriggerMode.anywhere,
      offsetToArmed: 60, // Lower threshold - refresh triggers sooner
      builder: (context, child, controller) {
        return Stack(
          children: [
            // Translate the child content down based on the pull value
            Transform.translate(
              offset: Offset(0, controller.value * displacement),
              child: child,
            ),
            // The progressive indicator - positioned below safe area
            if (controller.value > 0)
              Positioned(
                top: topPadding + (controller.value * displacement / 2) - 14,
                left: 0,
                right: 0,
                child: Center(
                  child: _ProgressiveCircle(controller: controller),
                ),
              ),
          ],
        );
      },
      child: child,
    );
  }
}

class _ProgressiveCircle extends StatelessWidget {
  final IndicatorController controller;

  const _ProgressiveCircle({required this.controller});

  @override
  Widget build(BuildContext context) {
    final isLoading = controller.isLoading;
    final value = controller.value.clamp(0.0, 1.0);

    return SizedBox(
      width: 28,
      height: 28,
      child: isLoading
          ? const _SpinningIndicator()
          : CustomPaint(
              painter: _ArcPainter(progress: value, color: AppTheme.accent),
            ),
    );
  }
}

class _SpinningIndicator extends StatefulWidget {
  const _SpinningIndicator();

  @override
  State<_SpinningIndicator> createState() => _SpinningIndicatorState();
}

class _SpinningIndicatorState extends State<_SpinningIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: _SpinningArcPainter(
            rotation: _controller.value * 2 * 3.14159,
            color: AppTheme.accent,
          ),
        );
      },
    );
  }
}

/// Paints a partial arc that grows based on the progress (0.0 to 1.0)
class _ArcPainter extends CustomPainter {
  final double progress;
  final Color color;

  _ArcPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - paint.strokeWidth) / 2;

    // Start from the top (-π/2) and sweep based on progress
    // The arc grows from 0 to a full circle (100%)
    final startAngle = -3.14159 / 2;
    final sweepAngle = progress * 2 * 3.14159;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Paints a spinning arc for the loading state
class _SpinningArcPainter extends CustomPainter {
  final double rotation;
  final Color color;

  _SpinningArcPainter({required this.rotation, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - paint.strokeWidth) / 2;

    // Save, rotate, draw, restore
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    canvas.translate(-center.dx, -center.dy);

    // Draw a partial arc (about 3/4 of a circle)
    const startAngle = -3.14159 / 2;
    const sweepAngle = 0.75 * 2 * 3.14159;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      paint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(_SpinningArcPainter oldDelegate) =>
      oldDelegate.rotation != rotation || oldDelegate.color != color;
}
