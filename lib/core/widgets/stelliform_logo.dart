import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Geometric extruded star brand mark for STELLIFORM by PT. Dobrak Mandiri.
///
/// Adapts planes dynamically to the active [AppPalette] light or dark theme
/// while preserving the multi-faceted star silhouette without raster scaling artifacts.
class StelliformLogo extends StatelessWidget {
  const StelliformLogo({
    super.key,
    this.size = 48,
    this.semanticLabel,
    this.showBadge = false,
  });

  final double size;
  final String? semanticLabel;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget mark = CustomPaint(
      size: Size.square(showBadge ? size * 0.76 : size),
      painter: _StelliformStarPainter(palette: c, isDark: isDark, onForestBadge: showBadge && !isDark),
    );

    if (showBadge) {
      mark = Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [c.brandTint, c.cardBg]
                : [const Color(0xFF236339), const Color(0xFF10331D)],
          ),
          borderRadius: BorderRadius.circular(
            size >= 56 ? AppTheme.radiusLg : AppTheme.radiusMd,
          ),
          border: Border.all(
            color: isDark ? c.hairline : c.brand,
          ),
        ),
        child: mark,
      );
    }

    if (semanticLabel != null) {
      return Semantics(
        image: true,
        label: semanticLabel,
        child: ExcludeSemantics(child: mark),
      );
    }

    return ExcludeSemantics(child: mark);
  }
}

class _StelliformStarPainter extends CustomPainter {
  const _StelliformStarPainter({
    required this.palette,
    required this.isDark,
    required this.onForestBadge,
  });

  final AppPalette palette;
  final bool isDark;
  final bool onForestBadge;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;

    Offset pt(double x, double y) => Offset(x * s, y * s);

    Path poly(List<(double, double)> coords) {
      final path = Path()..moveTo(coords[0].$1 * s, coords[0].$2 * s);
      for (var i = 1; i < coords.length; i++) {
        path.lineTo(coords[i].$1 * s, coords[i].$2 * s);
      }
      path.close();
      return path;
    }

    void fillGradientQuad(
      (double, double) p0,
      (double, double) p1,
      (double, double) p2,
      (double, double) p3,
      List<Color> colors,
      List<double> stops,
    ) {
      final paint = Paint()
        ..style = PaintingStyle.fill
        ..shader = ui.Gradient.linear(
          pt((p0.$1 + p1.$1) * 0.5, (p0.$2 + p1.$2) * 0.5),
          pt((p2.$1 + p3.$1) * 0.5, (p2.$2 + p3.$2) * 0.5),
          colors,
          stops,
        );
      canvas.drawPath(poly([p0, p1, p2, p3]), paint);
    }

    void fillSolid(List<(double, double)> coords, Color color) {
      canvas.drawPath(
        poly(coords),
        Paint()
          ..style = PaintingStyle.fill
          ..color = color,
      );
    }

    final Color backTop;
    final Color backFace;
    final Color backShadow;
    final Color ulLeftStart;
    final Color ulLeftMid;
    final Color ulLeftEnd;
    final Color ulLeftRimStart;
    final Color ulFinStart;
    final Color ulFinEnd;
    final Color ulChannelStart;
    final Color ulChannelMid;
    final Color ulChannelEnd;
    final Color ulCapFace;
    final Color ulCapShadow;
    final Color gapSpineStart;
    final Color gapSpineEnd;
    final Color wingLeftMid;
    final Color wingLeftDark;
    final Color wingBottomStart;
    final Color wingBottomEnd;
    final Color wingBottomFace;
    final Color lrTopStart;
    final Color lrTopEnd;
    final Color lrMidStart;
    final Color lrMidEnd;
    final Color lrSideStart;
    final Color lrSideEnd;
    final Color lrCapFill;
    final Color lrCapHi;
    final Color lrCapEdge;

    if (onForestBadge) {
      backTop = const Color(0xFFB6E3C5);
      backFace = const Color(0xFF22633A);
      backShadow = const Color(0xFF0C2A18);
      ulLeftStart = const Color(0xFFFFFFFF);
      ulLeftMid = const Color(0xFFEAF3EC);
      ulLeftEnd = const Color(0x00EAF3EC);
      ulLeftRimStart = const Color(0xCCFFFFFF);
      ulFinStart = const Color(0xFFFFFFFF);
      ulFinEnd = const Color(0x00FFFFFF);
      ulChannelStart = const Color(0xFFD97706);
      ulChannelMid = const Color(0xEBA83D12);
      ulChannelEnd = const Color(0x00EAF3EC);
      ulCapFace = const Color(0xFFFFFFFF);
      ulCapShadow = const Color(0xE60E2E1B);
      gapSpineStart = const Color(0xF00B2414);
      gapSpineEnd = const Color(0x00143D22);
      wingLeftMid = const Color(0xFF5CB57D);
      wingLeftDark = const Color(0xFF0E301C);
      wingBottomStart = const Color(0xFFE6F5EB);
      wingBottomEnd = const Color(0x007CD8A0);
      wingBottomFace = const Color(0xFF86DBA6);
      lrTopStart = const Color(0xFFFFFFFF);
      lrTopEnd = const Color(0x00EAF3EC);
      lrMidStart = const Color(0xFFB4E3C4);
      lrMidEnd = const Color(0x007CD8A0);
      lrSideStart = const Color(0xF564B882);
      lrSideEnd = const Color(0x002E7345);
      lrCapFill = const Color(0xFFF2F9F4);
      lrCapHi = const Color(0xFFFFFFFF);
      lrCapEdge = const Color(0xD6FFFFFF);
    } else if (isDark) {
      backTop = palette.brandText.withValues(alpha: 0.92);
      backFace = palette.brand;
      backShadow = const Color(0xFF0E2918);
      ulLeftStart = palette.onBrandMuted;
      ulLeftMid = palette.brandText.withValues(alpha: 0.55);
      ulLeftEnd = palette.brandText.withValues(alpha: 0.0);
      ulLeftRimStart = palette.brandText.withValues(alpha: 0.72);
      ulFinStart = const Color(0xFFFFFFFF);
      ulFinEnd = palette.onBrandMuted.withValues(alpha: 0.0);
      ulChannelStart = palette.warning;
      ulChannelMid = const Color(0xD8C25B14);
      ulChannelEnd = palette.brand.withValues(alpha: 0.0);
      ulCapFace = const Color(0xFFEAF6EE);
      ulCapShadow = const Color(0xEB0F2B1A);
      gapSpineStart = const Color(0xEB0C1811);
      gapSpineEnd = palette.brand.withValues(alpha: 0.0);
      wingLeftMid = const Color(0xFF3D9960);
      wingLeftDark = const Color(0xFF163A24);
      wingBottomStart = const Color(0xFFA9E6BF);
      wingBottomEnd = palette.brand.withValues(alpha: 0.0);
      wingBottomFace = const Color(0xFF67C48A);
      lrTopStart = const Color(0xFFEEF5F0);
      lrTopEnd = palette.brandText.withValues(alpha: 0.0);
      lrMidStart = palette.brandText.withValues(alpha: 0.96);
      lrMidEnd = palette.brand.withValues(alpha: 0.0);
      lrSideStart = const Color(0xF0358C56);
      lrSideEnd = palette.brandTint.withValues(alpha: 0.0);
      lrCapFill = const Color(0xFFD4EEDC);
      lrCapHi = const Color(0xFFFFFFFF);
      lrCapEdge = palette.brandText.withValues(alpha: 0.72);
    } else {
      backTop = const Color(0xFF9DCCAD);
      backFace = palette.brand;
      backShadow = const Color(0xFF10301C);
      ulLeftStart = const Color(0xFFE0F0E5);
      ulLeftMid = const Color(0xB89CC7AA);
      ulLeftEnd = const Color(0x0078B58C);
      ulLeftRimStart = palette.brand.withValues(alpha: 0.72);
      ulFinStart = const Color(0xFFFFFFFF);
      ulFinEnd = palette.brandTint.withValues(alpha: 0.0);
      ulChannelStart = palette.warning;
      ulChannelMid = const Color(0xE0CA5C18);
      ulChannelEnd = const Color(0x00D97706);
      ulCapFace = const Color(0xFFF4FAF6);
      ulCapShadow = const Color(0xE6143D22);
      gapSpineStart = const Color(0xEB143D22);
      gapSpineEnd = palette.brand.withValues(alpha: 0.0);
      wingLeftMid = const Color(0xFF25693D);
      wingLeftDark = const Color(0xFF12361F);
      wingBottomStart = const Color(0xFFBAE0C6);
      wingBottomEnd = const Color(0x002E7345);
      wingBottomFace = const Color(0xFF5FA878);
      lrTopStart = const Color(0xFFF6FBF7);
      lrTopEnd = const Color(0x00BAE0C6);
      lrMidStart = const Color(0xFF4A9464);
      lrMidEnd = palette.brand.withValues(alpha: 0.0);
      lrSideStart = palette.brand.withValues(alpha: 0.96);
      lrSideEnd = const Color(0x00143D22);
      lrCapFill = palette.brandTint;
      lrCapHi = const Color(0xFFFFFFFF);
      lrCapEdge = palette.brand.withValues(alpha: 0.8);
    }

    // 1. Back-left secondary star silhouette.
    fillSolid(
      [(0.08, 0.675), (0.17, 0.565), (0.22, 0.62), (0.17, 0.67)],
      backTop,
    );
    fillSolid(
      [
        (0.08, 0.675),
        (0.17, 0.67),
        (0.27, 0.665),
        (0.295, 0.71),
        (0.21, 0.715),
        (0.15, 0.785),
        (0.17, 0.71),
      ],
      backFace,
    );
    fillSolid(
      [(0.22, 0.62), (0.275, 0.615), (0.33, 0.68), (0.295, 0.715), (0.265, 0.665)],
      backShadow,
    );

    // 2. Upper-left extruded prism arm.
    fillGradientQuad(
      (0.11, 0.54),
      (0.268, 0.622),
      (0.612, 0.132),
      (0.46, 0.06),
      [ulLeftStart, ulLeftMid, ulLeftEnd],
      [0.0, 0.45, 1.0],
    );
    // Crisp fading outer left contour line so light mode holds contrast on off-white canvas.
    canvas.drawLine(
      pt(0.11, 0.54),
      pt(0.44, 0.09),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.012).clamp(0.8, 2.2)
        ..strokeCap = StrokeCap.round
        ..shader = ui.Gradient.linear(
          pt(0.11, 0.54),
          pt(0.44, 0.09),
          [ulLeftRimStart, ulLeftEnd],
        ),
    );
    // Upright stepped fin highlight bevel.
    fillGradientQuad(
      (0.268, 0.622),
      (0.274, 0.505),
      (0.615, 0.085),
      (0.610, 0.135),
      [ulFinStart, ulFinEnd],
      [0.0, 1.0],
    );
    // Inner warm terracotta/amber channel walls.
    fillGradientQuad(
      (0.274, 0.505),
      (0.312, 0.642),
      (0.70, 0.15),
      (0.615, 0.085),
      [ulChannelMid, ulChannelEnd],
      [0.0, 1.0],
    );
    fillGradientQuad(
      (0.312, 0.642),
      (0.34, 0.688),
      (0.77, 0.12),
      (0.70, 0.15),
      [ulChannelStart, ulChannelMid, ulChannelEnd],
      [0.0, 0.48, 1.0],
    );
    // Solid upper-left front chevron face (simple clockwise contour without holes).
    fillSolid(
      [
        (0.11, 0.54),
        (0.268, 0.622),
        (0.274, 0.505),
        (0.285, 0.515),
        (0.284, 0.635),
        (0.312, 0.642),
        (0.34, 0.688),
        (0.282, 0.672),
        (0.258, 0.642),
      ],
      ulCapFace,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0.11 * s, 0.54 * s)
        ..lineTo(0.282 * s, 0.672 * s)
        ..lineTo(0.34 * s, 0.688 * s),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.014).clamp(1.0, 2.8)
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = ulCapShadow,
    );

    // 3. Central diagonal gap spine shadow & subtle left bevel fin.
    fillGradientQuad(
      (0.342, 0.722),
      (0.37, 0.715),
      (0.725, 0.27),
      (0.66, 0.33),
      [gapSpineStart, gapSpineEnd],
      [0.0, 1.0],
    );
    fillGradientQuad(
      (0.34, 0.76),
      (0.37, 0.715),
      (0.665, 0.325),
      (0.625, 0.365),
      [wingLeftMid, gapSpineEnd],
      [0.0, 1.0],
    );

    // 4. Lower-right underside wings.
    fillSolid(
      [(0.22, 0.89), (0.355, 0.755), (0.375, 0.725), (0.41, 0.79), (0.35, 0.82)],
      wingLeftMid,
    );
    fillSolid(
      [(0.35, 0.82), (0.41, 0.79), (0.53, 0.94)],
      wingLeftDark,
    );
    fillGradientQuad(
      (0.49, 0.84),
      (0.53, 0.94),
      (0.87, 0.51),
      (0.89, 0.43),
      [wingBottomStart, wingBottomEnd],
      [0.0, 1.0],
    );
    fillSolid(
      [(0.375, 0.725), (0.54, 0.855), (0.53, 0.94), (0.35, 0.82), (0.41, 0.78)],
      wingBottomFace,
    );

    // 5. Lower-right foreground extruded star prism.
    fillGradientQuad(
      (0.37, 0.715),
      (0.44, 0.72),
      (0.81, 0.27),
      (0.755, 0.24),
      [lrTopStart, lrTopEnd],
      [0.0, 1.0],
    );
    fillGradientQuad(
      (0.44, 0.72),
      (0.56, 0.765),
      (0.915, 0.33),
      (0.81, 0.27),
      [lrMidStart, lrMidEnd],
      [0.0, 1.0],
    );
    fillGradientQuad(
      (0.50, 0.77),
      (0.54, 0.855),
      (0.89, 0.415),
      (0.91, 0.34),
      [lrSideStart, lrSideEnd],
      [0.0, 1.0],
    );
    // Luminous right notch cutaway.
    fillSolid(
      [(0.50, 0.77), (0.56, 0.765), (0.54, 0.855)],
      lrCapHi,
    );
    // Foreground front star cap face.
    fillSolid(
      [(0.37, 0.715), (0.44, 0.72), (0.56, 0.765), (0.50, 0.77), (0.54, 0.855)],
      lrCapFill,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0.37 * s, 0.715 * s)
        ..lineTo(0.54 * s, 0.855 * s),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.012).clamp(0.8, 2.2)
        ..strokeCap = StrokeCap.round
        ..color = lrCapEdge,
    );
  }

  @override
  bool shouldRepaint(covariant _StelliformStarPainter oldDelegate) {
    return oldDelegate.palette != palette ||
        oldDelegate.isDark != isDark ||
        oldDelegate.onForestBadge != onForestBadge;
  }
}
