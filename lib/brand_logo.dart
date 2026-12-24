import 'package:flutter/material.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    required this.size,
    required this.fallbackIcon,
    required this.fallbackColor,
    this.backgroundColor,
    this.border,
    this.shape = BoxShape.rectangle,
    this.borderRadius,
  });

  static const assetPath = 'assets/images/mitra_kirim.png';

  final double size;
  final IconData fallbackIcon;
  final Color fallbackColor;
  final Color? backgroundColor;
  final Border? border;
  final BoxShape shape;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final clipRadius = shape == BoxShape.circle
        ? BorderRadius.circular(size / 2)
        : borderRadius ?? BorderRadius.zero;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: shape,
        borderRadius: shape == BoxShape.rectangle ? borderRadius : null,
        border: border,
      ),
      child: ClipRRect(
        borderRadius: clipRadius,
        child: Image.asset(
          assetPath,
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) =>
              Icon(fallbackIcon, color: fallbackColor, size: size * .56),
        ),
      ),
    );
  }
}
