import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 20,
    this.onTap,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final colors = OpenItColors.of(context);
    final radius = BorderRadius.circular(borderRadius);

    final container = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: radius,
        color: gradient == null ? colors.surface.withAlpha(220) : null,
        gradient: gradient,
        border: Border.all(color: colors.border),
      ),
      child: child,
    );

    if (onTap == null) return container;

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: container,
      ),
    );
  }
}
