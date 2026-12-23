import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.size = 34,
    this.showLabel = true,
  });

  final double size;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final colors = OpenItColors.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.32),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors.secondaryAccent,
                colors.accent,
                Color.lerp(colors.accent, Colors.black, 0.35)!,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: colors.accent.withAlpha(90),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            Icons.play_arrow_rounded,
            color: Colors.white,
            size: size * 0.68,
          ),
        ),
        if (showLabel) ...[
          const SizedBox(width: 10),
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: size * 0.56,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
                color: colors.textPrimary,
              ),
              children: [
                const TextSpan(text: 'OPEN '),
                TextSpan(
                  text: 'IT',
                  style: TextStyle(color: colors.secondaryAccent),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
