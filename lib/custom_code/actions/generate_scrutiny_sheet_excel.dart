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
// generateScrutinySheetExcel  —  VERSION x2
//
// Builds the same 2-page "PRE - Event Scrutiny Check Sheet" as the PDF action,
// as an Excel file (.xlsx) for ONE event registration: same layout, banner,
// signatures and data. Web: the file downloads. Android/iOS: the share sheet
// opens (Save to Files, Drive, Excel, WhatsApp ...).
//
// FlutterFlow settings for this action:
//   Action name : generateScrutinySheetExcel
//   Argument    : registrationId  (String, required)
//   Return type : Uploaded File (FFUploadedFile), nullable
//   Dependencies: image: ^4.2.0
//                 archive: ^3.6.1      (use ^4.0.0 if FlutterFlow reports a
//                                       version conflict with image)
//                 file_saver: ^0.2.14
//                 share_plus: ^13.3.1  (any version 11 or newer works)
//                 path_provider: ^2.1.0 (usually already in FlutterFlow)
//
// The .xlsx is written directly (no Excel library), so no licence is needed.
// -----------------------------------------------------------------------------

import 'dart:convert';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:archive/archive.dart' as arc;
import 'package:file_saver/file_saver.dart' as fs;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart' as pp;
import 'package:share_plus/share_plus.dart' as sp;

import '/flutter_flow/uploaded_file.dart';

Future<FFUploadedFile?> generateScrutinySheetExcel(
    String registrationId) async {
  debugPrint('Scrutiny Excel: running version x2');
  try {
    // ---------------------------------------------------------------- data --
    final reg = await _xlFetchOne('event_registrations', 'id', registrationId);
    if (reg == null) {
      debugPrint('generateScrutinySheetExcel: registration not found');
      return null;
    }

    final fetched = await Future.wait<Map<String, dynamic>?>([
      _xlFetchOne('events', 'event_uid', reg['event_id']),
      reg['kartScrutiny_id'] != null
          ? _xlFetchOne('kart_scrutiny_check', 'id', reg['kartScrutiny_id'])
          : _xlFetchOne(
              'kart_scrutiny_check', 'registration_id', registrationId),
      reg['driverScrutiny_id'] != null
          ? _xlFetchOne('driver_scrutiny', 'id', reg['driverScrutiny_id'])
          : _xlFetchOne('driver_scrutiny', 'registration_id', registrationId),
      _xlFetchOne('app_users', 'id', reg['driver_id']),
    ]);
    final event = fetched[0] ?? <String, dynamic>{};
    final kart = fetched[1] ?? <String, dynamic>{};
    final suit = fetched[2] ?? <String, dynamic>{};
    final driver = fetched[3] ?? <String, dynamic>{};

    // -------------------------------------------------------------- images --
    final images = await Future.wait<_XlPng?>([
      _xlLoadPng(_xs(event['eventBanner'])),
      _xlLoadPng(_xs(kart['scruitneerSign'])),
      _xlLoadPng(_xs(suit['driverSignature'])),
    ]);
    final banner = images[0];
    final vehicleScrutineerSign = images[1];
    final driverSign = images[2];

    // ------------------------------------------------------ derived values --
    String homologation = '';
    String makeModel = _xs(kart['chassis_make']);
    final m = RegExp(r'^\s*(\d{4,8})\s+(.+)$').firstMatch(makeModel);
    if (m != null) {
      homologation = m.group(1)!;
      makeModel = m.group(2)!.trim();
    }
    if (makeModel.isEmpty) makeModel = _xs(reg['vehicleModel']);

    final ballast = _xb(kart['ballast_available'])
        ? '${_xs(kart['ballast_weight'])} kgs'.trim()
        : '0 kgs';

    String cc = _xs(kart['exhaust_Rotax_No']);
    if (cc.isNotEmpty && RegExp(r'^[\d.]+$').hasMatch(cc)) cc = '$cc cc';

    const chkCols = [
      'chk_chassis',
      'chk_axle',
      'chk_wheels',
      'chk_steering',
      'chk_seat_fitment',
      'chk_bodyworks',
      'chk_bumper_front_fairing',
      'chk_exhaust',
      'chk_carburetor',
      'chk_battery',
      'chk_kill_switch',
      'chk_racing_nos',
      'chk_fuel_lines',
      'chk_transponder',
      'chk_chain_guard',
      'chk_ballast_fix',
      'chk_seat_mount',
      'chk_18',
      'chk_19',
      'chk_20',
      'chk_21',
      'chk_22',
    ];
    final vehiclePassed = _xb(kart['passed']);
    final ticks = List<bool>.generate(
        24, (i) => i < 22 && (vehiclePassed || _xb(kart[chkCols[i]])));

    final entryNo = _xs(reg['entry_number']);
    final category = _xs(reg['category']);
    final catPart =
        (RegExp(r'\(([^)]+)\)').firstMatch(category)?.group(1) ?? category)
            .trim()
            .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
            .replaceAll(RegExp(r'^_+|_+$'), '');
    final baseName =
        'COMP${entryNo.padLeft(2, '0')}_${catPart.isEmpty ? 'NA' : catPart}';
    final fileName = '$baseName.xlsx';

    // ------------------------------------------------------------- page 1 --
    final s = _XlSheet();
    s.put('A1:L1', _xBlank);
    s.put('A2:I2', _xEventTitle, text: _xs(event['event_name']));
    s.put('J2:K2', _xHdr, text: 'Round');
    s.put('L2', _xValC, text: _xs(event['round_number']));
    s.put('A3:E3', _xTitle, text: 'PRE - Event Scrutiny Check Sheet');
    s.put('F3:L3', _xValC, text: category);
    s.put('A4:L4', _xBlank);
    s.put('A5:G5', _xBig, text: 'Documentation');
    s.put('H5', _xBlank);
    s.put('I5:L5', _xLblC, text: '☑ OK        ☐ Pending');
    s.put('A6:L6', _xBlank);
    s.put('A7:C7', _xLbl, text: 'Competitor Name');
    s.put('D7:F7', _xVal, text: _xs(driver['name']));
    s.put('A8:C8', _xLbl, text: 'Blood Group');
    s.put('D8:F8', _xVal, text: _xs(driver['bloodGroup']));
    s.put('G7:J8', _xLblC, text: 'Competition Number');
    s.put('K7:L8', _xCompNo, text: entryNo);
    s.put('A9:L9', _xBlank);
    final pairs = [
      ['Make & Model', makeModel, 'Ballast', ballast],
      [
        'FMSCI Homologation No',
        homologation,
        'Minimum weight',
        _xs(kart['exhaust_org_seal'])
      ],
      [
        'Cubic Capacity',
        cc,
        'Turbo/Restrictor Seal No',
        _xs(kart['spare_engine_number'])
      ],
      [
        'Engine No',
        _xs(kart['main_engine_number']),
        'Engine Seal No',
        _xs(kart['main_engine_seal_number'])
      ],
      [
        'Chassis No',
        _xs(kart['chassis_number']),
        'Gearbox Seal No',
        _xs(kart['spare_engine_seal_number'])
      ],
    ];
    for (var i = 0; i < pairs.length; i++) {
      final r = 10 + i;
      s.put('A$r:C$r', _xLbl, text: pairs[i][0]);
      s.put('D$r:F$r', _xVal, text: pairs[i][1]);
      s.put('G$r:I$r', _xLbl, text: pairs[i][2]);
      s.put('J$r:L$r', _xVal, text: pairs[i][3]);
    }
    s.put('A15:L15', _xBlank);
    s.put('A16', _xSno, text: 'S.NO');
    s.put('G16', _xSno, text: 'S.NO');
    s.put('B16:D16', _xHdr, text: 'Asst Scrutineer checks');
    s.put('E16', _xHdr, text: 'OK');
    s.put('F16', _xHdr, text: 'Not OK');
    s.put('H16:J16', _xHdr, text: 'Chief Scrutineer checks');
    s.put('K16', _xHdr, text: 'OK');
    s.put('L16', _xHdr, text: 'Not OK');
    for (var i = 0; i < 12; i++) {
      final r = 17 + i;
      s.put('A$r', _xSno, text: '${i + 1}');
      s.put('B$r:D$r', _xItem, text: _xlLeftItems[i]);
      s.put('E$r', _xTick, text: ticks[i] ? '✓' : null);
      s.put('F$r', _xBlank);
      s.put('G$r', _xSno, text: '${i + 13}');
      s.put('H$r:J$r', _xItem, text: _xlRightItems[i]);
      s.put('K$r', _xTick, text: ticks[i + 12] ? '✓' : null);
      s.put('L$r', _xBlank);
    }
    s.put('A29:L29', _xBlank);
    s.put('A30:L30', _xLblC, text: 'Comments/Remarks');
    s.put('A31:L31', _xRemarks, text: _xs(kart['remarks']));
    s.put('A32:D32', _xBlank);
    s.put('E32:H32', _xBlank);
    s.put('I32:L32', _xSigName, text: _xs(kart['scrutinised_by']));
    s.put('A33:D33', _xLblC, text: 'Competitor Signature');
    s.put('E33:H33', _xLblC, text: 'Chief Scrutineer Signature');
    s.put('I33:L33', _xLblC, text: 'Scrutineer Signature');
    s.put('A34:L34', _xPto, text: 'PTO');

    // ------------------------------------------------------------- page 2 --
    s.put('A35:L35', _xBlank);
    s.put('A36:L36', _xBlank);
    s.put('A37:L37', _xTitle, text: 'Safety Gears & Safety Equipments');
    String? opt(dynamic v) => _xs(v).isEmpty ? null : _xs(v);
    final gear = <List<dynamic>>[
      [
        'Seat',
        _xs(kart['seatStandard']),
        _xs(kart['seatSerialNumber']),
        'Protective\nClothing',
        _xs(suit['overalls_standard']),
        _xs(suit['overalls_serial_number'])
      ],
      [
        'Seat Belt',
        _xs(kart['seatBeltStandard']),
        _xs(kart['exhaust_serial_Num']),
        'Under\ngarments',
        _xs(suit['undergarments_standard']),
        null
      ],
      [
        'Helmet',
        _xs(suit['helmet_standard']),
        _xs(suit['helmet_serial_number']),
        'Gloves',
        _xs(suit['gloves_standard']),
        opt(suit['gloves_serial_number'])
      ],
      [
        'FHR',
        _xs(suit['body_protection_standard']),
        _xs(suit['body_protection_serial_number']),
        'Shoe',
        _xs(suit['shoes_standard']),
        opt(suit['shoes_serial_number'])
      ],
      [
        'Balaclava',
        _xs(suit['balaclava_standard']),
        null,
        'Socks',
        _xs(suit['socks_standard']),
        null
      ],
    ];
    for (var i = 0; i < gear.length; i++) {
      final r = 38 + i;
      final g = gear[i];
      s.put('A$r:B$r', _xBig, text: g[0] as String);
      s.put('C$r:F$r', _xRich,
          rich: _xlGearRuns(g[1] as String, g[2] as String?));
      s.put('G$r:H$r', _xBig, text: g[3] as String);
      s.put('I$r:L$r', _xRich,
          rich: _xlGearRuns(g[4] as String, g[5] as String?));
    }
    s.put('A43:L43', _xBlank);
    s.put('A44:L44', _xLblC, text: 'Comments/Remarks');
    s.put('A45:L45', _xRemarks, text: _xs(suit['remarks']));
    s.put('A46:F46', _xValC, text: _xs(suit['scrutinised_by']));
    s.put('G46:L46', _xBlank);
    s.put('A47:F47', _xLblC, text: 'Scrutineer Signature');
    s.put('G47:L47', _xLblC, text: 'Competitor Signature');
    s.put('A48:F48', _xBlank);
    s.put('G48:L48', _xBlank);
    s.put('A49:F49', _xLblC, text: 'Chief Scrutineer Signature');
    s.put('G49:L49', _xLblC, text: 'Technical Delegate Signature');

    // ------------------------------------------------------------- images --
    final d = _XlDrawing();
    d.place(banner, 0, 11, 1, 0);
    d.place(banner, 0, 11, 35, 0);
    d.place(driverSign, 0, 3, 32, 0); // page 1 competitor
    d.place(vehicleScrutineerSign, 8, 11, 32, 14); // page 1 scrutineer
    d.place(driverSign, 6, 11, 46, 0); // page 2 competitor

    final bytes = _xlZip(s, d);

    // -------------------------------------------------------- save / share --
    if (kIsWeb) {
      await fs.FileSaver.instance.saveFile(
        name: baseName,
        bytes: bytes,
        ext: 'xlsx',
        mimeType: fs.MimeType.microsoftExcel,
      );
    } else {
      final dir = await pp.getTemporaryDirectory();
      final file = io.File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);
      await sp.SharePlus.instance.share(
        sp.ShareParams(
          files: [sp.XFile(file.path, name: fileName, mimeType: _xlMime)],
          fileNameOverrides: [fileName],
          subject: fileName,
          sharePositionOrigin: const Rect.fromLTWH(0, 0, 1, 1), // iPad
        ),
      );
    }

    return FFUploadedFile(name: fileName, bytes: bytes);
  } catch (e, st) {
    debugPrint('generateScrutinySheetExcel failed: $e\n$st');
    return null;
  }
}

// ============================================================== helpers =====

const _xlMime =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

const _xlLeftItems = [
  'Competition No sticker',
  'Competitor name sticker',
  'Advertisement sticker',
  'Emergency cut off sticker',
  'Rear view mirror',
  'Wind screen wash & wipe',
  'Starter',
  'Circuit breaker',
  'Towing Eye & Arrow marking',
  'Driver door openable IN & OUT',
  'Window glass safety film',
  'Wind screen lamination',
];

const _xlRightItems = [
  'Seat fixing',
  'Seat belt fixing & condition',
  'Rollcage construction',
  'Roll bar padding',
  'Fire extinguisher fixing & validity',
  'Ballast fixing',
  'Fuel hose & clips',
  'Battery fixing is it secure',
  'Fire wall & Bulk head',
  'Oil catch can',
  '',
  '',
];

// Cell style ids (index into cellXfs in _xlStyles).
const _xBlank = 1,
    _xLbl = 2,
    _xLblC = 3,
    _xHdr = 4,
    _xBig = 5,
    _xTitle = 6,
    _xEventTitle = 7,
    _xVal = 8,
    _xValC = 9,
    _xCompNo = 10,
    _xItem = 11,
    _xTick = 12,
    _xRemarks = 13,
    _xSigName = 14,
    _xPto = 15,
    _xRich = 16,
    _xSno = 17;

// Column widths (A..L) and row heights (1..49) copied from the template.
const _xlColWidths = [
  5.77734375,
  12.33203125,
  8.77734375,
  11.0,
  12.33203125,
  8.43,
  5.77734375,
  12.33203125,
  8.77734375,
  10.77734375,
  12.33203125,
  8.43,
];

double _xlRowHeight(int r) {
  const fixed = {
    1: 105.0,
    2: 31.95,
    3: 25.95,
    4: 3.0,
    5: 25.95,
    6: 3.0,
    7: 25.95,
    8: 25.95,
    9: 3.0,
    10: 25.05,
    11: 25.05,
    12: 25.05,
    13: 25.05,
    14: 25.05,
    15: 3.0,
    16: 25.95,
    29: 3.0,
    30: 24.0,
    31: 94.95,
    32: 52.05,
    33: 24.0,
    34: 24.0,
    35: 105.0,
    36: 4.95,
    37: 27.0,
    43: 4.95,
    44: 24.0,
    45: 184.95,
    46: 52.05,
    47: 24.0,
    48: 52.05,
    49: 24.0,
  };
  if (fixed.containsKey(r)) return fixed[r]!;
  if (r >= 17 && r <= 28) return 24.45;
  return 75.0; // rows 38..42
}

const _xlLetters = 'ABCDEFGHIJKL';

String _xs(dynamic v) => v == null ? '' : v.toString().trim();

bool _xb(dynamic v) => v == true || _xs(v).toLowerCase() == 'true';

String _xlEsc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

Future<Map<String, dynamic>?> _xlFetchOne(
    String table, String column, dynamic value) async {
  if (value == null || _xs(value).isEmpty) return null;
  final res = await SupaFlow.client
      .from(table)
      .select()
      .eq(column, value)
      .maybeSingle();
  return res == null ? null : Map<String, dynamic>.from(res);
}

class _XlPng {
  _XlPng(this.bytes, this.width, this.height);
  final Uint8List bytes;
  final int width;
  final int height;
}

Future<Uint8List> _xlDownload(String url) async {
  String directError = '';
  try {
    final r =
        await http.get(Uri.parse(url)).timeout(const Duration(seconds: 25));
    if (r.statusCode == 200 && r.bodyBytes.isNotEmpty) return r.bodyBytes;
    directError = 'HTTP ${r.statusCode}';
  } catch (e) {
    directError = e.toString();
  }
  // Fallback through the optional 'image-proxy' Supabase Edge Function.
  try {
    final res = await SupaFlow.client.functions
        .invoke('image-proxy', body: {'url': url});
    final data = res.data;
    if (data is Uint8List && data.isNotEmpty) return data;
    if (data is List<int> && data.isNotEmpty) return Uint8List.fromList(data);
    throw Exception('proxy returned ${data.runtimeType}');
  } catch (e) {
    throw Exception('direct: $directError | proxy: $e');
  }
}

/// Downloads an image and returns it as a plain RGB PNG on white.
Future<_XlPng?> _xlLoadPng(String url) async {
  if (url.isEmpty) return null;
  try {
    final bytes = await _xlDownload(url);
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      debugPrint('Scrutiny Excel image: cannot decode $url');
      return null;
    }
    final flat =
        img.Image(width: decoded.width, height: decoded.height, numChannels: 3);
    img.fill(flat, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(flat, decoded);
    return _XlPng(
        Uint8List.fromList(img.encodePng(flat)), decoded.width, decoded.height);
  } catch (e) {
    debugPrint('Scrutiny Excel image: load failed ($url): $e');
    return null;
  }
}

class _XlRun {
  const _XlRun(this.text, this.bold, this.blue, this.size, this.font);
  final String text;
  final bool bold;
  final bool blue;
  final int size;
  final String font;

  String xml() => '<r><rPr>${bold ? '<b/>' : ''}<sz val="$size"/>'
      '${blue ? '<color rgb="FF1F3A93"/>' : ''}<rFont val="$font"/></rPr>'
      '<t xml:space="preserve">${_xlEsc(text)}</t></r>';
}

List<_XlRun> _xlGearRuns(String standard, String? serial) => [
      const _XlRun('Standard: ', false, false, 10, 'Century Gothic'),
      _XlRun(standard, true, true, 10, 'Arial'),
      if (serial != null)
        const _XlRun('\n\nSerial No: ', false, false, 10, 'Century Gothic'),
      if (serial != null) _XlRun(serial, true, true, 10, 'Arial'),
    ];

class _XlCell {
  const _XlCell(this.style, this.content);
  final int style;
  final String? content;
}

class _XlSheet {
  final Map<String, _XlCell> cells = {};
  final List<String> merges = [];

  void put(String ref, int style, {String? text, List<_XlRun>? rich}) {
    final parts = ref.split(':');
    final a = parts[0];
    final b = parts.length > 1 ? parts[1] : parts[0];
    final c1 = _xlLetters.indexOf(a[0]), r1 = int.parse(a.substring(1));
    final c2 = _xlLetters.indexOf(b[0]), r2 = int.parse(b.substring(1));
    for (var r = r1; r <= r2; r++) {
      for (var c = c1; c <= c2; c++) {
        cells['$r:$c'] = _XlCell(style, null);
      }
    }
    String? content;
    if (rich != null) {
      content = rich.map((x) => x.xml()).join();
    } else if (text != null && text.isNotEmpty) {
      content = '<t xml:space="preserve">${_xlEsc(text)}</t>';
    }
    cells['$r1:$c1'] = _XlCell(style, content);
    if (parts.length > 1) merges.add(ref);
  }

  String sheetData() {
    final out = StringBuffer();
    for (var r = 1; r <= 49; r++) {
      out.write('<row r="$r" ht="${_xlRowHeight(r)}" customHeight="1">');
      for (var c = 0; c < 12; c++) {
        final cell = cells['$r:$c'] ?? const _XlCell(_xBlank, null);
        final ref = '${_xlLetters[c]}$r';
        if (cell.content == null) {
          out.write('<c r="$ref" s="${cell.style}"/>');
        } else {
          out.write('<c r="$ref" s="${cell.style}" t="inlineStr">'
              '<is>${cell.content}</is></c>');
        }
      }
      out.write('</row>');
    }
    return out.toString();
  }
}

class _XlAnchor {
  _XlAnchor(
      this.col, this.colOff, this.row, this.rowOff, this.cx, this.cy, this.rid);
  final int col, colOff, row, rowOff, cx, cy, rid;
}

/// Places images centred inside a box of merged cells (one row high).
class _XlDrawing {
  final List<_XlPng> media = [];
  final List<_XlAnchor> anchors = [];

  static int _colPx(double w) =>
      (((256 * w + (128 / 7).floor()) / 256) * 7).floor();

  void place(_XlPng? png, int c1, int c2, int row, double reserveBottom) {
    if (png == null) return;
    if (!media.contains(png)) media.add(png);
    final rid = media.indexOf(png) + 1;
    final cpx = _xlColWidths.map(_colPx).toList();
    final boxW = cpx.sublist(c1, c2 + 1).fold<int>(0, (a, b) => a + b);
    final boxH = _xlRowHeight(row) * 96 / 72;
    final availW = boxW - 10;
    final availH = boxH - 8 - reserveBottom;
    final scaleW = availW / png.width;
    final scaleH = availH / png.height;
    final scale = scaleW < scaleH ? scaleW : scaleH;
    final w = png.width * scale;
    final h = png.height * scale;
    var x = cpx.sublist(0, c1).fold<int>(0, (a, b) => a + b) + (boxW - w) / 2;
    final y = 4 + (availH - h) / 2;
    var col = 0;
    while (col < 11 && x >= cpx[col]) {
      x -= cpx[col];
      col++;
    }
    const emu = 9525;
    anchors.add(_XlAnchor(col, (x * emu).round(), row - 1, (y * emu).round(),
        (w * emu).round(), (h * emu).round(), rid));
  }

  String xml() {
    final out = StringBuffer(
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<xdr:wsDr xmlns:xdr="http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing" '
        'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">');
    for (var i = 0; i < anchors.length; i++) {
      final a = anchors[i];
      out.write('<xdr:oneCellAnchor><xdr:from><xdr:col>${a.col}</xdr:col>'
          '<xdr:colOff>${a.colOff}</xdr:colOff><xdr:row>${a.row}</xdr:row>'
          '<xdr:rowOff>${a.rowOff}</xdr:rowOff></xdr:from>'
          '<xdr:ext cx="${a.cx}" cy="${a.cy}"/>'
          '<xdr:pic><xdr:nvPicPr><xdr:cNvPr id="${i + 2}" name="Picture ${i + 1}"/>'
          '<xdr:cNvPicPr><a:picLocks noChangeAspect="1"/></xdr:cNvPicPr></xdr:nvPicPr>'
          '<xdr:blipFill><a:blip r:embed="rId${a.rid}"/><a:stretch><a:fillRect/></a:stretch></xdr:blipFill>'
          '<xdr:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="${a.cx}" cy="${a.cy}"/></a:xfrm>'
          '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></xdr:spPr></xdr:pic>'
          '<xdr:clientData/></xdr:oneCellAnchor>');
    }
    out.write('</xdr:wsDr>');
    return out.toString();
  }

  String rels() {
    final out = StringBuffer(
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">');
    for (var i = 0; i < media.length; i++) {
      out.write('<Relationship Id="rId${i + 1}" '
          'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" '
          'Target="../media/image${i + 1}.png"/>');
    }
    out.write('</Relationships>');
    return out.toString();
  }
}

Uint8List _xlZip(_XlSheet s, _XlDrawing d) {
  final hasImages = d.anchors.isNotEmpty;
  final cols = StringBuffer();
  for (var i = 0; i < _xlColWidths.length; i++) {
    cols.write('<col min="${i + 1}" max="${i + 1}" '
        'width="${_xlColWidths[i]}" customWidth="1"/>');
  }
  final merges = s.merges.map((m) => '<mergeCell ref="$m"/>').join();

  final sheet = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
      '<sheetPr><pageSetUpPr fitToPage="1"/></sheetPr><dimension ref="A1:L49"/>'
      '<sheetViews><sheetView showGridLines="0" workbookViewId="0"/></sheetViews>'
      '<sheetFormatPr defaultRowHeight="15"/>'
      '<cols>$cols</cols><sheetData>${s.sheetData()}</sheetData>'
      '<mergeCells count="${s.merges.length}">$merges</mergeCells>'
      '<printOptions horizontalCentered="1"/>'
      '<pageMargins left="0.2" right="0.2" top="0.2" bottom="0.2" header="0" footer="0"/>'
      '<pageSetup paperSize="9" orientation="portrait" fitToWidth="1" fitToHeight="2"/>'
      '<rowBreaks count="1" manualBreakCount="1"><brk id="34" max="16383" man="1"/></rowBreaks>'
      '${hasImages ? '<drawing r:id="rId1"/>' : ''}</worksheet>';

  final contentTypes = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Default Extension="png" ContentType="image/png"/>'
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
      '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
      '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
      '${hasImages ? '<Override PartName="/xl/drawings/drawing1.xml" ContentType="application/vnd.openxmlformats-officedocument.drawing+xml"/>' : ''}'
      '</Types>';

  const rootRels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
      '</Relationships>';

  const workbook = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
      '<sheets><sheet name="Scrutiny" sheetId="1" r:id="rId1"/></sheets>'
      '<definedNames><definedName name="_xlnm.Print_Area" localSheetId="0">'
      "'Scrutiny'!\$A\$1:\$L\$49</definedName></definedNames>"
      '</workbook>';

  const workbookRels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
      '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
      '</Relationships>';

  const sheetRels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/drawing" Target="../drawings/drawing1.xml"/>'
      '</Relationships>';

  final archive = arc.Archive();
  void addText(String name, String text) {
    final data = utf8.encode(text);
    archive.addFile(arc.ArchiveFile(name, data.length, data));
  }

  addText('[Content_Types].xml', contentTypes);
  addText('_rels/.rels', rootRels);
  addText('xl/workbook.xml', workbook);
  addText('xl/_rels/workbook.xml.rels', workbookRels);
  addText('xl/styles.xml', _xlStyles);
  addText('xl/worksheets/sheet1.xml', sheet);
  if (hasImages) {
    addText('xl/worksheets/_rels/sheet1.xml.rels', sheetRels);
    addText('xl/drawings/drawing1.xml', d.xml());
    addText('xl/drawings/_rels/drawing1.xml.rels', d.rels());
    for (var i = 0; i < d.media.length; i++) {
      final png = d.media[i].bytes;
      archive.addFile(
          arc.ArchiveFile('xl/media/image${i + 1}.png', png.length, png));
    }
  }
  final zipped = arc.ZipEncoder().encode(archive);
  return Uint8List.fromList(zipped!);
}

const _xlStyles = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
    '<fonts count="13">'
    '<font><sz val="11"/><name val="Calibri"/></font>'
    '<font><sz val="12"/><name val="Century Gothic"/></font>'
    '<font><b/><sz val="12"/><name val="Century Gothic"/></font>'
    '<font><sz val="14"/><name val="Century Gothic"/></font>'
    '<font><b/><sz val="14"/><name val="Century Gothic"/></font>'
    '<font><b/><sz val="8"/><name val="Century Gothic"/></font>'
    '<font><b/><sz val="10"/><color rgb="FF1F3A93"/><name val="Arial"/></font>'
    '<font><b/><sz val="14"/><color rgb="FF1F3A93"/><name val="Arial"/></font>'
    '<font><sz val="10"/><name val="Century Gothic"/></font>'
    '<font><b/><sz val="12"/><color rgb="FF1F3A93"/><name val="Arial"/></font>'
    '<font><b/><sz val="8"/><color rgb="FF1F3A93"/><name val="Arial"/></font>'
    '<font><sz val="9"/><name val="Century Gothic"/></font>'
    '<font><b/><sz val="10"/><name val="Century Gothic"/></font>'
    '</fonts>'
    '<fills count="2"><fill><patternFill patternType="none"/></fill>'
    '<fill><patternFill patternType="gray125"/></fill></fills>'
    '<borders count="2"><border><left/><right/><top/><bottom/><diagonal/></border>'
    '<border><left style="thin"><color auto="1"/></left><right style="thin"><color auto="1"/></right>'
    '<top style="thin"><color auto="1"/></top><bottom style="thin"><color auto="1"/></bottom>'
    '<diagonal/></border></borders>'
    '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
    '<cellXfs count="18">'
    // 0 default
    '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
    // 1 blank bordered
    '<xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyBorder="1"/>'
    // 2 label left
    '<xf numFmtId="0" fontId="1" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center" wrapText="1"/></xf>'
    // 3 label centre
    '<xf numFmtId="0" fontId="1" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf>'
    // 4 header bold
    '<xf numFmtId="0" fontId="2" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf>'
    // 5 big label
    '<xf numFmtId="0" fontId="3" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf>'
    // 6 title
    '<xf numFmtId="0" fontId="4" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf>'
    // 7 event title
    '<xf numFmtId="0" fontId="5" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf>'
    // 8 value left
    '<xf numFmtId="0" fontId="6" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center" wrapText="1"/></xf>'
    // 9 value centre
    '<xf numFmtId="0" fontId="6" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf>'
    // 10 competition number
    '<xf numFmtId="0" fontId="7" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>'
    // 11 checklist item
    '<xf numFmtId="0" fontId="8" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>'
    // 12 tick
    '<xf numFmtId="0" fontId="9" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>'
    // 13 remarks
    '<xf numFmtId="0" fontId="6" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="top" wrapText="1"/></xf>'
    // 14 signature name
    '<xf numFmtId="0" fontId="10" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="bottom"/></xf>'
    // 15 PTO
    '<xf numFmtId="0" fontId="11" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="right" vertical="center"/></xf>'
    // 16 gear rich text
    '<xf numFmtId="0" fontId="8" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center" wrapText="1"/></xf>'
    // 17 S.NO
    '<xf numFmtId="0" fontId="12" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>'
    '</cellXfs>'
    '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
    '</styleSheet>';
// Set your action name, define your arguments and return parameter,
// and then add the boilerplate code using the `</>` button on the right!
