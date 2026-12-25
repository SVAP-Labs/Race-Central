// Raises the version text on the Profile page; run it once before EVERY deploy
// (web or store), then commit (user 2026-12-26):
//
//   dart run tool/bump_version_text.dart
//
// `v 1.0.3_B7.25` -> `v 1.0.4_B7.26`: the app version comes from pubspec.yaml,
// the number after the last dot goes up by one. The new text on the page shows
// that the latest build is live. Change the "7" by hand when wanted.

import 'dart:io';

const _pubspec = 'pubspec.yaml';
const _page = 'lib/pages/user_pages/user_profile_page/profile_view.dart';

final _text = RegExp(r"(?<=kProfileVersionText = ')[^']*(?=')");

/// The next text after [current] for the pubspec version (`1.0.4+14`).
/// Throws a [FormatException] when either has an unknown shape.
String nextVersionText(String current, String pubspecVersion) {
  final build = RegExp(r'^v \d+\.\d+\.\d+_B(\d+)\.(\d+)$').firstMatch(current);
  final version =
      RegExp(r'^(\d+\.\d+\.\d+)(\+\d+)?$').firstMatch(pubspecVersion.trim());
  if (build == null || version == null) {
    throw FormatException('Unexpected version: "$current", "$pubspecVersion"');
  }
  return 'v ${version[1]}_B${build[1]}.${int.parse(build[2]!) + 1}';
}

/// Version line of a pubspec.yaml ('' when missing).
String pubspecVersionOf(String pubspec) =>
    RegExp(r'^version:[ \t]*(\S+)', multiLine: true).firstMatch(pubspec)?[1] ??
    '';

/// [source] with its version text raised, and the texts before and after.
(String source, String from, String to) bumpSource(
    String source, String pubspec) {
  final matches = _text.allMatches(source).toList();
  if (matches.length != 1) {
    throw FormatException('kProfileVersionText found ${matches.length} times');
  }
  final from = matches.single[0]!;
  final to = nextVersionText(from, pubspecVersionOf(pubspec));
  return (
    source.replaceRange(matches.single.start, matches.single.end, to),
    from,
    to
  );
}

void main() {
  final page = File(_page);
  final (source, from, to) =
      bumpSource(page.readAsStringSync(), File(_pubspec).readAsStringSync());
  page.writeAsStringSync(source);
  stdout.writeln('Profile version text: $from -> $to');
}
