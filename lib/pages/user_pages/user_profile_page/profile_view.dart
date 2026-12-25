import '/components/app_list_row.dart';
import '/components/app_page.dart';
import '/components/event_visuals.dart';
import '/components/push_reminder.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Shows that the latest build is live. Raised before every deploy with
/// `dart run tool/bump_version_text.dart` (user 2026-12-26); don't read it from
/// package_info.
const kProfileVersionText = 'v 1.0.3_B7.25';

/// The Profile page's layout on the shared page template (2026-12-26); for
/// drivers and scrutineers. The page passes the user and the actions.
class ProfileView extends StatelessWidget {
  const ProfileView({
    super.key,
    required this.name,
    required this.email,
    required this.photoUrl,
    required this.showNotifications,
    required this.onBack,
    required this.onEditProfile,
    required this.onSupport,
    required this.onPrivacyPolicy,
    required this.onLogOut,
    required this.onDeleteAccount,
  });

  final String name;
  final String email;
  final String photoUrl;

  /// Notifications row: drivers, on phones with push only.
  final bool showNotifications;

  final VoidCallback onBack;
  final VoidCallback onEditProfile;
  final VoidCallback onSupport;
  final VoidCallback onPrivacyPolicy;
  final Future<void> Function() onLogOut;
  final VoidCallback onDeleteAccount;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return AppPage(
      title: 'Profile',
      onBack: onBack,
      children: [
        ProfileIdentityCard(name: name, email: email, photoUrl: photoUrl),
        const AppSectionHeading('Your Account'),
        AppListCard(
          rows: [
            AppListRow(
              icon: Icons.account_circle_outlined,
              label: 'Edit Profile',
              onTap: onEditProfile,
            ),
            if (showNotifications) const PushSettingsRow(),
          ],
        ),
        // Wraps under the heading at large text sizes.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12.0,
          children: [
            const AppSectionHeading('App Settings'),
            Text(
              kProfileVersionText,
              style: theme.bodySmall
                  .override(color: theme.secondaryText, letterSpacing: 0.0),
            ),
          ],
        ),
        AppListCard(
          rows: [
            AppListRow(
              icon: Icons.help_outline_rounded,
              label: 'Support',
              onTap: onSupport,
            ),
            AppListRow(
              icon: Icons.privacy_tip_outlined,
              label: 'Privacy Policy',
              onTap: onPrivacyPolicy,
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: EventButton(
            text: 'Log Out',
            kind: EventButtonKind.primary,
            onPressed: onLogOut,
          ),
        ),
        Center(
          child: TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48.0, 48.0)),
            onPressed: onDeleteAccount,
            child: Text(
              'Delete Account',
              style: theme.titleSmall
                  .override(color: theme.error, letterSpacing: 0.0),
            ),
          ),
        ),
      ],
    );
  }
}

/// Photo, name and email.
class ProfileIdentityCard extends StatelessWidget {
  const ProfileIdentityCard({
    super.key,
    required this.name,
    required this.email,
    required this.photoUrl,
  });

  final String name;
  final String email;
  final String photoUrl;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    String orDash(String text) => text.trim().isEmpty ? '-' : text.trim();
    // No photo, still loading or broken link.
    final noPhoto = ColoredBox(
      color: theme.primary.withValues(alpha: 0.2),
      child: Center(
        child: Icon(Icons.person_rounded, color: theme.tertiary, size: 40.0),
      ),
    );
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 76.0,
            height: 76.0,
            padding: const EdgeInsets.all(2.0),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: theme.alternate, width: 2.0),
            ),
            child: ClipOval(
              child: photoUrl.trim().isEmpty
                  ? noPhoto
                  : CachedNetworkImage(
                      imageUrl: getCORSProxyUrl(photoUrl),
                      fit: BoxFit.cover,
                      placeholder: (_, __) => noPhoto,
                      errorWidget: (_, __, ___) => noPhoto,
                    ),
            ),
          ),
          const SizedBox(width: 16.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  orDash(name),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.titleLarge.override(
                    font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                    color: theme.primaryText,
                    fontSize: 20.0,
                    letterSpacing: 0.0,
                    fontWeight: FontWeight.w600,
                    lineHeight: 1.25,
                  ),
                ),
                const SizedBox(height: 4.0),
                Text(
                  orDash(email),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodyMedium.override(
                    font: GoogleFonts.inter(fontWeight: FontWeight.w500),
                    color: theme.secondaryText,
                    letterSpacing: 0.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
