import '/components/event_visuals.dart';
import '/flutter_flow/app_motion.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Page template (reference UI, 2026-12-22): the look of the approved driver
/// Home / Events pages as a shell for inner pages. Navy header with a back
/// button, an italic white title, an optional subtitle and an optional photo
/// banner; a scrolling body on the page background with a 20 dp margin.
/// Everything comes from theme tokens. See design-system.md.

/// Content width cap on tablets and the web.
const double kAppPageMaxWidth = 720.0;

/// Page margin and gap between the body's blocks.
const double kAppPageMargin = 20.0;
const double kAppPageGap = 16.0;

class AppPage extends StatelessWidget {
  /// A page whose body is a list of [children] (cards, headings, tiles).
  const AppPage({
    super.key,
    required this.title,
    this.subtitle,
    this.bannerUrl,
    this.showBack = true,
    this.onBack,
    this.children = const [],
    this.body,
    this.animateEntrance = true,
  }) : fillBody = false;

  /// A page that shows one status [message] (an `AppEmptyState`, an error
  /// card, ...) centred under the header.
  const AppPage.message({
    super.key,
    required this.title,
    required Widget message,
    this.subtitle,
    this.showBack = true,
    this.onBack,
  })  : bannerUrl = null,
        children = const [],
        body = message,
        animateEntrance = true,
        fillBody = false;

  /// A page that shows a loading [skeleton] (e.g. `EventInfoLoading`) under the
  /// header.
  const AppPage.loading({
    super.key,
    required this.title,
    required Widget skeleton,
    this.subtitle,
    this.showBack = true,
    this.onBack,
  })  : bannerUrl = null,
        children = const [],
        body = skeleton,
        animateEntrance = true,
        fillBody = false;

  /// A page whose [child] fills all the space under the header and does not
  /// scroll with it (a web view with its own scrolling, e.g. Live Timing).
  /// No entrance fade (platform views) and no width cap, so wide timing
  /// tables keep the full screen width.
  const AppPage.fill({
    super.key,
    required this.title,
    required Widget child,
    this.subtitle,
    this.onBack,
  })  : bannerUrl = null,
        showBack = true,
        children = const [],
        body = child,
        animateEntrance = false,
        fillBody = true;

  final String title;
  final String? subtitle;

  /// Photo behind the header (cover, over the racing backdrop). Null = none.
  final String? bannerUrl;

  /// False on a page the user can't go back from (Create Profile): the header
  /// shows the logo instead of the back button.
  final bool showBack;

  /// Defaults to `context.safePop()`.
  final VoidCallback? onBack;

  /// Body blocks, spaced by [kAppPageGap]. The first few fade in.
  final List<Widget> children;

  /// A single body widget instead of [children] (status messages, skeletons).
  /// Messages scroll, so they never overflow at large text sizes.
  final Widget? body;

  /// Fade/slide the first children in. Turn off for pages holding a platform
  /// view (YouTube player / web view): an opacity layer over it can hide the
  /// video preview, and it would replay after leaving fullscreen.
  final bool animateEntrance;

  /// Set by [AppPage.fill]: [body] takes the remaining height, no scrolling.
  final bool fillBody;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final single = body;

    if (fillBody && single != null) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: theme.primaryBackground,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: title,
                subtitle: subtitle,
                onBack: onBack,
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(12.0, 12.0, 12.0, bottom + 12.0),
                  child: single,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final Widget content;
    if (single != null) {
      content = Padding(
        padding: EdgeInsets.fromLTRB(
            kAppPageMargin, kAppPageGap, kAppPageMargin, bottom + 24.0),
        child: Center(child: single),
      );
    } else {
      content = Padding(
        padding: EdgeInsets.fromLTRB(
            kAppPageMargin, 24.0, kAppPageMargin, bottom + 32.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: kAppPageGap),
              animateEntrance
                  ? children[i].listEntrance(context, i)
                  : children[i],
            ],
          ],
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Light status-bar icons over the navy header, as on Home / Events.
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: theme.primaryBackground,
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: title,
                subtitle: subtitle,
                bannerUrl: bannerUrl,
                showBack: showBack,
                onBack: onBack,
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: kAppPageMaxWidth),
                  child: content,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Navy header of [AppPage]: back button, title, subtitle, optional banner.
class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.bannerUrl,
    this.showBack = true,
    this.onBack,
  });

  final String title;
  final String? subtitle;
  final String? bannerUrl;
  final bool showBack;
  final VoidCallback? onBack;

  static const double _bannerHeight = 150.0;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final navy = brandNavy(context);
    final top = MediaQuery.paddingOf(context).top;
    final hasBanner = (bannerUrl ?? '').trim().isNotEmpty;
    final sub = (subtitle ?? '').trim();

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.headlineLarge.override(
              font: GoogleFonts.interTight(
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
              ),
              color: Colors.white,
              fontSize: 28.0,
              letterSpacing: 0.0,
              fontWeight: FontWeight.w600,
              fontStyle: FontStyle.italic,
              lineHeight: 1.15,
            ),
          ),
        ),
        if (sub.isNotEmpty) ...[
          const SizedBox(height: 4.0),
          Text(
            sub,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.bodyMedium.override(
              font: GoogleFonts.inter(fontWeight: FontWeight.w500),
              color: Colors.white.withValues(alpha: 0.8),
              letterSpacing: 0.0,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );

    final Widget backButton =
        showBack ? AppBackButton(onPressed: onBack) : const BrandLogo();

    final Widget inner;
    if (hasBanner) {
      inner = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          backButton,
          const SizedBox(height: _bannerHeight - 48.0),
          titleBlock,
        ],
      );
    } else if (!showBack) {
      inner = SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [backButton, const SizedBox(height: 16.0), titleBlock],
        ),
      );
    } else {
      inner = Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          backButton,
          const SizedBox(width: 12.0),
          Expanded(child: titleBlock),
        ],
      );
    }

    final padded = Padding(
      padding:
          EdgeInsets.fromLTRB(kAppPageMargin, top + 12.0, kAppPageMargin, 24.0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kAppPageMaxWidth),
          child: inner,
        ),
      ),
    );

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32.0)),
      child: Stack(
        children: [
          Positioned.fill(child: ColoredBox(color: navy)),
          if (hasBanner) ...[
            Positioned(
              left: 0.0,
              right: 0.0,
              top: 0.0,
              height: top + _bannerHeight + 48.0,
              child: EventPhoto(url: bannerUrl),
            ),
            Positioned(
              left: 0.0,
              right: 0.0,
              top: 0.0,
              height: top + _bannerHeight + 49.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      navy.withValues(alpha: 0.55),
                      navy.withValues(alpha: 0.0),
                      navy,
                    ],
                    stops: const [0.0, 0.4, 1.0],
                  ),
                ),
              ),
            ),
          ],
          padded,
        ],
      ),
    );
  }
}

/// Round see-through back button for the navy header (48 dp target).
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed});

  /// Defaults to `context.safePop()`.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Back',
      excludeSemantics: true,
      // Keep the tap action for screen readers (excludeSemantics drops it).
      onTap: onPressed ?? () => context.safePop(),
      child: Tooltip(
        message: 'Back',
        child: SizedBox(
          width: 48.0,
          height: 48.0,
          child: Material(
            color: Colors.white.withValues(alpha: 0.14),
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed ?? () => context.safePop(),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 24.0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Heading above a group of cards.
class AppSectionHeading extends StatelessWidget {
  const AppSectionHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Semantics(
      header: true,
      child: Text(
        text,
        style: theme.titleMedium.override(
          font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
          color: theme.primaryText,
          letterSpacing: 0.0,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// White content card: radius 22, `alternate` hairline border.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20.0),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(22.0),
        border: Border.all(color: theme.alternate),
      ),
      child: child,
    );
  }
}

/// Card with a round icon badge, a title and a secondary line (e.g. the
/// identity of the thing the page is about).
class AppInfoCard extends StatelessWidget {
  const AppInfoCard({
    super.key,
    required this.icon,
    required this.title,
    this.detail,
    this.detailIcon,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final IconData? detailIcon;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final line = (detail ?? '').trim();
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 56.0,
            height: 56.0,
            decoration: BoxDecoration(
              color: theme.primary.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: theme.tertiary, size: 28.0),
          ),
          const SizedBox(width: 16.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.titleLarge.override(
                    font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                    color: theme.primaryText,
                    fontSize: 20.0,
                    letterSpacing: 0.0,
                    fontWeight: FontWeight.w600,
                    lineHeight: 1.25,
                  ),
                ),
                if (line.isNotEmpty) ...[
                  const SizedBox(height: 4.0),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (detailIcon != null) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 2.0),
                          child: Icon(detailIcon,
                              size: 16.0, color: theme.secondaryText),
                        ),
                        const SizedBox(width: 4.0),
                      ],
                      Expanded(
                        child: Text(
                          line,
                          style: theme.bodyMedium.override(
                            font:
                                GoogleFonts.inter(fontWeight: FontWeight.w500),
                            color: theme.secondaryText,
                            letterSpacing: 0.0,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Small tile with an icon badge, a label and a value (radius 18).
class AppStatTile extends StatelessWidget {
  const AppStatTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.tone,
  });

  final IconData icon;
  final String label;
  final String value;

  /// Badge colour (a theme token); defaults to the gold `primary`.
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final badge = tone ?? theme.primary;
    return Semantics(
      container: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: theme.secondaryBackground,
          borderRadius: BorderRadius.circular(18.0),
          border: Border.all(color: theme.alternate),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40.0,
              height: 40.0,
              decoration: BoxDecoration(
                color: badge.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 22.0, color: theme.tertiary),
            ),
            const SizedBox(height: 12.0),
            Text(
              label,
              style: theme.bodySmall.override(
                font: GoogleFonts.inter(fontWeight: FontWeight.w500),
                color: theme.secondaryText,
                letterSpacing: 0.0,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2.0),
            Text(
              value,
              style: theme.titleLarge.override(
                font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                color: theme.primaryText,
                letterSpacing: 0.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// [AppStatTile]s in a grid: 3 across from 480 dp, otherwise 2 (a last odd
/// tile spans the full width).
class AppStatGrid extends StatelessWidget {
  const AppStatGrid({super.key, required this.tiles});

  final List<AppStatTile> tiles;

  @override
  Widget build(BuildContext context) {
    const gap = 12.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 480.0 ? 3 : 2;
        double widthFor(int columnsInRow) =>
            ((constraints.maxWidth - gap * (columnsInRow - 1)) / columnsInRow)
                .floorToDouble();
        final lastAlone = tiles.length % columns == 1 && tiles.length > 1;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < tiles.length; i++)
              SizedBox(
                width: lastAlone && i == tiles.length - 1
                    ? constraints.maxWidth
                    : widthFor(columns),
                child: tiles[i],
              ),
          ],
        );
      },
    );
  }
}
