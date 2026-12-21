import '/flutter_flow/app_motion.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Shared look of the driver's Home and Events pages (user-approved design,
/// 2026-12-21). Every colour comes from the theme tokens.

/// Deep navy surface behind white text: the brand blue darkened.
Color brandNavy(BuildContext context) =>
    Color.lerp(FlutterFlowTheme.of(context).tertiary, Colors.black, 0.6)!;

/// An event photo filling its box, over a blue and gold racing backdrop. The
/// backdrop is what an event without a cover (or a broken one) shows, and it
/// is there while the photo loads.
///
/// [zoom] above 1 enlarges the photo from its bottom edge. Organisers' covers
/// carry a sponsor strip along the top; decorative crops zoom past it. Leave
/// it at 1 wherever the whole cover should be seen.
class EventPhoto extends StatelessWidget {
  const EventPhoto({super.key, required this.url, this.zoom = 1.0});

  final String? url;
  final double zoom;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final link = (url ?? '').trim();
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _RacingBackdropPainter(
              base: theme.tertiary,
              stripe: theme.primary,
              square: theme.secondaryBackground,
            ),
          ),
          if (link.isNotEmpty)
            Transform.scale(
              scale: zoom,
              alignment: Alignment.bottomCenter,
              child: Image.network(
                getCORSProxyUrl(link),
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                frameBuilder: (context, child, frame, wasSynchronous) =>
                    wasSynchronous
                        ? child
                        : AnimatedOpacity(
                            opacity: frame == null ? 0.0 : 1.0,
                            duration: motionDuration(context, AppMotion.slow),
                            child: child,
                          ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Slanted chequered flag and two gold speed stripes on the brand blue.
class _RacingBackdropPainter extends CustomPainter {
  const _RacingBackdropPainter({
    required this.base,
    required this.stripe,
    required this.square,
  });

  final Color base;
  final Color stripe;
  final Color square;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = base);

    final cell = size.longestSide / 11;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(size.width * 0.62, 0);
    canvas.skew(-0.33, 0);
    for (var row = 0; row * cell < size.height; row++) {
      final fade = (0.20 - row * 0.022).clamp(0.0, 1.0);
      final paint = Paint()..color = square.withValues(alpha: fade);
      for (var col = row % 2; col < 7; col += 2) {
        canvas.drawRect(
            Rect.fromLTWH(col * cell, row * cell, cell, cell), paint);
      }
    }
    canvas.restore();

    final gold = Paint()..color = stripe;
    void speedStripe(double left, double width) => canvas.drawPath(
          Path()
            ..moveTo(size.width * left, size.height)
            ..lineTo(size.width * (left + 0.62), 0)
            ..lineTo(size.width * (left + 0.62 + width), 0)
            ..lineTo(size.width * (left + width * 1.6), size.height)
            ..close(),
          gold,
        );
    speedStripe(-0.04, 0.06);
    speedStripe(0.16, 0.03);
  }

  @override
  bool shouldRepaint(_RacingBackdropPainter old) =>
      old.base != base || old.stripe != stripe || old.square != square;
}

enum EventPillTone { positive, attention, negative, neutral, glass }

/// Small solid label that stays readable on top of a photo.
class EventPill extends StatelessWidget {
  const EventPill({super.key, required this.label, required this.tone});

  final String label;
  final EventPillTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final (background, foreground) = switch (tone) {
      // Darkened: white on the plain success green is too low in contrast.
      EventPillTone.positive => (
          Color.lerp(theme.success, Colors.black, 0.35)!,
          Colors.white,
        ),
      EventPillTone.attention => (theme.primary, theme.primaryText),
      EventPillTone.negative => (theme.error, Colors.white),
      EventPillTone.neutral => (theme.secondaryBackground, theme.secondaryText),
      EventPillTone.glass => (
          brandNavy(context).withValues(alpha: 0.75),
          Colors.white,
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16.0),
        border: tone == EventPillTone.glass
            ? Border.all(color: Colors.white.withValues(alpha: 0.45))
            : null,
      ),
      child: Text(
        label,
        style: theme.bodySmall.override(
          font: GoogleFonts.inter(fontWeight: FontWeight.w500),
          color: foreground,
          fontSize: 12.0,
          letterSpacing: 0.0,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

enum EventButtonKind { primary, glass, outline }

/// Full-width button of the event pages: gold, see-through (on navy) or outlined.
class EventButton extends StatelessWidget {
  const EventButton({
    super.key,
    required this.text,
    required this.kind,
    required this.onPressed,
    this.height = 52.0,
  });

  final String text;
  final EventButtonKind kind;
  final double height;
  final Future<void> Function() onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final (fill, label, border) = switch (kind) {
      EventButtonKind.primary => (
          theme.primary,
          theme.primaryText,
          theme.primary,
        ),
      EventButtonKind.glass => (
          Colors.white.withValues(alpha: 0.14),
          Colors.white,
          Colors.white.withValues(alpha: 0.45),
        ),
      EventButtonKind.outline => (
          theme.secondaryBackground,
          theme.tertiary,
          theme.tertiary,
        ),
    };
    return FFButtonWidget(
      onPressed: onPressed,
      text: text,
      options: FFButtonOptions(
        width: double.infinity,
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 8.0),
        color: fill,
        elevation: 0.0,
        textStyle: theme.titleSmall.override(
          font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
          color: label,
          fontSize: 15.0,
          letterSpacing: 0.0,
          fontWeight: FontWeight.w600,
        ),
        borderSide: BorderSide(color: border),
        borderRadius: BorderRadius.circular(16.0),
      ),
    );
  }
}

/// The Race Central banner as a small rounded logo.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(10.0),
        child: Image.asset(
          'assets/images/Banner_Image.png',
          width: 150.0,
          height: 40.0,
          cacheWidth: 600,
          fit: BoxFit.cover,
          semanticLabel: 'Race Central',
        ),
      );
}

/// Tiles in a grid: 3 across on phones, 6 on wide screens.
class ShortcutGrid extends StatelessWidget {
  const ShortcutGrid({super.key, required this.tiles});

  final List<ShortcutTile> tiles;

  @override
  Widget build(BuildContext context) {
    const gap = 10.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 600.0 ? 6 : 3;
        final width = ((constraints.maxWidth - gap * (columns - 1)) / columns)
            .floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final tile in tiles) SizedBox(width: width, child: tile),
          ],
        );
      },
    );
  }
}

/// White tile with an icon and a label that opens a page.
class ShortcutTile extends StatelessWidget {
  const ShortcutTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Material(
      color: theme.secondaryBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18.0),
        side: BorderSide(color: theme.alternate),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: theme.primary.withValues(alpha: 0.2),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 92.0),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 6.0, vertical: 12.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 26.0, color: theme.tertiary),
                const SizedBox(height: 8.0),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.bodySmall.override(
                    font: GoogleFonts.inter(fontWeight: FontWeight.w500),
                    color: theme.primaryText,
                    fontSize: 13.0,
                    letterSpacing: 0.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
