import '/backend/supabase/event_codes.dart';
import '/components/event_visuals.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Home box where a driver enters the event code from an organiser, with the
/// championships added so far (each can be removed again).
class EventCodeCard extends StatefulWidget {
  const EventCodeCard({
    super.key,
    required this.unlocked,
    required this.onAdd,
    required this.onRemove,
  });

  final List<UnlockedChampionship> unlocked;

  /// Checks and saves the typed code; returns the problem to show, or null
  /// when it was added.
  final Future<String?> Function(String typed) onAdd;
  final void Function(UnlockedChampionship championship) onRemove;

  @override
  State<EventCodeCard> createState() => _EventCodeCardState();
}

class _EventCodeCardState extends State<EventCodeCard> {
  final _code = TextEditingController();
  String? _problem;
  bool _checking = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_checking) {
      return;
    }
    _checking = true;
    FocusScope.of(context).unfocus();
    final problem = await widget.onAdd(_code.text);
    _checking = false;
    if (!mounted) {
      return;
    }
    if (problem == null) {
      _code.clear();
    }
    setState(() => _problem = problem);
  }

  OutlineInputBorder _border(Color color, [double width = 1.0]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16.0),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(24.0),
        border: Border.all(color: theme.alternate),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Have an Event Code?',
            style: theme.titleLarge.override(
              font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
              color: theme.tertiary,
              fontSize: 18.0,
              letterSpacing: 0.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            "Enter the code from your organiser to see that championship's events.",
            style: theme.bodyMedium.override(
              color: theme.secondaryText,
              letterSpacing: 0.0,
            ),
          ),
          const SizedBox(height: 14.0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _code,
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  onChanged: (_) {
                    if (_problem != null) {
                      setState(() => _problem = null);
                    }
                  },
                  style: theme.bodyLarge.override(letterSpacing: 0.0),
                  decoration: InputDecoration(
                    labelText: 'Event code',
                    labelStyle: theme.bodyMedium.override(
                      color: theme.secondaryText,
                      letterSpacing: 0.0,
                    ),
                    errorText: _problem,
                    errorMaxLines: 3,
                    errorStyle: theme.bodySmall.override(
                      color: theme.error,
                      letterSpacing: 0.0,
                    ),
                    constraints: const BoxConstraints(minHeight: 52.0),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 14.0),
                    enabledBorder: _border(theme.accent2),
                    focusedBorder: _border(theme.tertiary, 2.0),
                    errorBorder: _border(theme.error),
                    focusedErrorBorder: _border(theme.error, 2.0),
                  ),
                ),
              ),
              const SizedBox(width: 10.0),
              SizedBox(
                width: 96.0,
                child: EventButton(
                  text: 'Add',
                  kind: EventButtonKind.primary,
                  onPressed: _submit,
                ),
              ),
            ],
          ),
          for (final championship in widget.unlocked)
            Padding(
              padding: const EdgeInsets.only(top: 10.0),
              child: Row(
                children: [
                  Icon(Icons.lock_open_rounded,
                      size: 18.0, color: theme.tertiary),
                  const SizedBox(width: 8.0),
                  Expanded(
                    child: Text(
                      championship.name.isEmpty
                          ? championship.code
                          : championship.name,
                      style: theme.bodyMedium.override(
                        font: GoogleFonts.inter(fontWeight: FontWeight.w500),
                        color: theme.primaryText,
                        letterSpacing: 0.0,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => widget.onRemove(championship),
                    tooltip: 'Remove ${championship.code}',
                    icon: Icon(Icons.close_rounded, color: theme.secondaryText),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
