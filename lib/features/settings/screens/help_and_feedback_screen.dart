import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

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
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Help & Feedback',
          style: TextStyle(fontWeight: FontWeight.w500, fontSize: 20),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          _buildSectionTitle('FAQs'),
          _buildItem(
            context: context,
            icon: Icons.article_outlined,
            title: 'How to use StudyMap',
            onTap: () => _launchURL(context, 'https://studymap.app/help'),
          ),
          _buildItem(
            context: context,
            icon: Icons.sync_rounded,
            title: 'Backup & restoring your data',
            onTap: () => _launchURL(context, 'https://studymap.app/help/backup'),
          ),
          const SizedBox(height: 24),
          _buildSectionTitle('Contact Us'),
          _buildItem(
            context: context,
            icon: Icons.email_outlined,
            title: 'Email Support',
            subtitle: 'support@studymap.app',
            onTap: () => _launchURL(
              context,
              'mailto:support@studymap.app?subject=StudyMap%20Support',
            ),
          ),
          _buildItem(
            context: context,
            icon: Icons.chat_bubble_outline_rounded,
            title: 'Send Feedback',
            subtitle: 'Tell us what you think',
            onTap: () => _launchURL(
              context,
              'mailto:support@studymap.app?subject=StudyMap%20Feedback',
            ),
          ),
          const SizedBox(height: 24),
          _buildSectionTitle('Community'),
          _buildItem(
            context: context,
            icon: Icons.forum_outlined,
            title: 'Join our Discord',
            onTap: () => _launchURL(context, 'https://discord.gg/studymap'),
          ),
          _buildItem(
            context: context,
            icon: Icons.star_outline_rounded,
            title: 'Rate on Google Play',
            onTap: () => _launchURL(
              context,
              'https://play.google.com/store/apps/details?id=com.studymap.studymap',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8.0, bottom: 8.0, top: 8.0),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 16),
        ),
        subtitle: subtitle != null
            ? Text(subtitle, style: const TextStyle(fontSize: 13))
            : null,
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
