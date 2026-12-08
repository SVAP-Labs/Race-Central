// TA1: the four tabs of the scrutineer Tyres page. Each tab keeps its own
// draft state alive while the scrutineer switches tabs.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '/components/app_empty_state.dart';
import '/components/app_message.dart';
import '/components/status_chip.dart';
import '/flutter_flow/app_form_feedback.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/pages/user_pages/scrutiny_form_helpers.dart'
    show showScrutinyConfirmDialog;
import 'tyre_lot_widgets.dart';
import 'tyre_lots_data.dart';
import 'tyre_lots_helpers.dart';
import 'tyre_scan_dialog.dart';

// ---- Shared bits -----------------------------------------------------------------

/// Scrollable tab body, width-capped, with room for the floating button.
class _TabBody extends StatelessWidget {
  const _TabBody({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 96.0),
      children: [
        for (final c in children)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720.0),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: c,
              ),
            ),
          ),
      ],
    );
  }
}

Widget _filledButton(
  BuildContext context, {
  required String text,
  required IconData icon,
  required VoidCallback? onPressed,
  AppSuccessTick? successTick,
}) {
  final theme = FlutterFlowTheme.of(context);
  return FFButtonWidget(
    onPressed: onPressed,
    successTick: successTick,
    text: text,
    icon: Icon(icon, size: 20.0),
    options: FFButtonOptions(
      height: 48.0,
      padding: const EdgeInsetsDirectional.fromSTEB(20.0, 0.0, 20.0, 0.0),
      color: theme.primary,
      iconColor: theme.primaryText,
      textStyle: theme.titleSmall.override(
        color: theme.primaryText,
        letterSpacing: 0.0,
      ),
      disabledColor: theme.alternate,
      disabledTextColor: theme.secondaryText,
      elevation: 0.0,
      borderRadius: BorderRadius.circular(12.0),
    ),
  );
}

/// [showSpinner] false for buttons that open a dialog (FFButtonWidget would
/// spin behind the dialog while it is open).
Widget _outlinedButton(
  BuildContext context, {
  required String text,
  required IconData icon,
  required VoidCallback? onPressed,
  bool showSpinner = true,
}) {
  final theme = FlutterFlowTheme.of(context);
  return FFButtonWidget(
    onPressed: onPressed,
    showLoadingIndicator: showSpinner,
    text: text,
    icon: Icon(icon, size: 20.0),
    options: FFButtonOptions(
      height: 48.0,
      padding: const EdgeInsetsDirectional.fromSTEB(16.0, 0.0, 16.0, 0.0),
      color: theme.secondaryBackground,
      iconColor: theme.tertiary,
      textStyle: theme.titleSmall.override(
        color: theme.primaryText,
        letterSpacing: 0.0,
      ),
      disabledColor: theme.secondaryBackground,
      disabledTextColor: theme.secondaryText,
      elevation: 0.0,
      borderSide: BorderSide(color: theme.alternate),
      borderRadius: BorderRadius.circular(12.0),
    ),
  );
}

Widget _choiceChip(
  BuildContext context, {
  required String label,
  required bool selected,
  required ValueChanged<bool> onSelected,
}) {
  final theme = FlutterFlowTheme.of(context);
  return ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: onSelected,
    showCheckmark: false,
    selectedColor: theme.primary,
    backgroundColor: theme.secondaryBackground,
    side: BorderSide(color: selected ? theme.primary : theme.alternate),
    labelStyle: theme.bodyMedium.override(
      color: theme.primaryText,
      fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      letterSpacing: 0.0,
    ),
  );
}

/// Camera button next to a scan field.
Widget _cameraButton(BuildContext context, VoidCallback? onTap) {
  final theme = FlutterFlowTheme.of(context);
  return Tooltip(
    message: 'Scan with the camera',
    child: InkWell(
      borderRadius: BorderRadius.circular(10.0),
      onTap: onTap,
      child: Container(
        height: 50.0,
        width: 50.0,
        decoration: BoxDecoration(
          color: theme.primary.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(10.0),
          border: Border.all(color: theme.primary),
        ),
        child: Icon(Icons.photo_camera_rounded, color: theme.primaryText),
      ),
    ),
  );
}

final List<TextInputFormatter> _noNewlines = [
  FilteringTextInputFormatter.deny(RegExp(r'[\r\n]')),
];

// ---- Register ----------------------------------------------------------------------

class TyreRegisterTab extends StatefulWidget {
  const TyreRegisterTab({super.key, required this.store});

  final TyreLotsStore store;

  @override
  State<TyreRegisterTab> createState() => _TyreRegisterTabState();
}

class _TyreRegisterTabState extends State<TyreRegisterTab>
    with AutomaticKeepAliveClientMixin {
  final _lotNoCtrl = TextEditingController();
  final _scanCtrl = TextEditingController();
  final _scanFocus = FocusNode();
  final List<DraftTyreBatch> _batches = [];
  String? _category;
  String? _error;
  bool _saving = false;

  /// "Save lot" tick, shown with [kTyreLotSavedMessage].
  final _saveTick = AppSuccessTick();

  TyreLotsStore get _store => widget.store;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _saveTick.dispose();
    _lotNoCtrl.dispose();
    _scanCtrl.dispose();
    _scanFocus.dispose();
    super.dispose();
  }

  int get _tyreCount => _batches.fold(0, (n, b) => n + b.codes.length);

  /// Validates [code] and adds it to the open batch. Returns the error.
  String? _tryAdd(String code) {
    final c = code.trim();
    final err = scanAddError(batches: _batches, code: c, lots: _store.lots);
    setState(() {
      _error = err;
      if (err == null) _batches.last.codes.add(c);
    });
    return err;
  }

  void _onScan(String raw) {
    final code = raw.trim();
    _scanCtrl.clear();
    if (code.isNotEmpty) _tryAdd(code);
    _scanFocus.requestFocus();
  }

  Future<void> _addBatch() async {
    if (!draftCanAddBatch(_batches)) return;
    final theme = FlutterFlowTheme.of(context);
    final batchNo = _batches.length + 1;
    final allocation = await showDialog<String>(
      context: context,
      // Dialog (not AlertDialog): AlertDialog sizes by intrinsic width,
      // which FFButtonWidget's LayoutBuilder does not support.
      builder: (ctx) => Dialog(
        backgroundColor: theme.secondaryBackground,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400.0),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18.0, 20.0, 18.0, 18.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Batch $batchNo: Race or Practice?',
                  style: theme.titleMedium.override(letterSpacing: 0.0),
                ),
                const SizedBox(height: 18.0),
                Row(
                  children: [
                    for (final a in kTyreAllocations)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: a == kAllocationRace
                              ? _filledButton(ctx,
                                  text: a,
                                  icon: Icons.sports_score_rounded,
                                  onPressed: () => Navigator.pop(ctx, a))
                              : _outlinedButton(ctx,
                                  text: a,
                                  icon: Icons.timer_outlined,
                                  onPressed: () => Navigator.pop(ctx, a)),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (allocation == null || !mounted) return;
    setState(() {
      _batches.add(DraftTyreBatch(allocation));
      _error = null;
    });
    _scanFocus.requestFocus();
  }

  Future<void> _openCamera() async {
    if (_batches.isEmpty) {
      await _addBatch();
      if (_batches.isEmpty || !mounted) return;
    }
    await showTyreScanDialog(
      context,
      title: 'Scan tyres',
      hint: 'Point the camera at a tyre barcode: it is added automatically.',
      isComplete: () => draftLotFull(_batches),
      onCode: (code) {
        final err = _tryAdd(code);
        if (err != null) {
          return TyreScanFeedback(tone: TyreScanTone.error, title: err);
        }
        return TyreScanFeedback(
          tone: TyreScanTone.success,
          title: 'Batch ${_batches.length} · tyre '
              '${_batches.last.codes.length} added: $code',
          lines: [
            if (_batches.last.isFull && !draftLotFull(_batches))
              'Batch ${_batches.length} is full. Close the camera and add '
                  'the next batch, or save the lot.',
          ],
        );
      },
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final err = await _store.createLot(
      lotNumber: _lotNoCtrl.text,
      category: _category,
      batches: _batches,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = err;
      if (err == null) {
        _batches.clear();
        _lotNoCtrl.clear();
        _scanCtrl.clear();
      }
    });
    if (err == null) {
      showAppMessage(context, kTyreLotSavedMessage,
          type: AppMessageType.success);
      _saveTick.show();
    } else {
      showAppMessage(context, err);
    }
  }

  Future<void> _clear() async {
    if (_tyreCount > 0) {
      final ok = await showScrutinyConfirmDialog(
        context,
        title: 'Clear this lot?',
        message: 'The $_tyreCount scanned tyres will be removed from the form. '
            'Nothing has been saved yet.',
        confirmText: 'Clear',
      );
      if (!ok || !mounted) return;
    }
    setState(() {
      _batches.clear();
      _lotNoCtrl.clear();
      _scanCtrl.clear();
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = FlutterFlowTheme.of(context);
    final categories = _store.categories;
    final canScan = draftCanScan(_batches);
    return _TabBody(children: [
      TyreSectionCard(
        title: 'New tyre lot',
        icon: Icons.tire_repair_rounded,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Category',
              style: theme.labelMedium.override(
                color: theme.secondaryText,
                letterSpacing: 0.0,
              ),
            ),
            const SizedBox(height: 6.0),
            if (categories.isEmpty)
              Text(
                'This event has no categories yet.',
                style: theme.bodySmall.override(
                  color: theme.error,
                  letterSpacing: 0.0,
                ),
              )
            else
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: [
                  for (final c in categories)
                    _choiceChip(
                      context,
                      label: c,
                      selected: _category == c,
                      onSelected: (_) => setState(() {
                        _category = c;
                        _error = null;
                      }),
                    ),
                ],
              ),
            const SizedBox(height: 14.0),
            TextField(
              controller: _lotNoCtrl,
              inputFormatters: _noNewlines,
              textInputAction: TextInputAction.next,
              style: theme.bodyMedium.override(letterSpacing: 0.0),
              decoration: tyreInputDecoration(
                theme,
                label: 'Lot number',
                icon: Icons.tag_rounded,
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
          ],
        ),
      ),
      TyreSectionCard(
        title: 'Batches ($_tyreCount '
            '${_tyreCount == 1 ? 'tyre' : 'tyres'})',
        icon: Icons.layers_rounded,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_batches.isEmpty)
              Text(
                'Add a batch (Race or Practice), then scan up to '
                '$kMaxTyresPerBatch tyres into it. A lot holds up to '
                '$kMaxBatchesPerLot batches.',
                style: theme.bodySmall.override(
                  color: theme.secondaryText,
                  letterSpacing: 0.0,
                ),
              ),
            for (var i = 0; i < _batches.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Batch ${i + 1}',
                          style: theme.bodyMedium.override(
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.0,
                          ),
                        ),
                        const SizedBox(width: 8.0),
                        TyreAllocationPill(allocation: _batches[i].allocation),
                        const SizedBox(width: 8.0),
                        Text(
                          '${_batches[i].codes.length} / $kMaxTyresPerBatch',
                          style: theme.bodySmall.override(
                            color: theme.secondaryText,
                            letterSpacing: 0.0,
                          ),
                        ),
                        const Spacer(),
                        if (i == _batches.length - 1)
                          IconButton(
                            tooltip: 'Remove batch',
                            onPressed: _saving
                                ? null
                                : () => setState(() {
                                      _batches.removeLast();
                                      _error = null;
                                    }),
                            icon: Icon(Icons.remove_circle_outline_rounded,
                                color: theme.secondaryText),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4.0),
                    Wrap(
                      spacing: 6.0,
                      runSpacing: 6.0,
                      children: [
                        for (final c in _batches[i].codes)
                          TyreBarcodeChip(
                            code: c,
                            onRemove: _saving
                                ? null
                                : () => setState(() {
                                      _batches[i].codes.remove(c);
                                      _error = null;
                                    }),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            if (draftCanAddBatch(_batches))
              Align(
                alignment: Alignment.centerLeft,
                child: _outlinedButton(
                  context,
                  text: _batches.isEmpty ? 'Add batch' : 'Add next batch',
                  icon: Icons.add_rounded,
                  onPressed: _saving ? null : _addBatch,
                  showSpinner: false,
                ),
              ),
            const SizedBox(height: 14.0),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _scanCtrl,
                    focusNode: _scanFocus,
                    enabled: !_saving,
                    inputFormatters: _noNewlines,
                    onSubmitted: _onScan,
                    style: theme.bodyMedium.override(letterSpacing: 0.0),
                    decoration: tyreInputDecoration(
                      theme,
                      label: canScan
                          ? 'Scan tyre (gun) or type + Enter'
                          : 'Add a batch to scan tyres',
                      icon: Icons.qr_code_rounded,
                    ),
                  ),
                ),
                const SizedBox(width: 10.0),
                _cameraButton(context, _saving ? null : _openCamera),
              ],
            ),
          ],
        ),
      ),
      if (_error != null)
        TyreScanFeedbackCard(
          feedback: TyreScanFeedback(tone: TyreScanTone.error, title: _error!),
        ),
      Row(
        children: [
          Expanded(
            child: _filledButton(
              context,
              text: _saving ? 'Saving…' : 'Save lot',
              icon: Icons.save_rounded,
              onPressed: _saving || !draftLotReady(_batches) ? null : _save,
              successTick: _saveTick,
            ),
          ),
          const SizedBox(width: 10.0),
          _outlinedButton(
            context,
            text: 'Clear',
            icon: Icons.clear_all_rounded,
            onPressed: _saving ? null : _clear,
            showSpinner: false,
          ),
        ],
      ),
    ]);
  }
}

// ---- Assign ------------------------------------------------------------------------

class TyreAssignTab extends StatefulWidget {
  const TyreAssignTab({super.key, required this.store});

  final TyreLotsStore store;

  @override
  State<TyreAssignTab> createState() => _TyreAssignTabState();
}

class _TyreAssignTabState extends State<TyreAssignTab>
    with AutomaticKeepAliveClientMixin {
  final _searchCtrl = TextEditingController();
  bool _busy = false;

  /// Comp-no badge of each entry row, shaken on [kTyreNoCompNoMessage]. Keyed
  /// by the entry object so a reloaded list gets fresh keys.
  final _compNoKeys = Expando<GlobalKey<AppShakeTargetState>>();

  GlobalKey<AppShakeTargetState> _compNoKey(TyreEntry entry) =>
      _compNoKeys[entry] ??= GlobalKey<AppShakeTargetState>();

  TyreLotsStore get _store => widget.store;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() action, String okText) async {
    if (_busy) return;
    setState(() => _busy = true);
    final err = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    showAppMessage(
      context,
      err ?? okText,
      type: err == null ? AppMessageType.success : AppMessageType.error,
    );
  }

  Future<void> _openPicker(TyreEntry entry) async {
    if (entry.compNo.isEmpty) {
      showAppMessage(context, kTyreNoCompNoMessage);
      revealFirstProblem(_compNoKey(entry));
      return;
    }
    final theme = FlutterFlowTheme.of(context);
    var search = '';
    final picked = await showDialog<TyreLot>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final options = assignableLots(_store.lots,
              category: entry.category, search: search);
          return Dialog(
            backgroundColor: theme.secondaryBackground,
            insetPadding: const EdgeInsets.all(16.0),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.0)),
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: 440.0, maxHeight: 560.0),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.tire_repair_rounded,
                            color: theme.tertiary, size: 22.0),
                        const SizedBox(width: 8.0),
                        Expanded(
                          child: Text(
                            'Assign a lot to #${entry.compNo}',
                            style:
                                theme.titleMedium.override(letterSpacing: 0.0),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.pop(ctx),
                          icon: Icon(Icons.close_rounded,
                              color: theme.secondaryText),
                        ),
                      ],
                    ),
                    Text(
                      '${entry.driverLabel} · ${entry.categoryLabel}',
                      style: theme.bodySmall.override(
                        color: theme.secondaryText,
                        letterSpacing: 0.0,
                      ),
                    ),
                    const SizedBox(height: 10.0),
                    TextField(
                      autofocus: true,
                      inputFormatters: _noNewlines,
                      onChanged: (v) => setDialogState(() => search = v),
                      style: theme.bodyMedium.override(letterSpacing: 0.0),
                      decoration: tyreInputDecoration(
                        theme,
                        label: 'Search lot number',
                        icon: Icons.search_rounded,
                      ),
                    ),
                    const SizedBox(height: 10.0),
                    if (options.isEmpty)
                      TyreScanFeedbackCard(
                        feedback: TyreScanFeedback(
                          tone: TyreScanTone.neutral,
                          title: search.trim().isEmpty
                              ? 'No unassigned lots in ${entry.categoryLabel}.'
                              : 'No unassigned lot matches "${search.trim()}".',
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: options.length,
                          separatorBuilder: (_, __) =>
                              Divider(height: 1.0, color: theme.alternate),
                          itemBuilder: (_, i) {
                            final lot = options[i];
                            return ListTile(
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 8.0),
                              leading: Icon(Icons.tire_repair_rounded,
                                  color: theme.tertiary),
                              title: Text(
                                'Lot ${lot.lotNumber}',
                                style: theme.bodyMedium.override(
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.0,
                                ),
                              ),
                              subtitle: Text(
                                '${lotSizeSummary(lot)} · '
                                '${lotAllocationSummary(lot)}',
                                style: theme.bodySmall.override(
                                  color: theme.secondaryText,
                                  letterSpacing: 0.0,
                                ),
                              ),
                              trailing: Icon(Icons.add_circle_outline_rounded,
                                  color: theme.tertiary),
                              onTap: () => Navigator.pop(ctx, lot),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (picked == null || !mounted) return;
    await _run(
      () => _store.assignLot(picked, entry),
      'Lot ${picked.lotNumber} assigned to #${entry.compNo}.',
    );
  }

  Future<void> _unassign(TyreLot lot, TyreEntry entry) async {
    final ok = await showScrutinyConfirmDialog(
      context,
      title: 'Remove lot ${lot.lotNumber}?',
      message: 'Lot ${lot.lotNumber} will no longer be assigned to '
          '#${entry.compNo} (${entry.driverLabel}).',
      confirmText: 'Remove',
    );
    if (!ok || !mounted) return;
    await _run(() => _store.unassignLot(lot),
        'Lot ${lot.lotNumber} is no longer assigned.');
  }

  Widget _entryRow(TyreEntry entry) {
    final theme = FlutterFlowTheme.of(context);
    final lots = lotsForEntry(_store.lots,
        compNo: entry.compNo, category: entry.category);
    return TyreSectionCard(
      padding: const EdgeInsets.all(12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppShakeTarget(
            key: _compNoKey(entry),
            child: Container(
              constraints: const BoxConstraints(minWidth: 52.0),
              padding:
                  const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
              decoration: BoxDecoration(
                color: theme.primary,
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: Text(
                entry.compNo.isEmpty ? kTyreDash : '#${entry.compNo}',
                textAlign: TextAlign.center,
                style: theme.titleSmall.override(
                  color: theme.primaryText,
                  letterSpacing: 0.0,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.driverLabel,
                  style: theme.bodyMedium.override(
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.0,
                  ),
                ),
                const SizedBox(height: 6.0),
                if (lots.isEmpty)
                  Text(
                    'No lot assigned',
                    style: theme.bodySmall.override(
                      color: theme.secondaryText,
                      letterSpacing: 0.0,
                    ),
                  )
                else
                  Wrap(
                    spacing: 6.0,
                    runSpacing: 6.0,
                    children: [
                      for (final l in lots)
                        StatusChip(
                          type: AppMessageType.success,
                          icon: Icons.tire_repair_rounded,
                          label:
                              'Lot ${l.lotNumber} · ${lotAllocationSummary(l)}',
                          onTap: _busy ? null : () => _unassign(l, entry),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Assign a lot',
            onPressed: _busy ? null : () => _openPicker(entry),
            icon: Icon(Icons.add_circle_rounded,
                color: theme.tertiary, size: 30.0),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = FlutterFlowTheme.of(context);
    final q = _searchCtrl.text.trim().toLowerCase();
    final entries = _store.entries
        .where((e) =>
            q.isEmpty ||
            e.compNo.contains(normalizeCompNo(q)) ||
            e.driverName.toLowerCase().contains(q))
        .toList();
    final groups =
        groupEntriesByCategory(entries, categoryOrder: _store.categories);
    final unassigned = _store.lots.where((l) => !l.isAssigned).length;
    return _TabBody(children: [
      TextField(
        controller: _searchCtrl,
        inputFormatters: _noNewlines,
        onChanged: (_) => setState(() {}),
        style: theme.bodyMedium.override(letterSpacing: 0.0),
        decoration: tyreInputDecoration(
          theme,
          label: 'Search comp no or driver',
          icon: Icons.search_rounded,
        ),
      ),
      Text(
        '${_store.entries.length} approved entries · $unassigned unassigned '
        '${unassigned == 1 ? 'lot' : 'lots'}. Tap + to assign a lot; tap a '
        'lot to remove it.',
        style: theme.bodySmall.override(
          color: theme.secondaryText,
          letterSpacing: 0.0,
        ),
      ),
      if (_store.entries.isEmpty)
        const AppEmptyState(
          icon: Icons.groups_rounded,
          title: 'No Approved Entries',
          message: 'Lots can be assigned once entries are approved.',
        )
      else if (groups.isEmpty)
        AppEmptyState(
          icon: Icons.search_off_rounded,
          title: 'No Match',
          message: 'No approved entry matches "${_searchCtrl.text.trim()}".',
        ),
      for (final (category, list) in groups) ...[
        Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            category,
            style: theme.titleMedium.override(
              color: theme.tertiary,
              letterSpacing: 0.0,
            ),
          ),
        ),
        for (final e in list) _entryRow(e),
      ],
    ]);
  }
}

// ---- Check -------------------------------------------------------------------------

class TyreCheckTab extends StatefulWidget {
  const TyreCheckTab({super.key, required this.store});

  final TyreLotsStore store;

  @override
  State<TyreCheckTab> createState() => _TyreCheckTabState();
}

class _TyreCheckTabState extends State<TyreCheckTab>
    with AutomaticKeepAliveClientMixin {
  final _compCtrl = TextEditingController();
  final _scanCtrl = TextEditingController();
  final _scanFocus = FocusNode();
  final _lookupCtrl = TextEditingController();
  final _lookupFocus = FocusNode();
  final List<TyreScanFeedback> _results = [];
  String? _category;

  /// Scan box (field + camera), shaken when [_blockReason] refuses a scan.
  final _scanBoxKey = GlobalKey<AppShakeTargetState>();

  TyreLotsStore get _store => widget.store;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _compCtrl.dispose();
    _scanCtrl.dispose();
    _scanFocus.dispose();
    _lookupCtrl.dispose();
    _lookupFocus.dispose();
    super.dispose();
  }

  /// Typed comp no, normalised ('07' -> '7').
  String get _compNo => normalizeCompNo(_compCtrl.text);

  List<TyreEntry> get _matches => entriesWithCompNo(_store.entries, _compNo);

  /// The category to check against: the only matching entry's, or the one
  /// picked when the comp no exists in several categories.
  String? get _checkCategory {
    final m = _matches;
    if (m.length == 1) return m.first.category;
    if (_category != null &&
        m.any((e) => sameTyreCategory(e.category, _category))) {
      return _category;
    }
    return null;
  }

  /// Why tyres can't be checked yet (null = ready): no comp no, or the comp
  /// no exists in several categories and none is picked.
  String? get _blockReason {
    if (_compNo.isEmpty) return kTyreEnterCompNoMessage;
    if (checkNeedsCategory(_store.entries,
        compNo: _compNo, category: _category)) {
      return tyreChooseCompCategoryMessage(_compNo);
    }
    return null;
  }

  TyreScanFeedback? _check(String code) {
    final blocked = _blockReason;
    if (blocked != null) {
      return TyreScanFeedback(tone: TyreScanTone.error, title: blocked);
    }
    final fb = checkFeedback(
      classifyTyreForCompetitor(
        lots: _store.lots,
        barcode: code,
        compNo: _compNo,
        category: _checkCategory,
      ),
      _store.entries,
    );
    setState(() => _results.insert(0, fb));
    return fb;
  }

  void _onScan(String raw) {
    final code = raw.trim();
    _scanCtrl.clear();
    final blocked = _blockReason;
    if (code.isNotEmpty) {
      if (blocked != null) {
        showAppMessage(context, blocked);
        revealFirstProblem(_scanBoxKey);
      } else {
        _check(code);
      }
    }
    _scanFocus.requestFocus();
  }

  Future<void> _openCamera() async {
    final blocked = _blockReason;
    if (blocked != null) {
      showAppMessage(context, blocked);
      revealFirstProblem(_scanBoxKey);
      return;
    }
    await showTyreScanDialog(
      context,
      title: 'Check #$_compNo',
      hint: 'Scan the tyres of #$_compNo one after another.',
      keepHistory: true,
      onCode: _check,
    );
  }

  Widget _targetSummary(FlutterFlowTheme theme) {
    final m = _matches;
    if (_compNo.isEmpty) {
      return Text(
        'Type the comp no of the kart being checked, then scan its tyres.',
        style: theme.bodySmall.override(
          color: theme.secondaryText,
          letterSpacing: 0.0,
        ),
      );
    }
    if (m.isEmpty) {
      return Text(
        'No approved entry with comp no $_compNo. Tyres are checked by comp '
        'no only.',
        style: theme.bodySmall.override(
          color: theme.error,
          letterSpacing: 0.0,
        ),
      );
    }
    if (m.length == 1) {
      return StatusChip(
        type: AppMessageType.info,
        icon: Icons.person_rounded,
        label: '#$_compNo · ${m.first.driverLabel} · ${m.first.categoryLabel}',
      );
    }
    final needsCategory =
        checkNeedsCategory(m, compNo: _compNo, category: _category);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (needsCategory) ...[
          Text(
            tyreChooseCompCategoryMessage(_compNo),
            style: theme.bodySmall.override(
              color: theme.error,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.0,
            ),
          ),
          const SizedBox(height: 8.0),
        ],
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: [
            for (final e in m)
              _choiceChip(
                context,
                label: '${e.categoryLabel} · ${e.driverLabel}',
                selected: sameTyreCategory(_category, e.category) &&
                    _category != null,
                onSelected: (_) => setState(() => _category = e.category),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = FlutterFlowTheme.of(context);
    final query = _lookupCtrl.text.trim();
    final hits = lookupTyreCode(_store.lots, query);
    final blocked = _blockReason;
    return _TabBody(children: [
      TyreSectionCard(
        title: 'Check a competitor',
        icon: Icons.fact_check_rounded,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _compCtrl,
              inputFormatters: _noNewlines,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {
                _category = null;
                _results.clear();
              }),
              onSubmitted: (_) => _scanFocus.requestFocus(),
              style: theme.bodyMedium.override(letterSpacing: 0.0),
              decoration: tyreInputDecoration(
                theme,
                label: 'Comp no',
                icon: Icons.tag_rounded,
              ),
            ),
            const SizedBox(height: 10.0),
            _targetSummary(theme),
            const SizedBox(height: 12.0),
            AppShakeTarget(
              key: _scanBoxKey,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _scanCtrl,
                      focusNode: _scanFocus,
                      // Blocked until the comp no (and, when it exists in
                      // several categories, the category) is chosen.
                      enabled: blocked == null,
                      inputFormatters: _noNewlines,
                      onSubmitted: _onScan,
                      style: theme.bodyMedium.override(letterSpacing: 0.0),
                      decoration: tyreInputDecoration(
                        theme,
                        label: blocked ?? 'Scan tyre (gun) or type + Enter',
                        icon: Icons.qr_code_rounded,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  _cameraButton(context, blocked == null ? _openCamera : null),
                ],
              ),
            ),
            if (_results.isNotEmpty) ...[
              const SizedBox(height: 12.0),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_results.length} scanned · '
                      '${_results.where((r) => r.tone == TyreScanTone.success).length} OK',
                      style: theme.labelMedium.override(
                        color: theme.secondaryText,
                        letterSpacing: 0.0,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(_results.clear),
                    child: Text(
                      'Clear',
                      style: theme.bodyMedium.override(
                        color: theme.tertiary,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.0,
                      ),
                    ),
                  ),
                ],
              ),
              for (final r in _results)
                Padding(
                  padding: const EdgeInsets.only(top: 6.0),
                  child: TyreScanFeedbackCard(feedback: r),
                ),
            ],
          ],
        ),
      ),
      TyreSectionCard(
        title: 'Who has this?',
        icon: Icons.person_search_rounded,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _lookupCtrl,
              focusNode: _lookupFocus,
              inputFormatters: _noNewlines,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                // Select the code: the next scan types over it.
                _lookupCtrl.selection = TextSelection(
                  baseOffset: 0,
                  extentOffset: _lookupCtrl.text.length,
                );
                _lookupFocus.requestFocus();
              },
              style: theme.bodyMedium.override(letterSpacing: 0.0),
              decoration: tyreInputDecoration(
                theme,
                label: 'Tyre barcode or lot number',
                icon: Icons.search_rounded,
              ),
            ),
            if (query.isNotEmpty) ...[
              const SizedBox(height: 12.0),
              if (hits.isEmpty)
                TyreScanFeedbackCard(
                  feedback: TyreScanFeedback(
                    tone: TyreScanTone.warning,
                    title: 'Nothing found for "$query" in this event.',
                  ),
                )
              else
                for (final lot in hits)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: TyreLotCard(
                      key: ValueKey('lookup-${lot.id}'),
                      lot: lot,
                      driverName: driverNameForLot(lot, _store.entries),
                      initiallyExpanded: true,
                    ),
                  ),
            ],
          ],
        ),
      ),
    ]);
  }
}

// ---- Lots --------------------------------------------------------------------------

class TyreLotsListTab extends StatefulWidget {
  const TyreLotsListTab({super.key, required this.store});

  final TyreLotsStore store;

  @override
  State<TyreLotsListTab> createState() => _TyreLotsListTabState();
}

class _TyreLotsListTabState extends State<TyreLotsListTab>
    with AutomaticKeepAliveClientMixin {
  final _searchCtrl = TextEditingController();
  bool _busy = false;

  TyreLotsStore get _store => widget.store;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _delete(TyreLot lot) async {
    if (_busy) return;
    final ok = await showScrutinyConfirmDialog(
      context,
      title: 'Delete lot ${lot.lotNumber}?',
      message: 'Lot ${lot.lotNumber} (${lot.categoryLabel}) and its '
          '${lot.tyreCount} tyres will be deleted.',
      confirmText: 'Delete',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final err = await _store.deleteLot(lot);
    if (!mounted) return;
    setState(() => _busy = false);
    showAppMessage(
      context,
      err ?? 'Lot ${lot.lotNumber} deleted.',
      type: err == null ? AppMessageType.success : AppMessageType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = FlutterFlowTheme.of(context);
    final lots = searchTyreLots(_store.lots, _searchCtrl.text);
    final assigned = _store.lots.where((l) => l.isAssigned).length;
    final tyres = _store.lots.fold<int>(0, (n, l) => n + l.tyreCount);
    final header = <Widget>[
      TextField(
        controller: _searchCtrl,
        inputFormatters: _noNewlines,
        onChanged: (_) => setState(() {}),
        style: theme.bodyMedium.override(letterSpacing: 0.0),
        decoration: tyreInputDecoration(
          theme,
          label: 'Search lot, category, comp no, driver or barcode',
          icon: Icons.search_rounded,
        ),
      ),
      Text(
        '${_store.lots.length} lots · $assigned assigned · $tyres tyres',
        style: theme.bodySmall.override(
          color: theme.secondaryText,
          letterSpacing: 0.0,
        ),
      ),
      if (_store.lots.isEmpty)
        const AppEmptyState(
          icon: Icons.tire_repair_rounded,
          title: 'No Tyre Lots Yet',
          message: 'Lots registered on the Register tab appear here.',
        )
      else if (lots.isEmpty)
        AppEmptyState(
          icon: Icons.search_off_rounded,
          title: 'No Match',
          message: 'No lot matches "${_searchCtrl.text.trim()}".',
        ),
    ];
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 96.0),
      itemCount: header.length + lots.length,
      itemBuilder: (context, i) {
        final child = i < header.length
            ? header[i]
            : () {
                final lot = lots[i - header.length];
                return TyreLotCard(
                  key: ValueKey('lot-${lot.id}'),
                  lot: lot,
                  driverName: driverNameForLot(lot, _store.entries),
                  onDelete: lot.isAssigned || _busy ? null : () => _delete(lot),
                );
              }();
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720.0),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
