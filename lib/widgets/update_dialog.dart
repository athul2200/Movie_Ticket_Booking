import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:booking/core/theme/app_theme.dart';

/// ============================================================
/// Update Dialog — Custom dialog for notifying users of new updates
/// ============================================================

class UpdateDialog extends StatelessWidget {
  final String currentVersion;
  final String latestVersion;
  final String updateMessage;
  final String apkUrl;

  const UpdateDialog({
    super.key,
    required this.currentVersion,
    required this.latestVersion,
    required this.updateMessage,
    required this.apkUrl,
  });

  /// Displays the dialog if not already open
  static Future<void> show(
    BuildContext context, {
    required String currentVersion,
    required String latestVersion,
    required String updateMessage,
    required String apkUrl,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return UpdateDialog(
          currentVersion: currentVersion,
          latestVersion: latestVersion,
          updateMessage: updateMessage,
          apkUrl: apkUrl,
        );
      },
    );
  }

  Future<void> _handleUpdate(BuildContext context) async {
    final Uri uri = Uri.parse(apkUrl);
    try {
      final bool launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not open update link: $apkUrl'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      } else {
        if (context.mounted) {
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error launching update: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: context.movixPalette.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: context.movixPalette.accent.withValues(alpha: 0.3),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: context.movixPalette.accent.withValues(alpha: 0.15),
              blurRadius: 24,
              spreadRadius: 2,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top Icon Badge ──
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      context.movixPalette.accent,
                      context.movixPalette.accentStrong,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: context.movixPalette.accent.withValues(alpha: 0.4),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.system_update_rounded,
                  color: context.movixPalette.onAccent,
                  size: 32,
                ),
              ),
            ),
            SizedBox(height: 20),

            // ── Title ──
            Center(
              child: Text(
                'New Update Available!',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: context.movixPalette.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                    ),
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(height: 8),

            // ── Version Badge ──
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: context.movixPalette.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: context.movixPalette.divider,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.new_releases_outlined,
                      size: 14,
                      color: context.movixPalette.accent,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'v$latestVersion',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: context.movixPalette.accent,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      ' (Installed: v$currentVersion)',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: context.movixPalette.textSecondary,
                            fontSize: 11,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 20),

            // ── Release Notes Box ──
            Text(
              "What's New:",
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.movixPalette.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            SizedBox(height: 8),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 120),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.movixPalette.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.movixPalette.divider),
              ),
              child: SingleChildScrollView(
                child: Text(
                  updateMessage.isNotEmpty
                      ? updateMessage
                      : 'New improvements and bug fixes are available.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.movixPalette.textSecondary,
                        height: 1.4,
                      ),
                ),
              ),
            ),
            SizedBox(height: 24),

            // ── Action Buttons ──
            Row(
              children: [
                // "Later" Button
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.movixPalette.textSecondary,
                      side: BorderSide(color: context.movixPalette.divider),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Later',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.movixPalette.textSecondary,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12),

                // "Update Now" Button
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _handleUpdate(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.movixPalette.accent,
                      foregroundColor: context.movixPalette.onAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 4,
                      shadowColor: context.movixPalette.accent.withValues(alpha: 0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.download_rounded,
                          size: 18,
                          color: context.movixPalette.onAccent,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Update Now',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: context.movixPalette.onAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
