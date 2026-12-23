import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/components/app_page.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/pages/user_pages/function_pages/event_info_helpers.dart';
import '/pages/user_pages/function_pages/as_a_pdf/as_a_pdf_widget.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webviewx_plus/webviewx_plus.dart';
import 'regulations_page_model.dart';
export 'regulations_page_model.dart';

/// Regulations: the championship's regulation documents as tappable cards
/// (each opens in the PDF sheet). Built on the shared [AppPage] template.
class RegulationsPageWidget extends StatefulWidget {
  const RegulationsPageWidget({
    super.key,
    required this.championshipId,
  });

  final String? championshipId;

  static String routeName = 'regulationsPage';
  static String routePath = '/Regulations';

  @override
  State<RegulationsPageWidget> createState() => _RegulationsPageWidgetState();
}

class _RegulationsPageWidgetState extends State<RegulationsPageWidget> {
  late RegulationsPageModel _model;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => RegulationsPageModel());
    if (hasEventInfoId(widget.championshipId)) {
      _regulationsFuture = _loadRegulations();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  /// Championship regulations, loaded once (E7); replaced by Retry.
  Future<List<YenRegulationsRow>>? _regulationsFuture;

  Future<List<YenRegulationsRow>> _loadRegulations() =>
      YenRegulationsTable().queryRows(
        queryFn: (q) => q
            .eq(
              'chship_ref_id',
              widget.championshipId!,
            )
            .order('docu_order', ascending: true),
      );

  static const String _title = 'Regulations';

  Future<void> _openDocument(YenRegulationsRow item) async {
    await showModalBottomSheet(
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: false,
      enableDrag: false,
      context: context,
      builder: (context) {
        return WebViewAware(
          child: GestureDetector(
            onTap: () {
              FocusScope.of(context).unfocus();
              FocusManager.instance.primaryFocus?.unfocus();
            },
            child: Padding(
              padding: MediaQuery.viewInsetsOf(context),
              child: Container(
                height: MediaQuery.sizeOf(context).height * 0.85,
                child: AsAPdfWidget(
                  fileName: item.docuTitle,
                  fileUrl: item.decuLink,
                ),
              ),
            ),
          ),
        );
      },
    ).then((value) => safeSetState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    // E1: no id -> no query (a null id would drop the filter).
    if (_regulationsFuture == null) {
      return const AppPage.message(
        title: _title,
        message: EventInfoMissingState(),
      );
    }
    return FutureBuilder<List<YenRegulationsRow>>(
      future: _regulationsFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AppPage.message(
            title: _title,
            message: EventInfoErrorState(
              onRetry: () =>
                  safeSetState(() => _regulationsFuture = _loadRegulations()),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const AppPage.loading(
            title: _title,
            skeleton: EventInfoLoading(),
          );
        }
        final docs = snapshot.data!;
        return AppPage(
          title: _title,
          children: [
            const AppSectionHeading('Sporting and Technical Regulations'),
            if (docs.isEmpty)
              const AppEmptyState(
                icon: Icons.menu_book_rounded,
                title: kRegulationsEmptyTitle,
                message: kRegulationsEmptyMessage,
              )
            else
              for (var i = 0; i < docs.length; i++)
                _RegulationTile(
                  key: Key('Keyvpo_${i}_of_${docs.length}'),
                  title: docs[i].docuTitle,
                  onTap: () => _openDocument(docs[i]),
                ),
          ],
        );
      },
    );
  }
}

/// One regulation document: icon badge, title, chevron (48 dp+ target).
class _RegulationTile extends StatelessWidget {
  const _RegulationTile({super.key, required this.title, required this.onTap});

  final String? title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final name = valueOrDash(title);
    return Semantics(
      button: true,
      label: 'Open $name',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(22.0),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22.0),
              border: Border.all(color: theme.alternate),
            ),
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  width: 48.0,
                  height: 48.0,
                  decoration: BoxDecoration(
                    color: theme.primary.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.menu_book_rounded,
                      color: theme.tertiary, size: 24.0),
                ),
                const SizedBox(width: 16.0),
                Expanded(
                  child: Text(
                    name,
                    style: theme.titleSmall.override(
                      font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                      color: theme.primaryText,
                      letterSpacing: 0.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8.0),
                Icon(Icons.chevron_right_rounded,
                    color: theme.secondaryText, size: 24.0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
