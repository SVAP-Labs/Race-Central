// TA1 driver view: Race Day "Allocated Tyres" bottom sheet for ONE approved
// entry. Read-only; shows only the lots assigned to this entry's comp no in
// its category (never other competitors' lots), with the tyre barcodes per
// batch and Race / Practice. No camera: works on every platform.

import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/components/app_error_state.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/pages/scruitneer_pages/tyre_lots_page/tyre_lot_widgets.dart';
import '/pages/scruitneer_pages/tyre_lots_page/tyre_lots_data.dart';
import '/pages/scruitneer_pages/tyre_lots_page/tyre_lots_helpers.dart';

/// Opens the sheet for [registration] (an approved entry of the event).
Future<void> showDriverTyresSheet(
  BuildContext context, {
  required EventRegistrationsRow registration,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
    ),
    builder: (_) => DriverTyresSheet(
      eventId: registration.getField<String>('event_id') ?? '',
      entryNumber: registration.entryNumber,
      category: registration.category,
    ),
  );
}

class DriverTyresSheet extends StatefulWidget {
  const DriverTyresSheet({
    super.key,
    required this.eventId,
    required this.entryNumber,
    required this.category,
    this.loader = loadDriverTyreLots,
  });

  final String eventId;
  final int? entryNumber;
  final String? category;

  /// Test seam (defaults to the Supabase read).
  final Future<List<TyreLot>> Function({
    required String eventId,
    required int? entryNumber,
    required String? category,
  }) loader;

  @override
  State<DriverTyresSheet> createState() => _DriverTyresSheetState();
}

class _DriverTyresSheetState extends State<DriverTyresSheet> {
  late Future<List<TyreLot>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<TyreLot>> _load() => widget.loader(
        eventId: widget.eventId,
        entryNumber: widget.entryNumber,
        category: widget.category,
      );

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final compNo = compNoForEntry(widget.entryNumber);
    final category = (widget.category ?? '').trim();
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10.0, bottom: 6.0),
              width: 40.0,
              height: 4.0,
              decoration: BoxDecoration(
                color: theme.alternate,
                borderRadius: BorderRadius.circular(2.0),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20.0, 8.0, 8.0, 0.0),
            child: Row(
              children: [
                Icon(Icons.tire_repair_rounded, color: theme.tertiary),
                const SizedBox(width: 8.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Allocated Tyres',
                        style: theme.titleMedium.override(letterSpacing: 0.0),
                      ),
                      Text(
                        [
                          if (compNo.isNotEmpty) '#$compNo',
                          if (category.isNotEmpty) category,
                        ].join(' · '),
                        style: theme.bodySmall.override(
                          color: theme.secondaryText,
                          letterSpacing: 0.0,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: theme.secondaryText),
                ),
              ],
            ),
          ),
          Flexible(
            child: FutureBuilder<List<TyreLot>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return Padding(
                    padding: const EdgeInsets.all(40.0),
                    child: SpinKitWave(color: theme.primary, size: 40.0),
                  );
                }
                if (snapshot.hasError) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: AppErrorState(
                      onRetry: () => setState(() => _future = _load()),
                    ),
                  );
                }
                final lots = snapshot.data ?? const <TyreLot>[];
                if (lots.isEmpty) {
                  return const SingleChildScrollView(
                    padding: EdgeInsets.all(16.0),
                    child: AppEmptyState(
                      icon: Icons.tire_repair_rounded,
                      title: kTyresNotAssignedTitle,
                      message: kTyresNotAssignedMessage,
                    ),
                  );
                }
                return ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 24.0),
                  itemCount: lots.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12.0),
                  itemBuilder: (_, i) {
                    final lot = lots[i];
                    return TyreSectionCard(
                      title: 'Lot ${lot.lotNumber.isEmpty ? kTyreDash : lot.lotNumber}'
                          ' · ${lot.categoryLabel}',
                      icon: Icons.layers_rounded,
                      child: TyreBatchesView(lot: lot),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
