import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// A box whose gradient slowly drifts (8s loop). Calm and professional:
/// the colours stay in one family, only the angle moves.
class AnimatedGradientBox extends StatefulWidget {
  const AnimatedGradientBox({
    super.key,
    required this.child,
    this.colors = AppColors.brandGradient,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.padding = EdgeInsets.zero,
    this.duration = const Duration(seconds: 8),
  });

  final Widget child;
  final List<Color> colors;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final Duration duration;

  @override
  State<AnimatedGradientBox> createState() => _AnimatedGradientBoxState();
}

class _AnimatedGradientBoxState extends State<AnimatedGradientBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration)
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return Container(
          padding: widget.padding,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            gradient: LinearGradient(
              begin: Alignment.lerp(Alignment.topLeft, Alignment.bottomLeft, t)!,
              end: Alignment.lerp(Alignment.bottomRight, Alignment.topRight, t)!,
              colors: widget.colors,
            ),
          ),
          child: child,
        );
      },
    );
  }
}
