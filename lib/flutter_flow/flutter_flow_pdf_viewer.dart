import 'package:flutter/material.dart';
import 'package:internet_file/internet_file.dart';
import 'package:pdfx/pdfx.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';

/// Shown when a PDF can't be downloaded or opened (was an endless spinner /
/// empty box).
const String kPdfLoadFailedMessage =
    'This document could not be opened. Please try again later.';

class FlutterFlowPdfViewer extends StatefulWidget {
  const FlutterFlowPdfViewer({
    super.key,
    this.networkPath,
    this.assetPath,
    this.fileBytes,
    this.width,
    this.height,
    this.horizontalScroll = false,
  }) : assert(
            (networkPath != null) ^ (assetPath != null) ^ (fileBytes != null));

  final String? networkPath;
  final String? assetPath;
  final Uint8List? fileBytes;
  final double? width;
  final double? height;
  final bool horizontalScroll;

  @override
  State<FlutterFlowPdfViewer> createState() => _FlutterFlowPdfViewerState();
}

class _FlutterFlowPdfViewerState extends State<FlutterFlowPdfViewer> {
  PdfController? controller;
  bool _isLoading = true;
  bool _failed = false;
  String get networkPath => widget.networkPath ?? '';
  String get assetPath => widget.assetPath ?? '';
  Uint8List get fileBytes => widget.fileBytes ?? Uint8List.fromList([]);

  Future<void> _initializeController() async {
    safeSetState(() {
      _isLoading = true;
      _failed = false;
    });
    try {
      final pdfDocument = networkPath.isNotEmpty ||
              assetPath.isNotEmpty ||
              fileBytes.isNotEmpty
          ? assetPath.isNotEmpty
              ? await PdfDocument.openAsset(assetPath)
              : networkPath.isNotEmpty
                  ? await PdfDocument.openData(InternetFile.get(networkPath))
                  : await PdfDocument.openData(Uint8List.fromList(fileBytes))
          : null;
      controller = pdfDocument != null
          ? PdfController(document: Future.value(pdfDocument))
          : null;
    } catch (_) {
      // Download / open failed: show a message instead of spinning forever.
      controller = null;
      safeSetState(() {
        _isLoading = false;
        _failed = true;
      });
      return;
    }
    safeSetState(() => _isLoading = false);
  }

  @override
  void initState() {
    super.initState();
    _initializeController();
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(FlutterFlowPdfViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.networkPath != widget.networkPath ||
        oldWidget.fileBytes != widget.fileBytes) {
      _initializeController();
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.width,
        height: widget.height,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _failed
                ? const _PdfLoadError()
                : controller != null
                ? PdfView(
                    controller: controller!,
                    scrollDirection: widget.horizontalScroll
                        ? Axis.horizontal
                        : Axis.vertical,
                    builders: PdfViewBuilders<DefaultBuilderOptions>(
                      options: const DefaultBuilderOptions(),
                      documentLoaderBuilder: (_) =>
                          const Center(child: CircularProgressIndicator()),
                      pageLoaderBuilder: (_) =>
                          const Center(child: CircularProgressIndicator()),
                      errorBuilder: (_, __) => const _PdfLoadError(),
                      pageBuilder: (context, pageImage, index, document) =>
                          PhotoViewGalleryPageOptions(
                        imageProvider:
                            PdfPageImageProvider(pageImage, index, document.id),
                        filterQuality: FilterQuality.high,
                      ),
                    ),
                  )
                : const SizedBox(),
      );
}

class _PdfLoadError extends StatelessWidget {
  const _PdfLoadError();

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, color: theme.error, size: 32.0),
            const SizedBox(height: 12.0),
            Text(
              kPdfLoadFailedMessage,
              textAlign: TextAlign.center,
              style: theme.bodyMedium.override(
                color: theme.secondaryText,
                letterSpacing: 0.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
