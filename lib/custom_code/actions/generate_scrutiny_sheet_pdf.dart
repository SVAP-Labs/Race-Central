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

// -----------------------------------------------------------------------------
// generateScrutinySheetPdf  —  VERSION v8
//
// Builds the 2-page "PRE - Event Scrutiny Check Sheet" for ONE
// event registration: the F4 template for `f4` categories, else the Touring
// template (see scrutiny_sheet_spec.dart). For ONE
// event registration, opens it in the PDF viewer / print preview, and returns
// the file so it can also be uploaded or shared afterwards.
//
// FlutterFlow settings for this action:
//   Action name : generateScrutinySheetPdf
//   Argument    : registrationId  (String, required)
//   Return type : Uploaded File (FFUploadedFile), nullable
//   Dependencies: pdf: ^3.11.1
//                 printing: ^5.13.4
//                 image: ^4.2.0
//
// Returns null if the registration is not found or something fails
// (the reason is printed to the debug console).
// -----------------------------------------------------------------------------

import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '/custom_code/scrutiny_sheet_spec.dart';
import '/flutter_flow/uploaded_file.dart';

Future<FFUploadedFile?> generateScrutinySheetPdf(String registrationId) async {
  debugPrint('Scrutiny PDF: running version v8');
  try {
    // ---------------------------------------------------------------- data --
    final reg = await _scrFetchOne('event_registrations', 'id', registrationId);
    if (reg == null) {
      debugPrint('generateScrutinySheetPdf: registration not found');
      return null;
    }

    final fetched = await Future.wait<Map<String, dynamic>?>([
      _scrFetchOne('events', 'event_uid', reg['event_id']),
      reg['kartScrutiny_id'] != null
          ? _scrFetchOne('kart_scrutiny_check', 'id', reg['kartScrutiny_id'])
          : _scrFetchOne(
              'kart_scrutiny_check', 'registration_id', registrationId),
      reg['driverScrutiny_id'] != null
          ? _scrFetchOne('driver_scrutiny', 'id', reg['driverScrutiny_id'])
          : _scrFetchOne('driver_scrutiny', 'registration_id', registrationId),
      _scrFetchOne('app_users', 'id', reg['driver_id']),
      _scrCategoryRow(reg['event_id'], reg['category']),
    ]);
    final event = fetched[0] ?? <String, dynamic>{};
    final kart = fetched[1] ?? <String, dynamic>{};
    final suit = fetched[2] ?? <String, dynamic>{};
    final driver = fetched[3] ?? <String, dynamic>{};
    final layout =
        scrutinySheetLayoutFor(_s((fetched[4] ?? const {})['category_type']));
    final spec = scrutinySheetSpec(layout);

    // -------------------------------------------------------------- images --
    debugPrint(
        'Scrutiny PDF: driverSignature = ${_s(suit['driverSignature'])}');
    final images = await Future.wait<_ScrImg>([
      _scrLoadImage(_s(event['eventBanner'])),
      _scrLoadImage(_s(kart['scruitneerSign'])),
      _scrLoadImage(_s(suit['driverSignature'])),
    ]);
    final banner = images[0].image;
    final vehicleScrutineerSign = images[1];
    final driverSign = images[2];

    // --------------------------------------------------------------- fonts --
    late pw.Font baseFont;
    late pw.Font boldFont;
    try {
      baseFont = await PdfGoogleFonts.robotoRegular();
      boldFont = await PdfGoogleFonts.robotoBold();
    } catch (_) {
      baseFont = pw.Font.helvetica();
      boldFont = pw.Font.helveticaBold();
    }

    // ------------------------------------------------------ derived values --
    // chassis_make looks like "422006 Honda City Gen-5":
    // leading code = FMSCI homologation no, rest = make & model.
    var (homologation, makeModel) = splitHomologation(_s(kart['chassis_make']));
    if (makeModel.isEmpty) makeModel = _s(reg['vehicleModel']);

    final ballast = _b(kart['ballast_available'])
        ? '${_s(kart['ballast_weight'])} kgs'.trim()
        : '0 kgs';

    String cc = _s(kart['exhaust_Rotax_No']);
    if (cc.isNotEmpty && RegExp(r'^[\d.]+$').hasMatch(cc)) cc = '$cc cc';

    // Scrutiny OK (passed) -> every item ticked OK; otherwise none.
    final vehiclePassed = _b(kart['passed']);
    final leftTicks =
        scrutinySheetTicks(spec.left, passed: vehiclePassed);
    final rightTicks =
        scrutinySheetTicks(spec.right, passed: vehiclePassed);

    final vehicleRemarks = _s(kart['remarks']);
    final gearRemarks = _s(suit['remarks']);

    final entryNo = _s(reg['entry_number']);
    // File name: COMP##_Category  e.g. COMP05_IJTC.pdf, COMP02_F1300_Novice_Cup.pdf
    // Category = short code in brackets if present, else the full category.
    final category = _s(reg['category']);
    final catPart =
        (RegExp(r'\(([^)]+)\)').firstMatch(category)?.group(1) ?? category)
            .trim()
            .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
            .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName =
        'COMP${entryNo.padLeft(2, '0')}_${catPart.isEmpty ? 'NA' : catPart}.pdf';

    // ------------------------------------------------------------- build ---
    final d = _ScrSheet();
    final doc = pw.Document(title: fileName, author: 'Race Control');
    final theme = pw.ThemeData.withFont(base: baseFont, bold: boldFont);
    const margin = pw.EdgeInsets.fromLTRB(24, 24, 24, 20);

    // PAGE 1 — vehicle scrutiny
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: margin,
      theme: theme,
      build: (ctx) => d.frame([
        d.bannerRow(banner),
        d.row(28, [
          d.cell(
              d.span(0, 8),
              28,
              d.lbl(_s(event['event_name']),
                  bold: true, size: 7.5, maxLines: 3),
              align: pw.Alignment.center),
          d.cell(d.span(9, 10), 28, d.lbl('Round', bold: true),
              align: pw.Alignment.center),
          d.cell(d.span(11, 11), 28, d.val(_s(event['round_number'])),
              align: pw.Alignment.center),
        ]),
        d.row(20, [
          d.cell(d.span(0, 4), 20,
              d.lbl('PRE - Event Scrutiny Check Sheet', bold: true, size: 10),
              align: pw.Alignment.center),
          d.cell(d.span(5, 11), 20, d.val(category),
              align: pw.Alignment.center),
        ]),
        d.spacer(),
        d.row(20, [
          d.cell(d.span(0, 7), 20, d.lbl('Documentation', size: 10),
              align: pw.Alignment.center),
          d.cell(
              d.span(8, 11),
              20,
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
                d.box(true),
                pw.SizedBox(width: 3),
                d.lbl('OK'),
                pw.SizedBox(width: 24),
                d.box(false),
                pw.SizedBox(width: 3),
                d.lbl('Pending'),
              ])),
        ]),
        d.spacer(),
        pw.Row(children: [
          pw.Expanded(
            flex: d.span(0, 5),
            child: pw.Column(children: [
              d.row(20, [
                d.cell(d.span(0, 2), 20, d.lbl('Competitor Name')),
                d.cell(d.span(3, 5), 20, d.val(_s(driver['name']))),
              ]),
              d.row(20, [
                d.cell(d.span(0, 2), 20, d.lbl('Blood Group')),
                d.cell(d.span(3, 5), 20, d.val(_s(driver['bloodGroup']))),
              ]),
            ]),
          ),
          d.cell(d.span(6, 9), 40, d.lbl('Competition Number'),
              align: pw.Alignment.center),
          d.cell(d.span(10, 11), 40, d.val(entryNo, size: 12),
              align: pw.Alignment.center),
        ]),
        d.spacer(),
        d.pairRow('Make & Model', makeModel, 'Ballast', ballast),
        d.pairRow('FMSCI Homologation No', homologation, 'Minimum weight',
            _s(kart['exhaust_org_seal'])),
        // Turbo/Restrictor seal (Touring) or ECU number (F4):
        // spare_engine_number.
        d.pairRow('Cubic Capacity', cc, spec.thirdRightLabel,
            _s(kart['spare_engine_number'])),
        d.pairRow('Engine No', _s(kart['main_engine_number']), 'Engine Seal No',
            _s(kart['main_engine_seal_number'])),
        d.pairRow('Chassis No', _s(kart['chassis_number']), 'Gearbox Seal No',
            _s(kart['spare_engine_seal_number'])),
        d.spacer(),
        d.checkHeader(),
        for (var i = 0; i < spec.checkRows; i++)
          d.checkRow(
              i + 1,
              spec.left[i]?.label ?? '',
              leftTicks[i],
              i + spec.rightStartNumber,
              spec.right[i]?.label ?? '',
              rightTicks[i]),
        d.row(18, [
          d.cell(d.total, 18, d.lbl('Comments/Remarks'),
              align: pw.Alignment.center),
        ]),
        d.row(60, [
          d.cell(d.total, 60, d.val(vehicleRemarks, maxLines: 4),
              align: pw.Alignment.topLeft),
        ]),
        // Touring: Competitor | Chief Scrutineer | Scrutineer;
        // F4: Competitor | Scrutineer | Chief Scrutineer.
        d.row(48, [
          d.cell(d.span(0, 3), 48,
              d.signature(driverSign.image, null, error: driverSign.error),
              align: pw.Alignment.center),
          for (final scrutineer in spec.scrutineerSignatureInMiddle
              ? [true, false]
              : [false, true])
            d.cell(
                scrutineer ? d.span(4, 7) : d.span(8, 11),
                48,
                scrutineer
                    ? d.signature(vehicleScrutineerSign.image,
                        _s(kart['scrutinised_by']),
                        error: vehicleScrutineerSign.error)
                    : pw.SizedBox(), // Chief Scrutineer: blank
                align: pw.Alignment.center),
        ]),
        d.row(18, [
          d.cell(d.span(0, 3), 18, d.lbl('Competitor Signature'),
              align: pw.Alignment.center),
          d.cell(
              d.span(4, 7),
              18,
              d.lbl(spec.scrutineerSignatureInMiddle
                  ? 'Scrutineer Signature'
                  : 'Chief Scrutineer Signature'),
              align: pw.Alignment.center),
          d.cell(
              d.span(8, 11),
              18,
              d.lbl(spec.scrutineerSignatureInMiddle
                  ? 'Chief Scrutineer Signature'
                  : 'Scrutineer Signature'),
              align: pw.Alignment.center),
        ]),
        d.row(16, [
          d.cell(d.total, 16, d.lbl('PTO', size: 8),
              align: pw.Alignment.centerRight),
        ]),
      ]),
    ));

    // PAGE 2 — safety gear (seat & seat belt come from kart_scrutiny_check)
    final seatBeltSerial =
        _s(kart['exhaust_serial_Num']); // seat belt serial no
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: margin,
      theme: theme,
      build: (ctx) => d.frame([
        d.bannerRow(banner),
        d.spacer(),
        d.row(22, [
          d.cell(d.total, 22,
              d.lbl('Safety Gears & Safety Equipments', bold: true, size: 10),
              align: pw.Alignment.center),
        ]),
        d.gearRow(
            'Seat',
            _s(kart['seatStandard']),
            _s(kart['seatSerialNumber']),
            'Protective\nClothing',
            _s(suit['overalls_standard']),
            _s(suit['overalls_serial_number'])),
        d.gearRow('Seat Belt', _s(kart['seatBeltStandard']), seatBeltSerial,
            'Under\ngarments', _s(suit['undergarments_standard']), null),
        d.gearRow(
            'Helmet',
            _s(suit['helmet_standard']),
            _s(suit['helmet_serial_number']),
            'Gloves',
            _s(suit['gloves_standard']),
            _nullIfEmpty(suit['gloves_serial_number'])),
        d.gearRow(
            'FHR',
            _s(suit['body_protection_standard']),
            _s(suit['body_protection_serial_number']),
            'Shoe',
            _s(suit['shoes_standard']),
            _nullIfEmpty(suit['shoes_serial_number'])),
        d.gearRow('Balaclava', _s(suit['balaclava_standard']), null, 'Socks',
            _s(suit['socks_standard']), null),
        d.spacer(),
        d.row(18, [
          d.cell(d.total, 18, d.lbl('Comments/Remarks'),
              align: pw.Alignment.center),
        ]),
        d.row(120, [
          d.cell(d.total, 120, d.val(gearRemarks, maxLines: 8),
              align: pw.Alignment.topLeft),
        ]),
        d.row(48, [
          d.cell(
              d.span(0, 5), 48, d.signature(null, _s(suit['scrutinised_by'])),
              align: pw.Alignment.center),
          d.cell(d.span(6, 11), 48,
              d.signature(driverSign.image, null, error: driverSign.error),
              align: pw.Alignment.center),
        ]),
        d.row(18, [
          d.cell(d.span(0, 5), 18, d.lbl('Scrutineer Signature'),
              align: pw.Alignment.center),
          d.cell(d.span(6, 11), 18, d.lbl('Competitor Signature'),
              align: pw.Alignment.center),
        ]),
        d.row(48, [
          d.cell(d.span(0, 5), 48, pw.SizedBox()), // Chief Scrutineer: blank
          d.cell(d.span(6, 11), 48, pw.SizedBox()), // Technical Delegate: blank
        ]),
        d.row(18, [
          d.cell(d.span(0, 5), 18, d.lbl('Chief Scrutineer Signature'),
              align: pw.Alignment.center),
          d.cell(d.span(6, 11), 18, d.lbl('Technical Delegate Signature'),
              align: pw.Alignment.center),
        ]),
      ]),
    ));

    final Uint8List bytes = await doc.save();

    // Open in the PDF viewer / print preview (Android, iOS and Web).
    await Printing.layoutPdf(onLayout: (_) async => bytes, name: fileName);

    return FFUploadedFile(name: fileName, bytes: bytes);
  } catch (e, st) {
    debugPrint('generateScrutinySheetPdf failed: $e\n$st');
    return null;
  }
}

// ============================================================== helpers =====

String _s(dynamic v) => v == null ? '' : v.toString().trim();

/// The registration's `event_categories` row (for `category_type`).
Future<Map<String, dynamic>?> _scrCategoryRow(
    dynamic eventId, dynamic category) async {
  if (_s(eventId).isEmpty || _s(category).isEmpty) return null;
  final rows = await SupaFlow.client
      .from('event_categories')
      .select('category_type')
      .eq('event_id', eventId)
      .eq('category_name', category)
      .limit(1);
  return rows.isEmpty ? null : Map<String, dynamic>.from(rows.first);
}

String? _nullIfEmpty(dynamic v) => _s(v).isEmpty ? null : _s(v);

bool _b(dynamic v) => v == true || _s(v).toLowerCase() == 'true';

Future<Map<String, dynamic>?> _scrFetchOne(
    String table, String column, dynamic value) async {
  if (value == null || _s(value).isEmpty) return null;
  final res = await SupaFlow.client
      .from(table)
      .select()
      .eq(column, value)
      .maybeSingle();
  return res == null ? null : Map<String, dynamic>.from(res);
}

/// Set to false once signatures show correctly: when true, a failed image
/// prints the reason (in small red text) inside its signature box.
const bool _scrShowImageErrors = false;

class _ScrImg {
  const _ScrImg(this.image, this.error);
  final pw.ImageProvider? image;
  final String? error;
}

/// Supabase Edge Function used as a fallback when the browser blocks a
/// direct download (CORS). Deploy supabase/functions/image-proxy/index.ts.
const String _scrProxyFunction = 'image-proxy';

Future<Uint8List> _scrDownload(String url) async {
  String directError = '';
  try {
    final r =
        await http.get(Uri.parse(url)).timeout(const Duration(seconds: 25));
    if (r.statusCode == 200 && r.bodyBytes.isNotEmpty) return r.bodyBytes;
    directError = 'HTTP ${r.statusCode}';
  } catch (e) {
    directError = e.toString();
  }
  debugPrint('Scrutiny PDF image: direct download failed ($directError), '
      'trying $_scrProxyFunction for $url');
  // Fallback: fetch through the Supabase Edge Function (no CORS needed).
  try {
    final res = await SupaFlow.client.functions
        .invoke(_scrProxyFunction, body: {'url': url});
    final data = res.data;
    if (data is Uint8List && data.isNotEmpty) return data;
    if (data is List<int> && data.isNotEmpty) return Uint8List.fromList(data);
    throw Exception('proxy returned ${data.runtimeType}');
  } catch (e) {
    throw Exception('direct: $directError | proxy: $e');
  }
}

Future<_ScrImg> _scrLoadImage(String url) async {
  if (url.isEmpty) return const _ScrImg(null, 'no image URL saved in database');
  try {
    final bytes = await _scrDownload(url);
    // Decode the bytes ourselves and re-encode as a plain RGB PNG on white,
    // which the PDF library always accepts.
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      debugPrint('Scrutiny PDF image: cannot decode $url');
      return _ScrImg(null, 'cannot decode ${bytes.length} bytes');
    }
    final flat =
        img.Image(width: decoded.width, height: decoded.height, numChannels: 3);
    img.fill(flat, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(flat, decoded);
    return _ScrImg(
        pw.MemoryImage(Uint8List.fromList(img.encodePng(flat))), null);
  } catch (e) {
    debugPrint('Scrutiny PDF image: load failed ($url): $e');
    final msg = e.toString();
    return _ScrImg(
        null, 'load failed: ${msg.length > 160 ? msg.substring(0, 160) : msg}');
  }
}

/// Grid builder that mirrors the Excel template's 12 columns (A..L).
class _ScrSheet {
  // Column widths from the Excel template (x10), A..L.
  static const _cols = [58, 123, 88, 110, 123, 84, 58, 123, 88, 108, 123, 84];
  static final _line = pw.BorderSide(width: 0.7, color: PdfColors.black);
  static final _blue = PdfColor.fromHex('#1F3A93');

  int get total => _cols.reduce((a, b) => a + b);

  /// Combined flex of columns [from..to] (0 = A, 11 = L).
  int span(int from, int to) =>
      _cols.sublist(from, to + 1).reduce((a, b) => a + b);

  pw.Widget frame(List<pw.Widget> rows) => pw.Container(
        decoration:
            pw.BoxDecoration(border: pw.Border(top: _line, left: _line)),
        child: pw.Column(mainAxisSize: pw.MainAxisSize.min, children: rows),
      );

  pw.Widget row(double h, List<pw.Widget> cells) =>
      pw.SizedBox(height: h, child: pw.Row(children: cells));

  pw.Widget cell(int flex, double h, pw.Widget child,
          {pw.Alignment align = pw.Alignment.centerLeft}) =>
      pw.Expanded(
        flex: flex,
        child: pw.Container(
          height: h,
          alignment: align,
          padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2),
          decoration:
              pw.BoxDecoration(border: pw.Border(right: _line, bottom: _line)),
          child: child,
        ),
      );

  pw.Widget spacer() => row(4, [cell(total, 4, pw.SizedBox())]);

  pw.Widget lbl(String text,
          {bool bold = false, double size = 9, int maxLines = 2}) =>
      pw.Text(text,
          maxLines: maxLines,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
              fontSize: size,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal));

  pw.Widget val(String text, {double size = 9, int maxLines = 2}) =>
      pw.Text(text,
          maxLines: maxLines,
          style: pw.TextStyle(
              fontSize: size, fontWeight: pw.FontWeight.bold, color: _blue));

  pw.Widget bannerRow(pw.ImageProvider? banner) => row(75, [
        cell(
            total,
            75,
            banner == null
                ? pw.SizedBox()
                : pw.Image(banner, fit: pw.BoxFit.contain, height: 70),
            align: pw.Alignment.center),
      ]);

  pw.Widget tick({double size = 9}) => pw.SvgImage(
      width: size,
      height: size,
      svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
          '<path d="M4 12.5 L9.5 18 L20 6" fill="none" stroke="#1F3A93" '
          'stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>'
          '</svg>');

  pw.Widget box(bool checked) => pw.SvgImage(
      width: 10,
      height: 10,
      svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
          '<rect x="2" y="2" width="20" height="20" fill="none" '
          'stroke="#000000" stroke-width="2"/>'
          '${checked ? '<path d="M6 12.5 L10 16.5 L18 7.5" fill="none" '
              'stroke="#1F3A93" stroke-width="3" stroke-linecap="round" '
              'stroke-linejoin="round"/>' : ''}'
          '</svg>');

  pw.Widget pairRow(String l1, String v1, String l2, String v2) => row(20, [
        cell(span(0, 2), 20, lbl(l1)),
        cell(span(3, 5), 20, val(v1)),
        cell(span(6, 8), 20, lbl(l2)),
        cell(span(9, 11), 20, val(v2)),
      ]);

  pw.Widget checkHeader() => row(20, [
        cell(span(0, 0), 20, lbl('S.NO', bold: true),
            align: pw.Alignment.center),
        cell(span(1, 3), 20, lbl('Asst Scrutineer checks', bold: true),
            align: pw.Alignment.center),
        cell(span(4, 4), 20, lbl('OK', bold: true), align: pw.Alignment.center),
        cell(span(5, 5), 20, lbl('Not OK', bold: true),
            align: pw.Alignment.center),
        cell(span(6, 6), 20, lbl('S.NO', bold: true),
            align: pw.Alignment.center),
        cell(span(7, 9), 20, lbl('Chief Scrutineer checks', bold: true),
            align: pw.Alignment.center),
        cell(span(10, 10), 20, lbl('OK', bold: true),
            align: pw.Alignment.center),
        cell(span(11, 11), 20, lbl('Not OK', bold: true),
            align: pw.Alignment.center),
      ]);

  pw.Widget checkRow(
          int n1, String t1, bool ok1, int n2, String t2, bool ok2) =>
      row(20, [
        cell(span(0, 0), 20, lbl('$n1', bold: true),
            align: pw.Alignment.center),
        cell(span(1, 3), 20,
            pw.Text(t1, maxLines: 1, style: const pw.TextStyle(fontSize: 8.5))),
        cell(span(4, 4), 20, ok1 ? tick() : pw.SizedBox(),
            align: pw.Alignment.center),
        cell(span(5, 5), 20, pw.SizedBox()),
        cell(span(6, 6), 20, lbl('$n2', bold: true),
            align: pw.Alignment.center),
        cell(span(7, 9), 20,
            pw.Text(t2, maxLines: 1, style: const pw.TextStyle(fontSize: 8.5))),
        cell(span(10, 10), 20, ok2 ? tick() : pw.SizedBox(),
            align: pw.Alignment.center),
        cell(span(11, 11), 20, pw.SizedBox()),
      ]);

  pw.Widget _labelled(String label, String value) => pw.RichText(
        text: pw.TextSpan(children: [
          pw.TextSpan(text: label, style: const pw.TextStyle(fontSize: 8.5)),
          pw.TextSpan(
              text: value,
              style: pw.TextStyle(
                  fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: _blue)),
        ]),
      );

  /// serial == null -> no "Serial No" line (template shows Standard only).
  pw.Widget _gearValue(String standard, String? serial) => pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _labelled('Standard: ', standard),
          if (serial != null) pw.SizedBox(height: 10),
          if (serial != null) _labelled('Serial No: ', serial),
        ],
      );

  pw.Widget gearRow(String l1, String std1, String? ser1, String l2,
          String std2, String? ser2) =>
      row(62, [
        cell(span(0, 1), 62, lbl(l1, size: 10), align: pw.Alignment.center),
        cell(span(2, 5), 62, _gearValue(std1, ser1)),
        cell(span(6, 7), 62, lbl(l2, size: 10), align: pw.Alignment.center),
        cell(span(8, 11), 62, _gearValue(std2, ser2)),
      ]);

  pw.Widget signature(pw.ImageProvider? picture, String? name,
          {String? error}) =>
      pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          if (picture != null)
            pw.Image(picture,
                height: (name == null || name.isEmpty) ? 40 : 30,
                fit: pw.BoxFit.contain),
          if (picture == null && error != null && _scrShowImageErrors)
            pw.Text('Signature: $error',
                maxLines: 3,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 6, color: PdfColors.red)),
          if (name != null && name.isNotEmpty) val(name, size: 8, maxLines: 1),
        ],
      );
}
// Set your action name, define your arguments and return parameter,
// and then add the boilerplate code using the `</>` button on the right!
