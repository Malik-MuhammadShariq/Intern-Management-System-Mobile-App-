import 'package:material_ui/material_ui.dart';

/// An animated circular progress indicator that smoothly animates to the
/// given [percentage] whenever it changes.
///
/// Uses Flutter's built-in [TweenAnimationBuilder], so no extra packages
/// are needed for this widget.
class AnimatedProgressBar extends StatelessWidget {
  /// Progress from 0 to 100.
  final double percentage;

  final double size;
  final double strokeWidth;
  final Color color;

  const AnimatedProgressBar({
    super.key,
    required this.percentage,
    this.size = 120,
    this.strokeWidth = 10,
    this.color = const Color(0xFF1565C0),
  });

  @override
  Widget build(BuildContext context) {
    // Make sure the value is always between 0 and 1.
    final clamped = percentage.clamp(0.0, 100.0) / 100.0;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: clamped),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: value,
                strokeWidth: strokeWidth,
                backgroundColor: Colors.grey.shade300,
                valueColor: AlwaysStoppedAnimation<Color>(color),
                strokeCap: StrokeCap.round,
              ),
              // The number counts up together with the ring.
              Text(
                '${(value * 100).round()}%',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
        );
      },
    );
  }
}
