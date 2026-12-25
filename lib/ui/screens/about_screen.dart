import 'package:material_ui/material_ui.dart';

import '../../app/app_version.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// About and licences (section 14.2). No manufacturer names or logos.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AboutScreen()));

  static void openLicences(BuildContext context) {
    final l10n = context.l10n;
    showLicensePage(
      context: context,
      applicationName: l10n.appTitle,
      applicationVersion: l10n.aboutVersion(appVersion, appBuild),
      applicationLegalese: l10n.aboutCopyright(copyrightYear, copyrightHolder),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final version = l10n.aboutVersion(appVersion, appBuild);
    final legalese = l10n.aboutCopyright(copyrightYear, copyrightHolder);
    return Scaffold(
      key: AppKeys.screenAbout,
      appBar: AppBar(title: Text(l10n.about)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(Icons.speaker_group_outlined, size: 48, color: t.accent),
          const SizedBox(height: 12),
          Text(
            l10n.appTitle,
            textAlign: TextAlign.center,
            style: AppText.screenTitle.copyWith(color: t.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.aboutDescription,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: t.textSecondary),
          ),
          const SizedBox(height: 16),
          Text(
            appPreRelease ? '$version · ${l10n.aboutPreRelease}' : version,
            key: AppKeys.aboutVersion,
            textAlign: TextAlign.center,
            style: AppText.value.copyWith(color: t.textPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            legalese,
            key: AppKeys.aboutCopyright,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: t.textPrimary),
          ),
          const SizedBox(height: 24),
          Center(
            child: OutlinedButton.icon(
              key: AppKeys.aboutLicences,
              icon: const Icon(Icons.description_outlined),
              label: Text(l10n.aboutLicences),
              // Flutter's licence page lists every registered licence: the
              // SDK, the packages and the bundled fonts (NOTICE).
              onPressed: () => openLicences(context),
            ),
          ),
        ],
      ),
    );
  }
}
