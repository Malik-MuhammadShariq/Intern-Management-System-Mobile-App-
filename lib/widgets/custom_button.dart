import 'package:material_ui/material_ui.dart';

/// A reusable button with a subtle scale-down animation while pressed.
///
/// Built with Flutter's own [AnimatedScale] + [InkWell] so it stays light
/// and still gives a nice Material ripple effect.
class CustomButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;

  /// When true the button shows a small spinner and ignores taps.
  final bool loading;

  const CustomButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  @override
  State<CustomButton> createState() => _CustomButtonState();
}

class _CustomButtonState extends State<CustomButton> {
  bool _pressed = false;

  bool get _disabled => widget.onPressed == null || widget.loading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedScale(
      // Shrinks to 96% while the finger is down.
      scale: _pressed ? 0.96 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: Material(
        color: _disabled ? Colors.grey.shade400 : theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(14),
        elevation: _disabled ? 0 : 2,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTapDown: _disabled ? null : (_) => setState(() => _pressed = true),
          onTapUp: _disabled ? null : (_) => setState(() => _pressed = false),
          onTapCancel: _disabled ? null : () => setState(() => _pressed = false),
          onTap: _disabled ? null : widget.onPressed,
          child: Container(
            height: 52,
            alignment: Alignment.center,
            child: widget.loading
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(
                    widget.label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
