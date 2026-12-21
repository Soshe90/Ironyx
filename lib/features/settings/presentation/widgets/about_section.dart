import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, PlatformException;
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/support_links.dart';
import '../../../../core/diagnostics/error_log.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/services/data_export_service.dart' show kAppVersion;

/// Version, privacy policy, support contact, open-source licenses, and
/// exercise-data attribution.
///
/// The exercise catalogue (free-exercise-db, public domain) owes no
/// attribution under its licence — see `ASSETS-LICENSE.md` — but crediting
/// it here costs one card and is the honest thing to do regardless. The
/// "Open-source licenses" tile opens Flutter's own `showLicensePage`, which
/// already lists every package dependency's licence automatically; the one
/// thing it does not know about is bundled data rather than a package, which
/// is why the exercise catalogue also gets its own tile and its own
/// `LicenseRegistry` entry (registered once, in `main.dart`).
class AboutSection extends StatelessWidget {
  const AboutSection({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return Column(
      children: <Widget>[
        // Shown here because the section's subtitle promises it: until
        // 2026-12-01 the number was only inside the licences page.
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: Text(l10n.settingsVersionTitle),
          trailing: Text(
            kAppVersion,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        ListTile(
          leading: const Icon(Icons.privacy_tip_outlined),
          title: Text(l10n.settingsPrivacyPolicyTitle),
          subtitle: Text(l10n.settingsPrivacyPolicySubtitle),
          onTap: () => _open(
            context,
            SupportLinks.privacyPolicy,
            failure: l10n.settingsExerciseCreditsOpenFailed,
          ),
        ),
        ListTile(
          leading: const Icon(Icons.mail_outline),
          title: Text(l10n.settingsContactTitle),
          // The address itself: still usable with no mail app installed.
          subtitle: const Text(SupportLinks.email),
          onTap: () => _open(
            context,
            SupportLinks.mailto(appVersion: kAppVersion),
            failure: l10n.settingsContactOpenFailed(SupportLinks.email),
          ),
        ),
        // The on-device error log (decided 2026-12-21): copied, never sent,
        // so the user chooses whether we see it.
        ListTile(
          leading: const Icon(Icons.bug_report_outlined),
          title: Text(l10n.settingsDiagnosticsTitle),
          subtitle: Text(l10n.settingsDiagnosticsSubtitle),
          onTap: () => _copyDiagnostics(context),
        ),
        ListTile(
          leading: const Icon(Icons.fitness_center_outlined),
          title: Text(l10n.settingsExerciseCreditsTitle),
          subtitle: Text(l10n.settingsExerciseCreditsSubtitle),
          onTap: () => _showExerciseCredits(context),
        ),
        ListTile(
          leading: const Icon(Icons.description_outlined),
          title: Text(l10n.settingsLicensesTitle),
          subtitle: Text(l10n.settingsLicensesSubtitle),
          onTap: () => showLicensePage(
            context: context,
            applicationName: l10n.appTitle,
            applicationVersion: kAppVersion,
          ),
        ),
      ],
    );
  }

  Future<void> _copyDiagnostics(BuildContext context) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String copied = context.l10n.settingsDiagnosticsCopied;
    final String header = <String>[
      'Liftanium $kAppVersion',
      'System: ${kIsWeb ? 'web' : '${Platform.operatingSystem} '
          '${Platform.operatingSystemVersion}'}',
      'Language: ${Localizations.localeOf(context).languageCode}',
      'Copied: ${DateTime.now().toUtc().toIso8601String()}',
    ].join('\n');
    final ErrorLog? log = ErrorLog.instance;
    final String text = log == null
        ? '$header\nNo error log in this build.\n'
        : log.report(header: header);
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(SnackBar(content: Text(copied)));
  }

  Future<void> _showExerciseCredits(BuildContext context) async {
    final AppLocalizations l10n = context.l10n;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.settingsExerciseCreditsTitle),
        content: Text(l10n.settingsExerciseCreditsBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => _open(
              context,
              Uri.parse('https://github.com/yuhonas/free-exercise-db'),
              failure: l10n.settingsExerciseCreditsOpenFailed,
            ),
            child: Text(l10n.settingsExerciseCreditsViewSource),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.actionOk),
          ),
        ],
      ),
    );
  }

  /// Opens [uri] outside the app, or says [failure] when nothing can.
  Future<void> _open(
    BuildContext context,
    Uri uri, {
    required String failure,
  }) async {
    bool launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      // Some platforms throw instead of returning false, for example for a
      // mail link with no mail app.
    }
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failure)),
      );
    }
  }
}
