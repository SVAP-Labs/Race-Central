// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/backend/schema/enums/enums.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Prints ONLY the races whose ids are in `selectedRaceIds` (ticked in the
// RaceSelector widget). If nothing is ticked, nothing is printed — so an
// accidental tap never prints the whole event.
//
// `logoImagePath` is optional (FlutterFlow "ImagePath" argument): a bundled
// asset path or an http(s) URL. Pass null to skip the logo.
//
// Returns true when the sheet was made and handed to the share/print dialog,
// false when there was nothing to print (no race ticked, or none of the ticked
// races found for the event). Errors are thrown to the caller (SH2/WS2).
Future<bool> generateWeighmentSheet(
  String eventId,
  String? logoImagePath,
  List<String>? selectedRaceIds,
) async {
  final raceIds = (selectedRaceIds ?? [])
      .map((id) => id.trim())
      .where((id) => id.isNotEmpty)
      .toSet()
      .toList();
  if (raceIds.isEmpty) return false; // nothing ticked → print nothing

  final supabase = Supabase.instance.client;

  // 1. Event
  final eventRow = await supabase
      .from('events')
      .select('event_name')
      .eq('event_uid', eventId)
      .maybeSingle();
  final String eventName = (eventRow?['event_name'] ?? 'Event').toString();

  // 2. Categories (for name + display order)
  final categories = await supabase
      .from('event_categories')
      .select('id, category_name, category_order')
      .eq('event_id', eventId);
  final Map<String, String> categoryNameById = {
    for (final c in categories)
      c['id'].toString(): (c['category_name'] ?? '').toString()
  };
  final Map<String, int> categoryOrderById = {
    for (final c in categories)
      c['id'].toString(): ((c['category_order'] ?? 0) as num).toInt()
  };

  // 3. Races — ONLY the selected ones. One page each.
  final races = await supabase
      .from('event_races')
      .select('id, race_name, category_id, category, race_order')
      .eq('event_id', eventId)
      .inFilter('id', raceIds);
  if (races.isEmpty) return false;

  final raceList = List<dynamic>.from(races)
    ..sort((a, b) {
      final ca = categoryOrderById[a['category_id']?.toString()] ?? 0;
      final cb = categoryOrderById[b['category_id']?.toString()] ?? 0;
      if (ca != cb) return ca.compareTo(cb);
      // Same category order → keep categories together by name.
      final na = _categoryNameFor(a, categoryNameById);
      final nb = _categoryNameFor(b, categoryNameById);
      if (na != nb) return na.compareTo(nb);
      final ra = ((a['race_order'] ?? 0) as num).toInt();
      final rb = ((b['race_order'] ?? 0) as num).toInt();
      if (ra != rb) return ra.compareTo(rb);
      // race_order ties (e.g. Race 1/2/3 all = 90) → sort by name.
      return (a['race_name'] ?? '')
          .toString()
          .compareTo((b['race_name'] ?? '').toString());
    });

  // 4. Registrations — APPROVED only.
  final registrations = await supabase
      .from('event_registrations')
      .select('driver_id, category, entry_number')
      .eq('event_id', eventId)
      .eq('status', 'approved');

  // 5. Driver names
  final driverIds = registrations
      .map((r) => r['driver_id'])
      .where((id) => id != null)
      .toSet()
      .toList();
  final Map<String, String> driverNames = {};
  if (driverIds.isNotEmpty) {
    final users = await supabase
        .from('app_users')
        .select('id, name')
        .inFilter('id', driverIds);
    for (final u in users) {
      driverNames[u['id'].toString()] = (u['name'] ?? '').toString();
    }
  }

  // Group approved entries by their category text.
  final Map<String, List<dynamic>> byCategory = {};
  for (final r in registrations) {
    final key = _norm((r['category'] ?? 'NA').toString());
    byCategory.putIfAbsent(key, () => []).add(r);
  }

  // Load the logo once (if provided) and reuse it on every page.
  pw.MemoryImage? logoImage;
  if (logoImagePath != null && logoImagePath.trim().isNotEmpty) {
    final path = logoImagePath.trim();
    try {
      if (path.startsWith('http://') || path.startsWith('https://')) {
        final response = await http.get(Uri.parse(path));
        if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
          logoImage = pw.MemoryImage(response.bodyBytes);
        }
      } else {
        final data = await rootBundle.load(path);
        logoImage = pw.MemoryImage(data.buffer.asUint8List());
      }
    } catch (_) {
      logoImage = null;
    }
  }

  // Build PDF — one page per SELECTED race.
  final doc = pw.Document();

  for (final race in raceList) {
    final categoryName = _categoryNameFor(race, categoryNameById);
    final raceName = (race['race_name'] ?? '').toString();
    final entries = List<dynamic>.from(byCategory[_norm(categoryName)] ?? [])
      ..sort((a, b) =>
          _entryNo(a['entry_number']).compareTo(_entryNo(b['entry_number'])));

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 28),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              if (logoImage != null) ...[
                pw.Center(child: pw.Image(logoImage, height: 36)),
                pw.SizedBox(height: 4),
              ],
              pw.Center(
                child: pw.Text(eventName,
                    style: pw.TextStyle(
                        fontSize: 12, fontWeight: pw.FontWeight.bold)),
              ),
              pw.SizedBox(height: 2),
              pw.Center(
                child: pw.Text('Category: $categoryName',
                    style: pw.TextStyle(
                        fontSize: 12, fontWeight: pw.FontWeight.bold)),
              ),
              pw.SizedBox(height: 2),
              pw.Center(
                child: pw.Text(raceName,
                    style: pw.TextStyle(
                        fontSize: 11, fontWeight: pw.FontWeight.bold)),
              ),
              pw.SizedBox(height: 6),
              pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Text('Minimum Weight: ',
                        style: pw.TextStyle(
                            fontSize: 11, fontWeight: pw.FontWeight.bold)),
                  ),
                  pw.Text('Date & Time: ______________',
                      style: const pw.TextStyle(fontSize: 11)),
                ],
              ),
              pw.SizedBox(height: 6),
              _buildTable(
                entries,
                driverNames,
                extraReserve: logoImage != null ? 42 : 0,
              ),
              pw.Spacer(),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  _signatureBlock('Chief Scrutineer',
                      align: pw.CrossAxisAlignment.start),
                  _signatureBlock('Technical Delegate',
                      align: pw.CrossAxisAlignment.end),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  final bytes = await doc.save();
  final safeName = eventName.trim().replaceAll(RegExp(r'[^\w\-]+'), '_');

  await Printing.sharePdf(
    bytes: bytes,
    filename: '${safeName}_weighment_sheet.pdf',
  );
  return true;
}

String _norm(String s) => s.trim().toLowerCase();

// Category name from event_categories, falling back to the race's own
// `category` text column.
String _categoryNameFor(dynamic race, Map<String, String> nameById) =>
    nameById[race['category_id']?.toString()] ??
    (race['category'] ?? '').toString();

// Works whether entry_number is stored as a number or as text.
int _entryNo(dynamic v) {
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString().trim() ?? '') ?? (1 << 30);
}

// Entry table: S.No | Comp No | Name | Meas Weight (kgs) | Signature
pw.Widget _buildTable(
  List<dynamic> entries,
  Map<String, String> driverNames, {
  double extraReserve = 0,
}) {
  const headers = ['S.No', 'Comp No', 'Name', 'Meas Weight (kgs)', 'Signature'];
  const columnWidths = {
    0: pw.FixedColumnWidth(33),
    1: pw.FixedColumnWidth(77),
    2: pw.FlexColumnWidth(3),
    3: pw.FixedColumnWidth(100),
    4: pw.FlexColumnWidth(2),
  };

  final int rowCount = entries.length;

  final double available = 842 - 56 - 110 - extraReserve;
  double rowHeight = available / (rowCount + 1);
  if (rowHeight > 22) rowHeight = 22;
  if (rowHeight < 12) rowHeight = 12;
  final double fontSize = rowHeight <= 14 ? 8 : 10;
  final double compFontSize = fontSize + 4;

  final rows = <pw.TableRow>[
    pw.TableRow(
      decoration: const pw.BoxDecoration(color: PdfColors.grey300),
      children: headers
          .map((h) => pw.Container(
                height: rowHeight,
                alignment: pw.Alignment.center,
                padding: const pw.EdgeInsets.symmetric(horizontal: 4),
                child: pw.Text(h,
                    style: pw.TextStyle(
                        fontSize: fontSize, fontWeight: pw.FontWeight.bold)),
              ))
          .toList(),
    ),
  ];

  for (var i = 0; i < rowCount; i++) {
    final e = entries[i];
    final compNo = (e['entry_number'] ?? '').toString();
    final name = driverNames[e['driver_id']?.toString()] ?? '';
    rows.add(
      pw.TableRow(
        children: [
          _cell('${i + 1}', rowHeight, fontSize),
          _cell(compNo, rowHeight, compFontSize,
              align: pw.Alignment.center, bold: true),
          _cell(name, rowHeight, fontSize),
          _cell('', rowHeight, fontSize),
          _cell('', rowHeight, fontSize),
        ],
      ),
    );
  }

  return pw.Table(
    border: pw.TableBorder.all(width: 0.5, color: PdfColors.grey600),
    columnWidths: columnWidths,
    children: rows,
  );
}

pw.Widget _cell(
  String text,
  double height,
  double fontSize, {
  pw.Alignment align = pw.Alignment.centerLeft,
  bool bold = false,
}) =>
    pw.Container(
      height: height,
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      alignment: align,
      child: pw.Text(text,
          style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
    );

pw.Widget _signatureBlock(String label,
        {pw.CrossAxisAlignment align = pw.CrossAxisAlignment.start}) =>
    pw.Column(
      crossAxisAlignment: align,
      children: [
        pw.Container(width: 160, height: 1, color: PdfColors.black),
        pw.SizedBox(height: 3),
        pw.Text(label,
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
      ],
    );
// Set your action name, define your arguments and return parameter,
// and then add the boilerplate code using the `</>` button on the right!
