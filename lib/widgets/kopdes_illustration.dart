import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../app/themes/app_theme.dart';

/// Mengecek apakah sedang berjalan di lingkungan automated Flutter widget test
/// agar animasi ambient berulang tidak menahan `pumpAndSettle()`.
bool isRunningInWidgetTest() {
  final bindingName = WidgetsBinding.instance.runtimeType.toString();
  return bindingName.contains('Test');
}

/// Widget ilustrasi warga desa berjalan menuju Koperasi Desa Merah Putih
/// dengan animasi gerak lembut (ambient float & badge berjalan).
class KopdesIllustrationBanner extends StatefulWidget {
  final double height;
  final BorderRadius borderRadius;
  final bool showOverlayCaption;
  final String badgeText;
  final String headline;
  final String subtitle;

  const KopdesIllustrationBanner({
    super.key,
    this.height = 220,
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
    this.showOverlayCaption = true,
    this.badgeText = 'Pelayanan Sembako Desa',
    this.headline = 'Warga Menuju Kopdes',
    this.subtitle = 'Stok sembako tercatat rapi, transparan, dan siap melayani warga.',
  });

  @override
  State<KopdesIllustrationBanner> createState() =>
      _KopdesIllustrationBannerState();
}

class _KopdesIllustrationBannerState extends State<KopdesIllustrationBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientController;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
    if (!isRunningInWidgetTest()) {
      _ambientController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Gambar ilustrasi dengan efek zoom-pan sangat lembut
            AnimatedBuilder(
              animation: _ambientController,
              builder: (context, child) {
                final t = _ambientController.value;
                final scale = 1.0 + (t * 0.035);
                final dx = (t - 0.5) * 6.0;
                return Transform.translate(
                  offset: Offset(dx, 0),
                  child: Transform.scale(scale: scale, child: child),
                );
              },
              child: Image.asset(
                'assets/images/kopdes_illustration.jpg',
                fit: BoxFit.cover,
                alignment: Alignment.center,
                errorBuilder: (_, _, _) => Container(
                  decoration: const BoxDecoration(
                    gradient: AppColors.primaryGradient,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.storefront_rounded,
                      color: Colors.white,
                      size: 54,
                    ),
                  ),
                ),
              ),
            ),
            // Overlay gradien halus agar teks/badge tetap kontras dan elegan
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.45, 1.0],
                  colors: [
                    Colors.black.withValues(alpha: 0.10),
                    Colors.transparent,
                    const Color(0xFF450A0A).withValues(alpha: 0.78),
                  ],
                ),
              ),
            ),
            // Floating badge di pojok kiri atas dengan animasi mengambang
            Positioned(
              top: 12,
              left: 12,
              child: AnimatedBuilder(
                animation: _ambientController,
                builder: (context, child) {
                  final dy =
                      math.sin(_ambientController.value * math.pi * 2) * 2.5;
                  return Transform.translate(
                    offset: Offset(0, dy),
                    child: child,
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryRed,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        widget.badgeText,
                        style: const TextStyle(
                          color: AppColors.primaryRedDark,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (widget.showOverlayCaption)
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.headline,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
