import '/backend/supabase/driver_entries.dart';
import '/backend/supabase/supabase.dart';
import '/components/app_message.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import '/pages/user_pages/event_details/event_details_widget.dart';
import '/pages/user_pages/event_registration_guard.dart';
import '/pages/user_pages/iame_pages/iame_event_registration/iame_event_registration_widget.dart';
import '/pages/user_pages/jk_pages/j_k_registration_component/j_k_registration_component_widget.dart';
import '/pages/user_pages/meco_pages/event_registration_component/event_registration_component_widget.dart';
import 'package:flutter/material.dart';
import 'package:webviewx_plus/webviewx_plus.dart';

/// What the buttons on the driver's Home and Events pages do. One place, so
/// both pages open the same sheets and entry forms with the same data.

Future<void> _showEventSheet(BuildContext context, Widget child) =>
    showModalBottomSheet<void>(
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: false,
      context: context,
      builder: (context) => WebViewAware(
        child: GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: Padding(
            padding: MediaQuery.viewInsetsOf(context),
            child: child,
          ),
        ),
      ),
    );

/// False (and a message) when the organiser hasn't finished the event set-up.
bool _checkEventReady(BuildContext context, EventsRow event) {
  if (eventReadyForRegistration(event)) {
    return true;
  }
  showAppMessage(context, kEventNotReadyMessage, type: AppMessageType.info);
  return false;
}

/// Opens the event details sheet.
Future<void> openEventDetails(BuildContext context, EventsRow event) async {
  if (!_checkEventReady(context, event)) {
    return;
  }
  await _showEventSheet(
    context,
    ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: EventDetailsWidget(
        pEventUD: event.eventUid,
        pChmpshipID: event.eventChampionship,
        eventpColour: event.eventPColour,
        eventpText: event.eventPText,
      ),
    ),
  );
}

/// Opens the Register sheet of the event's championship family.
Future<void> openEventRegistration(
    BuildContext context, EventsRow event) async {
  if (!_checkEventReady(context, event)) {
    return;
  }
  FFAppState().userChoosenEvent = event.eventUid ?? '';
  switch (event.eventType) {
    case 'Karting_IAME':
      await _showEventSheet(
        context,
        IameEventRegistrationWidget(
          pEventUD: event.eventUid,
          pChmpshipID: event.eventChampionship,
          pBanner: event.eventBanner,
          pLateFeeDate: event.evenLateFeeDate,
          eventpColour: event.eventPColour,
          eventpText: event.eventPText,
          eventPayQR: event.paymentQR,
        ),
      );
    case 'Karting':
      await _showEventSheet(
        context,
        EventRegistrationComponentWidget(
          pEventUD: event.eventUid,
          pChmpshipID: event.eventChampionship,
          pBanner: event.eventBanner,
          pLateFeeDate: event.evenLateFeeDate,
          eventpColour: event.eventPColour,
          eventpText: event.eventPText,
          eventNote: valueOrDefault<String>(event.eventNotes, '-'),
          enableNote: event.noteEnable,
        ),
      );
    case 'Racing':
      await _showEventSheet(
        context,
        JKRegistrationComponentWidget(
          pEventUD: event.eventUid,
          pChmpshipID: event.eventChampionship,
          pBanner: event.eventBanner,
          pLateFeeDate: event.evenLateFeeDate,
          eventpColour: event.eventPColour,
          eventpText: event.eventPText,
        ),
      );
    default:
      // No entry form for this event type: say so instead of doing nothing.
      showAppMessage(context, kEntryFormUnknownMessage,
          type: AppMessageType.info);
  }
}

/// Route name and query parameters of the entry form for a registration, or
/// null when the event type has no form (never fall back to MECO, M14).
/// [readOnly]: a submitted entry is only viewed (used by the JK form; the
/// other forms lock themselves from the entry's status).
({String route, Map<String, String> params})? entryFormRoute(
  EventRegistrationsRow registration,
  EventsRow event, {
  required bool readOnly,
}) {
  final common = <String, String?>{
    'eventID': serializeParam(registration.eventId, ParamType.String),
    'driverID': serializeParam(registration.driverId, ParamType.String),
    'category': serializeParam(registration.category, ParamType.String),
    'banner': serializeParam(event.eventBanner, ParamType.String),
    'eventpColour': serializeParam(event.eventPColour, ParamType.String),
    'eventpText': serializeParam(event.eventPText, ParamType.String),
  };
  final lateFeeDate = serializeParam(event.evenLateFeeDate, ParamType.DateTime);
  return switch (event.eventType) {
    'Karting_IAME' => (
        route: IameRegistrationWidget.routeName,
        params: {
          ...common,
          'lateFeeDate': lateFeeDate,
          'paymentQR': serializeParam(event.paymentQR, ParamType.String),
        }.withoutNulls,
      ),
    'Racing' => (
        route: JKRegistrationWidget.routeName,
        params: {
          ...common,
          'enableNote': serializeParam(false, ParamType.bool),
          'isReadOnly': serializeParam(readOnly, ParamType.bool),
        }.withoutNulls,
      ),
    'Karting' => (
        route: MecoRegistrationWidget.routeName,
        params: {
          ...common,
          'lateFeeDate': lateFeeDate,
          'eventNote': serializeParam(event.eventNotes, ParamType.String),
          'enableNote': serializeParam(event.noteEnable, ParamType.bool),
        }.withoutNulls,
      ),
    _ => null,
  };
}

/// Opens the entry form of a registration ("Continue" / "View registration").
void openEntryForm(
  BuildContext context,
  EventRegistrationsRow registration,
  EventsRow event, {
  required bool readOnly,
}) {
  final form = entryFormRoute(registration, event, readOnly: readOnly);
  if (form == null) {
    showAppMessage(context, kEntryFormUnknownMessage,
        type: AppMessageType.info);
    return;
  }
  context.pushNamed(form.route, queryParameters: form.params);
}

/// Opens Race Day for an approved entry's event.
void openRaceDay(BuildContext context, EventsRow event) {
  FFAppState().userChoosenEvent = event.eventUid ?? '';
  context.goNamed(
    UserHomePageWidget.routeName,
    queryParameters: {
      'eventUID':
          serializeParam(FFAppState().userChoosenEvent, ParamType.String),
    }.withoutNulls,
  );
}

/// The Race Day pages reachable straight from Home.
enum RaceDayShortcut {
  schedule('Schedule', Icons.schedule_rounded),
  entryList('Entry List', Icons.format_list_numbered_rounded),
  results('Results', Icons.emoji_events_outlined),
  regulations('Regulations', Icons.menu_book_rounded),
  noticeBoard('Notice Board', Icons.campaign_outlined),
  trackInfo('Track Info', Icons.route_rounded);

  const RaceDayShortcut(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Opens [shortcut] for the entry, with the same parameters as Race Day.
void openRaceDayShortcut(
  BuildContext context,
  RaceDayShortcut shortcut,
  DriverEntry entry,
) {
  final event = entry.event;
  if (event == null) {
    return;
  }
  String? text(String? value) => serializeParam(value, ParamType.String);
  final (route, params) = switch (shortcut) {
    RaceDayShortcut.schedule => (
        SchedulePageWidget.routeName,
        {'eventName': text(event.eventName), 'eventID': text(event.eventUid)},
      ),
    RaceDayShortcut.entryList => (
        OfEntryListPageWidget.routeName,
        {
          'eventID': text(event.eventUid),
          'eventName': text(event.eventName),
          'category': text(entry.registration.category),
        },
      ),
    RaceDayShortcut.results => (
        RaceResultsWidget.routeName,
        {'eventID': text(event.eventUid)},
      ),
    RaceDayShortcut.regulations => (
        RegulationsPageWidget.routeName,
        {'championshipId': text(event.eventChampionship)},
      ),
    RaceDayShortcut.noticeBoard => (
        NoticeBoardPageWidget.routeName,
        {'eventId': text(event.eventUid), 'eventName': text(event.eventName)},
      ),
    RaceDayShortcut.trackInfo => (
        TrackdetailsWidget.routeName,
        {'trackID': text(event.trackDetails)},
      ),
  };
  if (shortcut == RaceDayShortcut.schedule) {
    FFAppState().userChoosenEvent = event.eventUid ?? '';
  }
  context.pushNamed(route, queryParameters: params.withoutNulls);
}
