// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/backend/schema/enums/enums.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:supabase_flutter/supabase_flutter.dart';

// Shows every race of an event as checkboxes, grouped by category.
// - Tap a race to tick / untick it.
// - Tap the checkbox next to a category to tick / untick all its races.
// - "Select all" / "Clear" at the top.
// Every change calls `onSelectionChanged` with the ticked race ids, so the
// page can keep them in state and pass them to generateWeighmentSheet.
class RaceSelector extends StatefulWidget {
  const RaceSelector({
    super.key,
    this.width,
    this.height,
    required this.eventId,
    required this.onSelectionChanged,
  });

  final double? width;
  final double? height;
  final String eventId;
  final Future Function(List<String> selectedRaceIds) onSelectionChanged;

  @override
  State<RaceSelector> createState() => _RaceSelectorState();
}

class _RaceGroup {
  _RaceGroup(this.name, this.order);
  final String name;
  final int order;
  final List<Map<String, dynamic>> races = [];

  List<String> get ids => races.map((r) => r['id'].toString()).toList();
}

class _RaceSelectorState extends State<RaceSelector> {
  bool _loading = true;
  String? _error;
  List<_RaceGroup> _groups = [];
  final Set<String> _selected = {};

  int get _total => _groups.fold(0, (sum, g) => sum + g.races.length);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant RaceSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.eventId != widget.eventId) {
      _selected.clear();
      _emit();
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final supabase = Supabase.instance.client;

      final cats = await supabase
          .from('event_categories')
          .select('id, category_name, category_order')
          .eq('event_id', widget.eventId);
      final Map<String, String> nameById = {
        for (final c in cats)
          c['id'].toString(): (c['category_name'] ?? '').toString()
      };
      final Map<String, int> orderById = {
        for (final c in cats)
          c['id'].toString(): ((c['category_order'] ?? 0) as num).toInt()
      };

      final races = await supabase
          .from('event_races')
          .select('id, race_name, race_order, category_id, category')
          .eq('event_id', widget.eventId);

      final Map<String, _RaceGroup> byKey = {};
      for (final r in races) {
        final catId = r['category_id']?.toString() ?? '';
        var name = nameById[catId] ?? (r['category'] ?? '').toString().trim();
        if (name.isEmpty) name = 'Uncategorised';
        final key = catId.isNotEmpty ? catId : name;
        byKey
            .putIfAbsent(key, () => _RaceGroup(name, orderById[catId] ?? 0))
            .races
            .add(Map<String, dynamic>.from(r));
      }

      final groups = byKey.values.toList()
        ..sort((a, b) {
          if (a.order != b.order) return a.order.compareTo(b.order);
          return a.name.compareTo(b.name);
        });
      for (final g in groups) {
        g.races.sort((a, b) {
          final ra = ((a['race_order'] ?? 0) as num).toInt();
          final rb = ((b['race_order'] ?? 0) as num).toInt();
          if (ra != rb) return ra.compareTo(rb);
          return (a['race_name'] ?? '')
              .toString()
              .compareTo((b['race_name'] ?? '').toString());
        });
      }

      if (!mounted) return;
      setState(() {
        _groups = groups;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load races: $e';
        _loading = false;
      });
    }
  }

  void _emit() {
    widget.onSelectionChanged(_selected.toList());
  }

  void _toggleRace(String id) {
    setState(() {
      if (!_selected.remove(id)) _selected.add(id);
    });
    _emit();
  }

  void _toggleGroup(_RaceGroup g) {
    final ids = g.ids;
    final allSelected = ids.every(_selected.contains);
    setState(() {
      if (allSelected) {
        _selected.removeAll(ids);
      } else {
        _selected.addAll(ids);
      }
    });
    _emit();
  }

  void _selectAll(bool select) {
    setState(() {
      _selected.clear();
      if (select) {
        for (final g in _groups) {
          _selected.addAll(g.ids);
        }
      }
    });
    _emit();
  }

  bool? _groupValue(_RaceGroup g) {
    final ids = g.ids;
    final count = ids.where(_selected.contains).length;
    if (count == 0) return false;
    if (count == ids.length) return true;
    return null; // partly selected → dash
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_error != null) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            TextButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    } else if (_groups.isEmpty) {
      body = const Center(child: Text('No races found for this event.'));
    } else {
      body = Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_selected.length} of $_total selected',
                    style:
                        theme.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: () => _selectAll(true),
                  child: const Text('Select all'),
                ),
                TextButton(
                  onPressed: _selected.isEmpty ? null : () => _selectAll(false),
                  child: const Text('Clear'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: _groups.length,
              itemBuilder: (context, i) {
                final g = _groups[i];
                final selectedInGroup = g.ids.where(_selected.contains).length;
                return ExpansionTile(
                  key: PageStorageKey('race_group_$i'),
                  leading: Checkbox(
                    tristate: true,
                    value: _groupValue(g),
                    activeColor: theme.primary,
                    onChanged: (_) => _toggleGroup(g),
                  ),
                  title: Text(g.name,
                      style: theme.bodyMedium
                          .copyWith(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                      '$selectedInGroup / ${g.races.length} selected',
                      style: theme.bodySmall),
                  children: g.races.map((r) {
                    final id = r['id'].toString();
                    return CheckboxListTile(
                      dense: true,
                      contentPadding:
                          const EdgeInsets.only(left: 56, right: 12),
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: theme.primary,
                      value: _selected.contains(id),
                      title: Text((r['race_name'] ?? '').toString()),
                      onChanged: (_) => _toggleRace(id),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      );
    }

    return SizedBox(
      width: widget.width,
      height: widget.height ?? 500,
      child: body,
    );
  }
}
// Set your widget name, define your parameter, and then add the
// boilerplate code using the `</>` button on the right!
