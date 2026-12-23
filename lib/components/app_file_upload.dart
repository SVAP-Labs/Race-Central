// AppFileUpload: one upload block for images and PDFs (UP1, 2026-12-23).
//
// Pick -> (format check) -> upload -> preview, with the rules of each spot in
// an [AppUploadSpec] (presets in `app_file_upload_presets.dart`). Behaviour
// per spot stays what it is today; only the look is shared:
// - cancel at any point keeps the previous file (B5);
// - a failed upload keeps the previous file (message per spot);
// - `locked` = view only (no buttons);
// - `spec.target == null` = deferred mode (engine seal): only picks and hands
//   the bytes to the parent, which uploads at save time (`uploadKeptFile`).
// The parent keeps owning the value (url / localFile), the required checks,
// the messages of its own gates and every database write.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '/backend/app_upload.dart';
import '/components/app_message.dart';
import '/flutter_flow/app_form_feedback.dart';
import '/flutter_flow/custom_functions.dart' show isUrlPDF, isPDF;
import '/flutter_flow/flutter_flow_expanded_image_view.dart';
import '/flutter_flow/flutter_flow_pdf_viewer.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/permissions_util.dart';
import '/flutter_flow/upload_data.dart';

export '/backend/app_upload.dart';

/// Feedback texts of one spot. Null = no message (as today for that spot).
@immutable
class AppUploadMessages {
  const AppUploadMessages({
    this.uploading,
    this.success,
    this.failure,
    this.exceptionIsFailure = false,
  });

  /// Shown inline next to the progress bar while uploading.
  final String? uploading;

  /// Styled success message after a good upload.
  final String? success;

  /// Styled error message when the upload gave no URL.
  final String? failure;

  /// True: a backend exception is reported like [failure] (JK, J4).
  /// False: as today on profile / IAME, an exception shows no message and
  /// keeps the previous file (it is only logged).
  final bool exceptionIsFailure;
}

/// Preview look of one spot.
@immutable
class AppUploadPreview {
  const AppUploadPreview({
    this.width,
    this.height = 200.0,
    this.fit = BoxFit.cover,
    this.circle = false,
    this.centered = false,
    this.emptyIcon = Icons.upload_file_rounded,
    this.pdfInlineHeight,
  });

  /// Null = as wide as the block.
  final double? width;
  final double height;
  final BoxFit fit;

  /// Round preview (profile photo); uses [height] as the diameter.
  final bool circle;
  final bool centered;
  final IconData emptyIcon;

  /// When set, a PDF is also shown inline at this height (JK insurance).
  final double? pdfInlineHeight;
}

/// Everything that makes one upload spot what it is.
@immutable
class AppUploadSpec {
  const AppUploadSpec({
    required this.id,
    required this.kind,
    required this.pick,
    required this.target,
    required this.buttonLabel,
    this.removeLabel,
    this.messages = const AppUploadMessages(),
    this.emptyValues = const {''},
    this.preview = const AppUploadPreview(),
    this.replaceNotice,
  });

  /// Inventory id (P1, P2, J1, J2, I1, S1).
  final String id;
  final AppFileKind kind;
  final AppPickRules pick;

  /// Null = deferred mode: pick only, the parent uploads later.
  final UploadTarget? target;
  final String buttonLabel;

  /// Label of the Remove button; null = no Remove on this spot.
  final String? removeLabel;
  final AppUploadMessages messages;

  /// Values of `url` that mean "no file" (null always does).
  final Set<String> emptyValues;
  final AppUploadPreview preview;

  /// Info message shown when Choose is tapped while a file is already there
  /// (before the picker opens; no extra confirm step). Null = no notice
  /// (opt-in: JK + IAME spots, user 2026-12-23).
  final String? replaceNotice;

  bool get isDeferred => target == null;
}

/// Picker seam (tests pass a fake). Returns null on cancel.
abstract class AppFilePicker {
  const AppFilePicker();

  Future<SelectedFile?> pick(
    BuildContext context,
    AppPickRules rules, {
    String? storageFolderPath,
  });
}

/// The real picker: the existing `upload_data.dart` helpers with the spot's
/// values passed through unchanged.
class DeviceFilePicker extends AppFilePicker {
  const DeviceFilePicker();

  @override
  Future<SelectedFile?> pick(
    BuildContext context,
    AppPickRules rules, {
    String? storageFolderPath,
  }) async {
    switch (rules.iosPrePermission) {
      case AppIosPrePermission.photos:
        if (isiOS) await requestPermission(photoLibraryPermission);
      case AppIosPrePermission.camera:
        if (isiOS) await requestPermission(cameraPermission);
      case AppIosPrePermission.none:
        break;
    }
    if (!context.mounted) return null;
    switch (rules.source) {
      case AppPickSource.gallery:
        return (await selectMedia(
          storageFolderPath: storageFolderPath,
          maxWidth: rules.maxWidth,
          maxHeight: rules.maxHeight,
          imageQuality: rules.imageQuality,
          mediaSource: MediaSource.photoGallery,
          multiImage: false,
          includeDimensions: rules.includeDimensions,
        ))
            ?.first;
      case AppPickSource.galleryOrCamera:
        final source = await showAppMediaSourceSheet(context);
        if (source == null) return null;
        return (await selectMedia(
          storageFolderPath: storageFolderPath,
          maxWidth: rules.maxWidth,
          maxHeight: rules.maxHeight,
          imageQuality: rules.imageQuality,
          isVideo: false,
          mediaSource: source,
          includeDimensions: rules.includeDimensions,
        ))
            ?.first;
      case AppPickSource.files:
        return (await selectFiles(
          storageFolderPath: storageFolderPath,
          allowedExtensions: rules.allowedExtensions,
          multiFile: false,
        ))
            ?.first;
    }
  }
}

/// Source choices of the "Choose source" sheet: Gallery + Camera on
/// Android/iOS, Gallery only on web (as `selectMediaWithSourceBottomSheet`).
List<MediaSource> appMediaSourceChoices({required bool isWeb}) => [
      MediaSource.photoGallery,
      if (!isWeb) MediaSource.camera,
    ];

/// Themed "Choose source" sheet; null when dismissed. Slim buttons, not
/// tiles (2026-12-22): Gallery + Camera side by side on Android/iOS, Gallery
/// only on web.
Future<MediaSource?> showAppMediaSourceSheet(BuildContext context) {
  final theme = FlutterFlowTheme.of(context);
  return showModalBottomSheet<MediaSource>(
    context: context,
    backgroundColor: theme.secondaryBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
    ),
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40.0,
              height: 4.0,
              decoration: BoxDecoration(
                color: theme.alternate,
                borderRadius: BorderRadius.circular(2.0),
              ),
            ),
            const SizedBox(height: 12.0),
            if (!kIsWeb)
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Text(
                  'Choose Source',
                  style: theme.titleMedium.override(
                    color: theme.primaryText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            Row(
              children: [
                for (final (i, source)
                    in appMediaSourceChoices(isWeb: kIsWeb).indexed) ...[
                  if (i > 0) const SizedBox(width: 12.0),
                  Expanded(
                    child: _SourceButton(
                      source: source,
                      onPressed: () => Navigator.pop(sheetContext, source),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// One slim 48 dp outline button of the source sheet.
class _SourceButton extends StatelessWidget {
  const _SourceButton({required this.source, required this.onPressed});

  final MediaSource source;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final camera = source == MediaSource.camera;
    return FFButtonWidget(
      key: ValueKey(camera ? 'appMediaSourceCamera' : 'appMediaSourceGallery'),
      onPressed: onPressed,
      showLoadingIndicator: false,
      text: camera ? 'Camera' : 'Gallery',
      icon: Icon(
        camera ? Icons.photo_camera_outlined : Icons.photo_library_outlined,
        size: 20.0,
      ),
      options: FFButtonOptions(
        width: double.infinity,
        height: 48.0,
        padding: const EdgeInsets.symmetric(horizontal: 12.0),
        color: theme.secondaryBackground,
        iconColor: theme.tertiary,
        textStyle: theme.titleSmall.override(
          color: theme.tertiary,
          fontWeight: FontWeight.w600,
        ),
        elevation: 0.0,
        borderSide: BorderSide(color: theme.tertiary),
        borderRadius: BorderRadius.circular(16.0),
      ),
    );
  }
}

/// Test seam for network images (flutter_test has no network / cache).
@visibleForTesting
Widget Function(String url, BoxFit fit)? debugAppUploadNetworkImageBuilder;

class AppFileUpload extends StatefulWidget {
  const AppFileUpload({
    super.key,
    required this.spec,
    this.label,
    this.helperText,
    this.url,
    this.localFile,
    this.locked = false,
    this.onUploaded,
    this.onPicked,
    this.onRemove,
    this.runAction,
    this.shakeKey,
    this.accentColor,
    this.picker = const DeviceFilePicker(),
  });

  final AppUploadSpec spec;
  final String? label;
  final String? helperText;

  /// Current file URL (stored or just uploaded). Shown when it holds a file.
  final String? url;

  /// Picked bytes (deferred mode); shown when [url] holds no file.
  final FFUploadedFile? localFile;

  /// View only: no Choose / Remove buttons.
  final bool locked;

  /// Upload mode: called once after a successful upload.
  final void Function(String url, FFUploadedFile file)? onUploaded;

  /// Deferred mode: called once after a successful pick (+ format check).
  final void Function(FFUploadedFile file)? onPicked;

  /// Remove button handler (only shown when the spec has a removeLabel). The
  /// parent decides what Remove means (JK: clears the value on screen only).
  final VoidCallback? onRemove;

  /// Optional wrapper for the whole choose action, e.g. a page-level busy
  /// guard (JK `_runBusy`), so it keeps guarding the page as today.
  final Future<void> Function(Future<void> Function() action)? runAction;

  /// Wraps the block in an [AppShakeTarget] for the parent's required check.
  final GlobalKey<AppShakeTargetState>? shakeKey;

  /// Border of the Choose button (forms pass their event accent); default
  /// theme primary.
  final Color? accentColor;

  final AppFilePicker picker;

  @override
  State<AppFileUpload> createState() => _AppFileUploadState();
}

class _AppFileUploadState extends State<AppFileUpload> {
  bool _working = false;
  bool _uploading = false;
  String? _error;

  AppUploadSpec get _spec => widget.spec;

  String? get _url =>
      hasUploadValue(widget.url, _spec.emptyValues) ? widget.url : null;

  Uint8List? get _localBytes {
    final bytes = widget.localFile?.bytes;
    return bytes != null && bytes.isNotEmpty ? bytes : null;
  }

  bool get _hasFile => _url != null || _localBytes != null;

  bool get _isPdf => switch (_spec.kind) {
        AppFileKind.pdf => true,
        AppFileKind.image => false,
        AppFileKind.imageOrPdf =>
          _url != null ? isUrlPDF(_url) : (isPDF(widget.localFile) ?? false),
      };

  Future<void> _choose() async {
    if (_working || widget.locked) return;
    final run = widget.runAction ?? (action) => action();
    await run(_pickAndUpload);
  }

  Future<void> _pickAndUpload() async {
    if (_working) return;
    _working = true;
    try {
      // The old file stays in storage; only the value on the form changes.
      final notice = _spec.replaceNotice;
      if (notice != null && _hasFile) {
        showAppMessage(context, notice, type: AppMessageType.info);
      }
      final picked = await widget.picker.pick(
        context,
        _spec.pick,
        storageFolderPath: _spec.target?.folder,
      );
      // Cancelled: the previous file stays (B5).
      if (picked == null || !mounted) return;
      if (_spec.pick.checkMediaFormat &&
          !isAllowedMediaFormat(picked.storagePath)) {
        showAppMessage(context, invalidFileFormatMessage(picked.storagePath));
        return;
      }
      final file = uploadedFileFromSelected(picked);
      final target = _spec.target;
      if (target == null) {
        setState(() => _error = null);
        widget.onPicked?.call(file);
        return;
      }
      setState(() {
        _uploading = true;
        _error = null;
      });
      final result = await uploadAppFile(picked, target);
      // Hand a finished upload to the parent even if this block was disposed
      // meanwhile (e.g. its PageView page closed on Back): the old inline code
      // ran in the page's State and kept the file in that case.
      final onUploaded = widget.onUploaded;
      if (!mounted) {
        if (result.isOk) onUploaded?.call(result.url!, file);
        return;
      }
      setState(() => _uploading = false);
      final messages = _spec.messages;
      if (result.isOk) {
        onUploaded?.call(result.url!, file);
        if (messages.success != null) {
          showAppMessage(context, messages.success!,
              type: AppMessageType.success);
        }
        return;
      }
      if (result.threw && !messages.exceptionIsFailure) {
        // Same outcome as today on this spot: no message, previous file kept.
        debugPrint('AppFileUpload ${_spec.id}: upload failed: ${result.error}');
        return;
      }
      // Previous file kept.
      setState(() => _error = messages.failure);
      if (messages.failure != null) {
        showAppMessage(context, messages.failure!);
      }
    } finally {
      _working = false;
      if (mounted && _uploading) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final preview = _spec.preview;
    final cross =
        preview.centered ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final showRemove = !widget.locked &&
        _hasFile &&
        _spec.removeLabel != null &&
        widget.onRemove != null;

    Widget block = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: cross,
      children: [
        if (widget.label != null)
          Text(
            widget.label!,
            style: theme.titleSmall.override(
              color: theme.primaryText,
              fontWeight: FontWeight.w600,
            ),
          ),
        if (widget.helperText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              widget.helperText!,
              style: theme.bodySmall.override(color: theme.secondaryText),
            ),
          ),
        if (widget.label != null || widget.helperText != null)
          const SizedBox(height: 10.0),
        _buildPreview(context, theme),
        if (_uploading) ...[
          const SizedBox(height: 10.0),
          _UploadingBar(text: _spec.messages.uploading),
        ],
        if (_error != null && !_uploading) ...[
          const SizedBox(height: 8.0),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, size: 18.0, color: theme.error),
              const SizedBox(width: 6.0),
              Flexible(
                child: Text(
                  _error!,
                  style: theme.bodySmall.override(color: theme.error),
                ),
              ),
            ],
          ),
        ],
        if (!widget.locked) ...[
          const SizedBox(height: 12.0),
          Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            alignment:
                preview.centered ? WrapAlignment.center : WrapAlignment.start,
            children: [
              FFButtonWidget(
                key: const ValueKey('appFileUploadChoose'),
                onPressed: _choose,
                showLoadingIndicator: false,
                text: _spec.buttonLabel,
                icon: Icon(
                  _spec.kind == AppFileKind.pdf
                      ? Icons.upload_file_rounded
                      : Icons.add_photo_alternate_outlined,
                  size: 20.0,
                ),
                options: FFButtonOptions(
                  height: 48.0,
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  color: theme.secondaryBackground,
                  iconColor: theme.primaryText,
                  textStyle: theme.titleSmall.override(
                    color: theme.primaryText,
                    fontWeight: FontWeight.w600,
                  ),
                  elevation: 0.0,
                  borderSide: BorderSide(
                    color: widget.accentColor ?? theme.primary,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(12.0),
                ),
              ),
              if (showRemove)
                FFButtonWidget(
                  key: const ValueKey('appFileUploadRemove'),
                  onPressed: () {
                    if (_working) return;
                    setState(() => _error = null);
                    widget.onRemove!();
                  },
                  showLoadingIndicator: false,
                  text: _spec.removeLabel!,
                  icon: const Icon(Icons.delete_outline_rounded, size: 20.0),
                  options: FFButtonOptions(
                    height: 48.0,
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    color: theme.secondaryBackground,
                    iconColor: theme.error,
                    textStyle: theme.titleSmall.override(
                      color: theme.error,
                      fontWeight: FontWeight.w600,
                    ),
                    elevation: 0.0,
                    borderSide: BorderSide(color: theme.alternate),
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                ),
            ],
          ),
        ],
      ],
    );

    if (widget.shakeKey != null) {
      block = AppShakeTarget(key: widget.shakeKey, child: block);
    }
    return block;
  }

  Widget _buildPreview(BuildContext context, FlutterFlowTheme theme) {
    if (!_hasFile) {
      if (widget.locked) {
        return Text(
          '-',
          key: const ValueKey('appFileUploadNone'),
          style: theme.bodyMedium.override(color: theme.secondaryText),
        );
      }
      return _EmptyBox(preview: _spec.preview, kind: _spec.kind);
    }
    return _isPdf
        ? _PdfPreview(
            url: _url,
            bytes: _url == null ? _localBytes : null,
            name: widget.localFile?.originalFilename,
            inlineHeight: _spec.preview.pdfInlineHeight,
          )
        : _ImagePreview(
            url: _url,
            bytes: _url == null ? _localBytes : null,
            preview: _spec.preview,
          );
  }
}

class _UploadingBar extends StatelessWidget {
  const _UploadingBar({this.text});

  final String? text;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return ConstrainedBox(
      key: const ValueKey('appFileUploadUploading'),
      constraints: const BoxConstraints(maxWidth: 320.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4.0),
            child: LinearProgressIndicator(
              minHeight: 4.0,
              color: theme.primary,
              backgroundColor: theme.alternate,
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            text ?? 'Uploading...',
            style: theme.bodySmall.override(color: theme.secondaryText),
          ),
        ],
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  const _EmptyBox({required this.preview, required this.kind});

  final AppUploadPreview preview;
  final AppFileKind kind;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final icon = Icon(preview.emptyIcon, size: 32.0, color: theme.tertiary);
    if (preview.circle) {
      return Container(
        key: const ValueKey('appFileUploadEmpty'),
        width: preview.height,
        height: preview.height,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: theme.primaryBackground,
          border: Border.all(color: theme.alternate, width: 2.0),
        ),
        child: Center(child: icon),
      );
    }
    final hint = switch (kind) {
      AppFileKind.image => 'Image file',
      AppFileKind.pdf => 'PDF file',
      AppFileKind.imageOrPdf => 'Image or PDF file',
    };
    return Container(
      key: const ValueKey('appFileUploadEmpty'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 16.0),
      decoration: BoxDecoration(
        color: theme.primaryBackground,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: theme.alternate),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(height: 6.0),
          Text(
            'No file yet · $hint',
            textAlign: TextAlign.center,
            style: theme.bodySmall.override(color: theme.secondaryText),
          ),
        ],
      ),
    );
  }
}

Widget _networkImage(String url, BoxFit fit) {
  final builder = debugAppUploadNetworkImageBuilder;
  if (builder != null) return builder(url, fit);
  return CachedNetworkImage(
    imageUrl: getCORSProxyUrl(url),
    fit: fit,
    fadeInDuration: Duration.zero,
    fadeOutDuration: Duration.zero,
    errorWidget: (context, _, __) => Center(
      child: Icon(
        Icons.broken_image_outlined,
        color: FlutterFlowTheme.of(context).secondaryText,
      ),
    ),
  );
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({this.url, this.bytes, required this.preview});

  final String? url;
  final Uint8List? bytes;
  final AppUploadPreview preview;

  Widget _image(BoxFit fit) => url != null
      ? _networkImage(url!, fit)
      : Image.memory(bytes!, fit: fit, gaplessPlayback: true);

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final size = preview.circle
        ? SizedBox(
            width: preview.height,
            height: preview.height,
            child: _image(BoxFit.cover),
          )
        : SizedBox(
            width: preview.width,
            height: preview.height,
            child: _image(preview.fit),
          );
    final clipped = preview.circle
        ? Container(
            padding: const EdgeInsets.all(2.0),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: theme.alternate, width: 2.0),
            ),
            child: ClipOval(child: size),
          )
        : ClipRRect(borderRadius: BorderRadius.circular(12.0), child: size);
    return Semantics(
      button: true,
      label: 'Open image',
      child: InkWell(
        key: const ValueKey('appFileUploadImage'),
        borderRadius: BorderRadius.circular(preview.circle ? 999.0 : 12.0),
        onTap: () => Navigator.push(
          context,
          PageTransition(
            type: PageTransitionType.fade,
            child: FlutterFlowExpandedImageView(
              image: _image(BoxFit.contain),
              allowRotation: false,
              useHeroAnimation: false,
            ),
          ),
        ),
        child: clipped,
      ),
    );
  }
}

/// File name shown on the PDF tile.
@visibleForTesting
String appUploadFileName(String? url, String? localName) {
  if (url != null) {
    final segments = Uri.tryParse(url)?.pathSegments ?? const <String>[];
    // pathSegments are already decoded; decoding again throws on a literal
    // '%' (e.g. "100%25.pdf"), which would crash the PDF tile.
    if (segments.isNotEmpty && segments.last.isNotEmpty) return segments.last;
  }
  if (localName != null && localName.isNotEmpty) return localName;
  return 'PDF file';
}

class _PdfPreview extends StatelessWidget {
  const _PdfPreview({this.url, this.bytes, this.name, this.inlineHeight});

  final String? url;
  final Uint8List? bytes;
  final String? name;
  final double? inlineHeight;

  Widget _viewer({double? height}) => url != null
      ? FlutterFlowPdfViewer(networkPath: url, height: height)
      : FlutterFlowPdfViewer(fileBytes: bytes, height: height);

  Future<void> _open(BuildContext context) => showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final theme = FlutterFlowTheme.of(dialogContext);
          final screen = MediaQuery.sizeOf(dialogContext);
          return Dialog(
            backgroundColor: theme.secondaryBackground,
            insetPadding: const EdgeInsets.all(16.0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22.0),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 720.0,
                maxHeight: screen.height * 0.85,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 8.0, 8.0, 16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            appUploadFileName(url, name),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.titleSmall.override(
                              color: theme.primaryText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          icon: Icon(Icons.close_rounded,
                              color: theme.primaryText),
                          onPressed: () => Navigator.pop(dialogContext),
                        ),
                      ],
                    ),
                    Flexible(
                      child: SizedBox(
                        height: screen.height * 0.7,
                        child: _viewer(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const ValueKey('appFileUploadPdf'),
          padding: const EdgeInsets.fromLTRB(12.0, 8.0, 4.0, 8.0),
          decoration: BoxDecoration(
            color: theme.primaryBackground,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: theme.alternate),
          ),
          child: Row(
            children: [
              Icon(Icons.picture_as_pdf_outlined, color: theme.tertiary),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(
                  appUploadFileName(url, name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodyMedium.override(
                    color: theme.primaryText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              TextButton(
                key: const ValueKey('appFileUploadPdfView'),
                onPressed: () => _open(context),
                child: Text(
                  'View',
                  style: theme.bodyMedium.override(
                    color: theme.tertiary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (inlineHeight != null) ...[
          const SizedBox(height: 10.0),
          ClipRRect(
            borderRadius: BorderRadius.circular(12.0),
            child: _viewer(height: inlineHeight),
          ),
        ],
      ],
    );
  }
}
