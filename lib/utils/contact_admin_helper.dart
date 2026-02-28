import 'package:url_launcher/url_launcher.dart';

class ContactAdminHelper {
  static Future<void> sendProfileUpdateEmail({
    required String name,
    required String email,
  }) async {
    final subject = Uri.encodeComponent('Profile Update Request');
    final body = Uri.encodeComponent(
      'Hello Admin,\n\n'
      'I would like to request an update to my account details.\n\n'
      'User Name: $name\n'
      'User Email: $email\n\n'
      'Thank you.',
    );

    final Uri emailUri = Uri.parse(
      'mailto:helplink.helpdesk@gmail.com?subject=$subject&body=$body',
    );

    if (!await launchUrl(
      emailUri,
      mode: LaunchMode.externalApplication,
    )) {
      throw 'Could not open email client';
    }
  }
}
