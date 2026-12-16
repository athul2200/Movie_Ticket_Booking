import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

final Uri _adminPortalUri = Uri.parse('https://movies-admin.netlify.app/');

Future<bool> launchMovixAdminPortal() async {
  try {
    return await launchUrl(
      _adminPortalUri,
      mode: LaunchMode.externalApplication,
    );
  } catch (error, stackTrace) {
    debugPrint('Could not launch Movix Admin portal: $error\n$stackTrace');
    return false;
  }
}
