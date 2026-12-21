import 'dart:math' as math;

import '/backend/supabase/supabase.dart';
import '/components/event_visuals.dart';
import '/flutter_flow/app_motion.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/pages/user_pages/event_actions.dart';
import '/pages/user_pages/event_display.dart';
import '/pages/user_pages/event_registration_guard.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Content width on tablets and wide web windows.
const double kDriverHomeMaxWidth = 960.0;

/// Large swipeable banner of the featured events. The photos drift slower
/// than the page while it scrolls ([scroll]); not when motion is reduced.
class FeaturedEventsBanner extends StatefulWidget {
  const FeaturedEventsBanner({
    super.key,
    required this.events,
    required this.scroll,
    this.onRegister,
    this.onView,
    this.needsCode = false,
    this.onEventCode,
    this.loginLabel,
    this.onLogin,
  }) : assert(onLogin != null || (onRegister != null && onView != null));

  final List<EventsRow> events;

  /// No events because the driver hasn't entered an event code yet.
  final bool needsCode;

  /// Shows the gold "Event Code" button at the top.
  final VoidCallback? onEventCode;
  final ScrollController scroll;
  final Future<void> Function(EventsRow event)? onRegister;
  final Future<void> Function(EventsRow event)? onView;

  /// Guests: one [loginLabel] button per event and "Log in" at the top, and
  /// no registration status.
  final String? loginLabel;
  final VoidCallback? onLogin;

  @override
  State<FeaturedEventsBanner> createState() => _FeaturedEventsBannerState();
}

class _FeaturedEventsBannerState extends State<FeaturedEventsBanner> {
  final _pages = PageController();
  int _current = 0;

  @override
  void didUpdateWidget(covariant FeaturedEventsBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Fewer events than before (list updated live): stay on a real page.
    _current = math.min(_current, math.max(0, widget.events.length - 1));
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    // Room for the text block grows with the phone's text size.
    final textScale =
        (MediaQuery.textScalerOf(context).scale(16.0) / 16.0).clamp(1.0, 2.5);
    // (faster than the text itself: lines also wrap more often).
    final events = widget.events;
    // Shorter without events, so what comes next is on the first screen.
    final height = MediaQuery.paddingOf(context).top +
        (events.isEmpty
            ? 400.0 + 760.0 * (textScale - 1.0)
            : 640.0 + 490.0 * (textScale - 1.0));

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36.0)),
      child: Container(
        height: height,
        color: brandNavy(context),
        child: Stack(
          children: [
            if (events.isEmpty)
              _NoEventsSlide(needsCode: widget.needsCode)
            else
              PageView.builder(
                controller: _pages,
                itemCount: events.length,
                onPageChanged: (index) => setState(() => _current = index),
                itemBuilder: (context, index) => _EventSlide(
                  event: events[index],
                  scroll: widget.scroll,
                  loginLabel: widget.loginLabel,
                  onLogin: widget.onLogin,
                  onRegister: () async =>
                      widget.onRegister?.call(events[index]),
                  onView: () async => widget.onView?.call(events[index]),
                ),
              ),
            Positioned(
              left: 20.0,
              top: MediaQuery.paddingOf(context).top + 16.0,
              child: const BrandLogo(),
            ),
            if (widget.onEventCode != null)
              Positioned(
                left: 182.0, // beside the logo
                right: 20.0,
                top: MediaQuery.paddingOf(context).top + 12.0,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: FilledButton.icon(
                      onPressed: widget.onEventCode,
                      icon: const Icon(Icons.vpn_key_rounded, size: 18.0),
                      label: Text(
                        'Event Code',
                        style: theme.bodyMedium.override(
                          font: GoogleFonts.inter(fontWeight: FontWeight.w500),
                          letterSpacing: 0.0,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.primary,
                        foregroundColor: theme.primaryText,
                        minimumSize: const Size(0.0, 48.0),
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                ),
              ),
            if (widget.onLogin != null)
              Positioned(
                right: 20.0,
                top: MediaQuery.paddingOf(context).top + 14.0,
                child: TextButton(
                  onPressed: widget.onLogin,
                  style: TextButton.styleFrom(
                    backgroundColor: brandNavy(context).withValues(alpha: 0.75),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0.0, 44.0),
                    padding: const EdgeInsets.symmetric(horizontal: 18.0),
                    shape: StadiumBorder(
                      side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.45)),
                    ),
                  ),
                  child: Text(
                    'Log in',
                    style: theme.bodyMedium.override(
                      font: GoogleFonts.inter(fontWeight: FontWeight.w500),
                      color: Colors.white,
                      letterSpacing: 0.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            if (events.length > 1)
              Positioned(
                left: 0.0,
                right: 0.0,
                bottom: 18.0,
                child: Semantics(
                  label: 'Event ${_current + 1} of ${events.length}',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < events.length; i++)
                        AnimatedContainer(
                          duration: motionDuration(context, AppMotion.normal),
                          curve: AppMotion.standard,
                          margin: const EdgeInsets.symmetric(horizontal: 3.0),
                          width: i == _current ? 24.0 : 8.0,
                          height: 8.0,
                          decoration: BoxDecoration(
                            color: i == _current
                                ? theme.primary
                                : Colors.white.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(4.0),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Photo in the upper part, fading into navy where the text is.
class _SlideBackground extends StatelessWidget {
  const _SlideBackground({
    required this.url,
    this.scroll,
    this.height = 390.0,
  });

  final String? url;

  /// Photo height below the status bar.
  final double height;
  final ScrollController? scroll;

  @override
  Widget build(BuildContext context) {
    final navy = brandNavy(context);
    final photoHeight = MediaQuery.paddingOf(context).top + height;
    Widget photo = EventPhoto(url: url, zoom: 1.3);
    final controller = scroll;
    if (controller != null && !reduceMotion(context)) {
      photo = AnimatedBuilder(
        animation: controller,
        builder: (context, child) {
          final offset = controller.hasClients ? controller.offset : 0.0;
          return Transform.translate(
            offset: Offset(0.0, offset.clamp(0.0, 700.0) * 0.35),
            child: child,
          );
        },
        child: photo,
      );
    }
    return Stack(
      children: [
        Positioned(
          left: 0.0,
          right: 0.0,
          top: 0.0,
          height: photoHeight,
          child: RepaintBoundary(child: photo),
        ),
        Positioned(
          left: 0.0,
          right: 0.0,
          top: 0.0,
          height: photoHeight + 1.0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  navy.withValues(alpha: 0.55),
                  navy.withValues(alpha: 0.0),
                  navy.withValues(alpha: 0.0),
                  navy,
                ],
                stops: const [0.0, 0.3, 0.5, 1.0],
              ),
            ),
          ),
        ),
        // Below the fade: solid, so a drifting photo never sits under text.
        Positioned(
          left: 0.0,
          right: 0.0,
          top: photoHeight,
          bottom: 0.0,
          child: ColoredBox(color: navy),
        ),
      ],
    );
  }
}

/// Name style of the banner.
TextStyle _bannerTitle(BuildContext context) =>
    FlutterFlowTheme.of(context).headlineLarge.override(
          font: GoogleFonts.interTight(
            fontWeight: FontWeight.w600,
            fontStyle: FontStyle.italic,
          ),
          color: Colors.white,
          fontSize: 33.0,
          letterSpacing: 0.0,
          fontWeight: FontWeight.w600,
          fontStyle: FontStyle.italic,
          lineHeight: 1.1,
        );

String _nameOf(EventsRow event) {
  final name = (event.eventName ?? '').trim();
  return name.isEmpty ? 'Event' : name;
}

class _EventSlide extends StatelessWidget {
  const _EventSlide({
    required this.event,
    required this.scroll,
    required this.onRegister,
    required this.onView,
    this.loginLabel,
    this.onLogin,
  });

  final EventsRow event;
  final ScrollController scroll;
  final String? loginLabel;
  final VoidCallback? onLogin;
  final Future<void> Function() onRegister;
  final Future<void> Function() onView;

  @override
  Widget build(BuildContext context) {
    final guest = onLogin != null;
    final open = !guest && eventRegistrationOpen(event);
    final sport = eventSportLabel(event.eventType);
    final dates = eventDateRange(event.eventStartDate, event.eventEndDate);
    final closes = eventDateRange(event.eventRegEndDate, null);
    final place = (event.raceEventLocation ?? '').trim();

    return Stack(
      children: [
        Positioned.fill(
          child: _SlideBackground(url: event.eventCoverImage, scroll: scroll),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kDriverHomeMaxWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 42.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: [
                      if (!guest)
                        EventPill(
                          label: eventStatusLabel(event),
                          tone: open
                              ? EventPillTone.positive
                              : EventPillTone.neutral,
                        ),
                      if (sport != null)
                        EventPill(label: sport, tone: EventPillTone.glass),
                    ],
                  ),
                  const SizedBox(height: 14.0),
                  Text(
                    _nameOf(event),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: _bannerTitle(context),
                  ),
                  const SizedBox(height: 14.0),
                  if (dates != null)
                    _SlideDetail(
                      icon: Icons.calendar_today_rounded,
                      text: dates,
                      note: open && closes != null
                          ? 'Registration closes $closes'
                          : null,
                    ),
                  if (dates != null && place.isNotEmpty)
                    const SizedBox(height: 12.0),
                  if (place.isNotEmpty)
                    _SlideDetail(icon: Icons.location_on_rounded, text: place),
                  const SizedBox(height: 18.0),
                  // Thumb-width buttons, not stretched across a wide window.
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440.0),
                    child: Row(
                      children: [
                        if (open) ...[
                          Expanded(
                            flex: 5,
                            child: EventButton(
                              text: 'Register Now',
                              kind: EventButtonKind.primary,
                              onPressed: onRegister,
                            ),
                          ),
                          const SizedBox(width: 10.0),
                        ],
                        Expanded(
                          flex: 4,
                          child: EventButton(
                            text: guest ? loginLabel ?? 'Log in' : 'View Event',
                            kind: guest
                                ? EventButtonKind.primary
                                : EventButtonKind.glass,
                            onPressed: guest ? () async => onLogin!() : onView,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SlideDetail extends StatelessWidget {
  const _SlideDetail({required this.icon, required this.text, this.note});

  final IconData icon;
  final String text;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Row(
      children: [
        Container(
          width: 38.0,
          height: 38.0,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: theme.primary, size: 18.0),
        ),
        const SizedBox(width: 12.0),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.bodyMedium.override(
                  font: GoogleFonts.inter(fontWeight: FontWeight.w500),
                  color: Colors.white,
                  fontSize: 15.0,
                  letterSpacing: 0.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (note != null)
                Text(
                  note!,
                  style: theme.bodySmall.override(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13.0,
                    letterSpacing: 0.0,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Banner when there is no current event.
class _NoEventsSlide extends StatelessWidget {
  const _NoEventsSlide({required this.needsCode});

  final bool needsCode;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
            child: _SlideBackground(url: null, height: 230.0)),
        Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 42.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  needsCode
                      ? 'Welcome to Race Central'
                      : 'No events open right now',
                  style: _bannerTitle(context),
                ),
                const SizedBox(height: 12.0),
                Text(
                  needsCode
                      ? 'Enter the event code from your organiser below to see their events.'
                      : 'New events will appear here as soon as organisers publish them. Pull down to refresh.',
                  style: FlutterFlowTheme.of(context).bodyMedium.override(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 15.0,
                        letterSpacing: 0.0,
                      ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Section title with a short line under it and a link on the right.
class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.linkLabel,
    required this.onLink,
  });

  final String title;
  final String subtitle;
  final String linkLabel;
  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.headlineSmall.override(
                    font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                    color: theme.tertiary,
                    fontSize: 22.0,
                    letterSpacing: 0.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodyMedium.override(
                    color: theme.secondaryText,
                    letterSpacing: 0.0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12.0),
          TextButton(
            onPressed: onLink,
            style: TextButton.styleFrom(
              backgroundColor: theme.tertiary.withValues(alpha: 0.10),
              foregroundColor: theme.tertiary,
              minimumSize: const Size(0.0, 44.0),
              padding: const EdgeInsets.fromLTRB(16.0, 0.0, 10.0, 0.0),
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  linkLabel,
                  style: theme.bodyMedium.override(
                    font: GoogleFonts.inter(fontWeight: FontWeight.w500),
                    color: theme.tertiary,
                    letterSpacing: 0.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 20.0),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Card of the sideways events row; opens the event details.
class EventRailCard extends StatelessWidget {
  const EventRailCard({super.key, required this.event, required this.onTap});

  final EventsRow event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final navy = brandNavy(context);
    final dates = eventDateRange(event.eventStartDate, event.eventEndDate);
    final open = eventRegistrationOpen(event);
    return SizedBox(
      width: 270.0,
      child: Material(
        color: navy,
        borderRadius: BorderRadius.circular(22.0),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            EventPhoto(url: event.eventCoverImage, zoom: 1.3),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    navy.withValues(alpha: 0.1),
                    navy.withValues(alpha: 0.95),
                  ],
                  stops: const [0.25, 0.8],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (dates != null)
                    EventPill(label: dates, tone: EventPillTone.neutral),
                  const Spacer(),
                  Text(
                    _nameOf(event),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.titleLarge.override(
                      font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                      color: Colors.white,
                      fontSize: 19.0,
                      letterSpacing: 0.0,
                      fontWeight: FontWeight.w600,
                      lineHeight: 1.15,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  Text(
                    eventStatusLabel(event),
                    style: theme.bodySmall.override(
                      font: GoogleFonts.inter(fontWeight: FontWeight.w500),
                      color: open
                          ? theme.primary
                          : Colors.white.withValues(alpha: 0.85),
                      fontSize: 13.0,
                      letterSpacing: 0.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  splashColor: theme.primary.withValues(alpha: 0.2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The Race Day shortcuts as tiles.
class RaceDayShortcutGrid extends StatelessWidget {
  const RaceDayShortcutGrid({super.key, required this.onOpen});

  final void Function(RaceDayShortcut shortcut) onOpen;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: ShortcutGrid(
          tiles: [
            for (final shortcut in RaceDayShortcut.values)
              ShortcutTile(
                icon: shortcut.icon,
                label: shortcut.label,
                onTap: () => onOpen(shortcut),
              ),
          ],
        ),
      );
}
