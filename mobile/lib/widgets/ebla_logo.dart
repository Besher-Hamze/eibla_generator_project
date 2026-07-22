import 'package:flutter/material.dart';

/// شعار جامعة إيبلا الخاصة
class EblaLogo extends StatelessWidget {
  final double size;
  final bool withWhiteRing;

  const EblaLogo({
    super.key,
    this.size = 120,
    this.withWhiteRing = false,
  });

  static const assetPath = 'assets/logo/logo.png';

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Icon(
        Icons.school_rounded,
        size: size * 0.7,
        color: Theme.of(context).colorScheme.primary,
      ),
    );

    if (!withWhiteRing) return image;

    return Container(
      width: size + 16,
      height: size + 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(8),
      child: ClipOval(child: image),
    );
  }
}

/// عنوان مع الشعار في شريط التطبيق
class EblaAppBarTitle extends StatelessWidget {
  final String title;
  final double logoSize;

  const EblaAppBarTitle({
    super.key,
    required this.title,
    this.logoSize = 32,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          EblaLogo.assetPath,
          width: logoSize,
          height: logoSize,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            title,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).appBarTheme.titleTextStyle,
          ),
        ),
      ],
    );
  }
}
