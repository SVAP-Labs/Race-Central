/// What the printable scrutiny sheet shows per vehicle type, shared by the PDF
/// and the Excel actions so they can't drift (SC2, user 2026-12-03).
///
/// Templates: "4W Racing LGB 1300 & LGB F4 Scrutiny Check Sheet 2026 (AK)"
/// for every `f4` category, any organiser; "4W Racing Touring Cars Scrutiny
/// Check Sheet 2026 (AK)" for `touring` and Levitas Cup (`onemake_4w`), any
/// organiser. Two-wheeler, karting and categories without a type also print
/// the Touring sheet until their own templates arrive.
///
/// The category name is printed next to the title (no boxes) and the check
/// items are ticked only when the scrutiny is OK (`passed`) (user 2026-12-03).
/// Each item also names the `kart_scrutiny_check` column its form item writes.
library;

enum ScrutinySheetLayout { touring, f4 }

/// `event_categories.category_type` → sheet layout.
ScrutinySheetLayout scrutinySheetLayoutFor(String? categoryType) =>
    (categoryType ?? '').trim().toLowerCase() == 'f4'
        ? ScrutinySheetLayout.f4
        : ScrutinySheetLayout.touring;

class ScrutinyCheckItem {
  const ScrutinyCheckItem(this.label, this.column);

  /// Text printed on the sheet (template wording).
  final String label;

  /// `kart_scrutiny_check` column the form writes for this item.
  final String column;
}

class ScrutinySheetSpec {
  const ScrutinySheetSpec({
    required this.thirdRightLabel,
    required this.left,
    required this.right,
    required this.scrutineerSignatureInMiddle,
  });

  /// Right label of the 3rd detail row; its value is `spare_engine_number`
  /// (Touring: turbo seal; F4: ECU number).
  final String thirdRightLabel;

  /// Check-list rows, "Asst Scrutineer checks" (left) and "Chief Scrutineer
  /// checks" (right); null = empty numbered row of the template.
  final List<ScrutinyCheckItem?> left;
  final List<ScrutinyCheckItem?> right;

  /// Page 1 signature row: F4 = Competitor | Scrutineer | Chief Scrutineer;
  /// Touring = Competitor | Chief Scrutineer | Scrutineer.
  final bool scrutineerSignatureInMiddle;

  int get checkRows => left.length;

  /// S.NO of the first right-hand item (numbering continues from the left).
  int get rightStartNumber => left.whereType<ScrutinyCheckItem>().length + 1;
}

const _touring = ScrutinySheetSpec(
  thirdRightLabel: 'Turbo/Restrictor Seal No',
  scrutineerSignatureInMiddle: false,
  left: [
    ScrutinyCheckItem('Competition No sticker', 'chk_racing_nos'),
    ScrutinyCheckItem('Competitor name sticker', 'chk_axle'),
    ScrutinyCheckItem('Advertisement sticker', 'chk_steering'),
    ScrutinyCheckItem('Emergency cut off sticker', 'chk_wheels'),
    ScrutinyCheckItem('Rear view mirror', 'chk_chassis'),
    ScrutinyCheckItem('Wind screen wash & wipe', 'chk_transponder'),
    ScrutinyCheckItem('Starter', 'chk_exhaust'),
    ScrutinyCheckItem('Circuit breaker', 'chk_kill_switch'),
    ScrutinyCheckItem('Towing Eye & Arrow marking', 'chk_19'),
    ScrutinyCheckItem('Driver door openable IN & OUT', 'chk_20'),
    ScrutinyCheckItem('Window glass safety film', 'chk_carburetor'),
    ScrutinyCheckItem('Wind screen lamination', 'chk_18'),
  ],
  right: [
    ScrutinyCheckItem('Seat fixing', 'chk_seat_fitment'),
    ScrutinyCheckItem('Seat belt fixing & condition', 'chk_seat_mount'),
    ScrutinyCheckItem('Rollcage construction', 'chk_bodyworks'),
    ScrutinyCheckItem('Roll bar padding', 'chk_bumper_front_fairing'),
    ScrutinyCheckItem('Fire extinguisher fixing & validity', 'chk_22'),
    ScrutinyCheckItem('Ballast fixing', 'chk_ballast_fix'),
    ScrutinyCheckItem('Fuel hose & clips', 'chk_fuel_lines'),
    ScrutinyCheckItem('Battery fixing is it secure', 'chk_battery'),
    ScrutinyCheckItem('Fire wall & Bulk head', 'chk_21'),
    ScrutinyCheckItem('Oil catch can', 'chk_chain_guard'),
    null,
    null,
  ],
);

const _f4 = ScrutinySheetSpec(
  thirdRightLabel: 'ECU Number',
  scrutineerSignatureInMiddle: true,
  left: [
    ScrutinyCheckItem('Rear view mirrors', 'chk_chassis'),
    ScrutinyCheckItem('Competition No sticker', 'chk_racing_nos'),
    ScrutinyCheckItem('Competitor name sticker', 'chk_axle'),
    ScrutinyCheckItem('Emergency cut off sticker', 'chk_wheels'),
    ScrutinyCheckItem('Advertisement sticker', 'chk_steering'),
    ScrutinyCheckItem('Fuel hose and hose clips', 'chk_fuel_lines'),
    ScrutinyCheckItem('Battery fixing is it secure', 'chk_battery'),
    ScrutinyCheckItem('Oil catch can', 'chk_chain_guard'),
    null,
    null,
  ],
  right: [
    ScrutinyCheckItem('Seat fixing', 'chk_seat_fitment'),
    ScrutinyCheckItem('Seat belt fixing & condition', 'chk_seat_mount'),
    ScrutinyCheckItem('Ballast fixing', 'chk_ballast_fix'),
    ScrutinyCheckItem('Roll bar construction', 'chk_bodyworks'),
    ScrutinyCheckItem('Driver helmet (2" clearance)', 'chk_bumper_front_fairing'),
    ScrutinyCheckItem('Starter', 'chk_exhaust'),
    ScrutinyCheckItem('Brake/Rain light', 'chk_carburetor'),
    ScrutinyCheckItem('Circuit breaker', 'chk_kill_switch'),
    null,
    null,
  ],
);

ScrutinySheetSpec scrutinySheetSpec(ScrutinySheetLayout layout) =>
    layout == ScrutinySheetLayout.f4 ? _f4 : _touring;

/// `chassis_make` "422006 Honda City Gen-5" / "TDF41701 Toyoto Etios Liva" →
/// (FMSCI homologation no, make & model). No leading code → ('', value).
(String, String) splitHomologation(String chassisMake) {
  final m = RegExp(r'^\s*([A-Z]{0,4}\d{4,8})\s+(.+)$').firstMatch(chassisMake);
  if (m == null) return ('', chassisMake.trim());
  return (m.group(1)!, m.group(2)!.trim());
}

/// OK ticks: every item when the scrutiny is OK (`passed`), none otherwise.
/// Empty rows (null) never ticked.
List<bool> scrutinySheetTicks(
  List<ScrutinyCheckItem?> items, {
  required bool passed,
}) =>
    [for (final item in items) item != null && passed];
