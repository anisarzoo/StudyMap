import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_info.dart';
import '../../../shared/widgets/app_ui.dart';

class HelpAndFeedbackScreen extends StatelessWidget {
  const HelpAndFeedbackScreen({super.key});

  Future<void> _launchURL(BuildContext context, String urlString) async {
    try {
      final Uri url = Uri.parse(urlString);
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open link.')),
          );
        }
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Action not supported on this device.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Feedback')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          const AppSectionLabel('Guides'),
          AppListGroup(
            children: [
              AppListRow(
                icon: Icons.article_outlined,
                title: 'How to use StudyMap',
                onTap: () => _launchURL(context, AppInfo.helpUrl),
              ),
              AppListRow(
                icon: Icons.sync_rounded,
                title: 'Backup & restore',
                onTap: () => _launchURL(context, AppInfo.backupHelpUrl),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const AppSectionLabel('Contact'),
          AppListGroup(
            children: [
              AppListRow(
                icon: Icons.email_outlined,
                title: 'Email Support',
                subtitle: AppInfo.supportEmail,
                onTap: () => _launchURL(
                  context,
                  'mailto:${AppInfo.supportEmail}?subject=StudyMap%20Support',
                ),
              ),
              AppListRow(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'Send Feedback',
                subtitle: 'Report a bug or suggest a feature',
                onTap: () => _launchURL(
                  context,
                  'mailto:${AppInfo.supportEmail}?subject=StudyMap%20Feedback',
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const AppSectionLabel('About'),
          AppListGroup(
            children: [
              AppListRow(
                icon: Icons.language_rounded,
                title: 'Zillica Website',
                subtitle: 'zillica.in',
                onTap: () => _launchURL(context, AppInfo.parentWebsiteUrl),
              ),
              AppListRow(
                icon: Icons.privacy_tip_outlined,
                title: 'Privacy Policy',
                onTap: () => _launchURL(context, AppInfo.privacyPolicyUrl),
              ),
              AppListRow(
                icon: Icons.star_outline_rounded,
                title: 'Rate on Google Play',
                onTap: () => _launchURL(context, AppInfo.playStoreUrl),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
