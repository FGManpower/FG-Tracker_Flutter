import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/app/config/web_l10n.dart';
import 'package:fgtracker/app/config/web_theme.dart';

class WebComingSoonFeature {
  const WebComingSoonFeature({
    required this.l10nKey,
    required this.icon,
  });

  final String l10nKey;
  final IconData icon;

  static const WebComingSoonFeature status = WebComingSoonFeature(
    l10nKey: 'status',
    icon: Icons.motion_photos_on_rounded,
  );
  static const WebComingSoonFeature chats = WebComingSoonFeature(
    l10nKey: 'chats',
    icon: Icons.chat_bubble_rounded,
  );
  static const WebComingSoonFeature calls = WebComingSoonFeature(
    l10nKey: 'calls',
    icon: Icons.call_rounded,
  );
  static const WebComingSoonFeature plansAds = WebComingSoonFeature(
    l10nKey: 'plans_ads',
    icon: Icons.workspace_premium_rounded,
  );
  static const WebComingSoonFeature liveMap = WebComingSoonFeature(
    l10nKey: 'live_map',
    icon: Icons.location_on_rounded,
  );
  static const WebComingSoonFeature walkie = WebComingSoonFeature(
    l10nKey: 'walkie',
    icon: Icons.settings_input_antenna_rounded,
  );
  static const WebComingSoonFeature attendance = WebComingSoonFeature(
    l10nKey: 'attendance',
    icon: Icons.event_note_rounded,
  );
  static const WebComingSoonFeature safeZone = WebComingSoonFeature(
    l10nKey: 'safe_zone',
    icon: Icons.verified_user_rounded,
  );
  static const WebComingSoonFeature generic = WebComingSoonFeature(
    l10nKey: 'coming_soon',
    icon: Icons.upcoming_rounded,
  );
}

/// Shared Coming Soon screen used by disabled navigation items, Home shortcuts,
/// and direct Coming Soon URLs. Makes zero API calls and opens zero sockets.
class WebComingSoonView extends StatelessWidget {
  const WebComingSoonView({
    super.key,
    required this.feature,
    this.onGoHome,
  });

  final WebComingSoonFeature feature;
  final VoidCallback? onGoHome;

  @override
  Widget build(BuildContext context) {
    final textPrimary = WebTheme.textPrimary(context);
    final textSecondary = WebTheme.textSecondary(context);

    return Scaffold(
      backgroundColor: WebTheme.scaffold(context),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
            decoration: BoxDecoration(
              color: WebTheme.card(context),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: WebTheme.border(context)),
              boxShadow: [
                BoxShadow(
                  color: WebTheme.primary.withValues(alpha: 0.12),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: ToggleThemeData.joinGroupGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: WebTheme.primary.withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Icon(feature.icon, size: 34, color: const Color(0xFFF2F0FF)),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: WebTheme.elevated(context),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: WebTheme.border(context)),
                  ),
                  child: Text(
                    WebL10n.tr(context, feature.l10nKey),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: WebTheme.isDark(context)
                          ? WebTheme.accent
                          : WebTheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  WebL10n.tr(context, 'coming_soon'),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  WebL10n.tr(context, 'coming_soon_desc'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: onGoHome ?? () => Get.offAllNamed('/Home_Screen'),
                  icon: const Icon(Icons.home_rounded, size: 18),
                  label: Text(
                    WebL10n.tr(context, 'go_to_home'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: WebTheme.primary,
                    foregroundColor: const Color(0xFFF2F0FF),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}
