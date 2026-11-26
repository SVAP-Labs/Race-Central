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

Future<String> checkDuplicateGearSerials(
  String registrationId,
  String? helmet,
  String? overalls,
  String? gloves,
  String? shoes,
  String? bodyProtection,
  bool isScrutineer,
) async {
  try {
    final response = await SupaFlow.client.rpc(
      'check_duplicate_gear_serials',
      params: {
        'p_registration_id': registrationId,
        'p_helmet': helmet,
        'p_overalls': overalls,
        'p_gloves': gloves,
        'p_shoes': shoes,
        'p_body_protection': bodyProtection,
      },
    );

    final rows = (response as List?) ?? [];
    if (rows.isEmpty) return '';

    if (!isScrutineer) {
      final items = rows.map((r) => r['my_item'] as String).toSet().join(', ');
      return 'The serial number for $items is already registered by another '
          'competitor at this event.\n\nPlease check the number on your gear. '
          'If it is correct, contact the scrutineer.';
    }

    final lines = rows.map((r) {
      final entry = r['other_entry_number'] != null
          ? 'Entry #${r['other_entry_number']}'
          : 'another entry';
      return '• ${r['my_item']} "${r['my_serial']}" matches '
          '"${r['other_serial']}" of $entry (${r['other_category']})';
    }).join('\n');

    return 'These serial numbers are already used by another driver at this event:\n\n$lines';
  } catch (e) {
    return '';
  }
}
// Set your action name, define your arguments and return parameter,
// and then add the boilerplate code using the `</>` button on the right!
