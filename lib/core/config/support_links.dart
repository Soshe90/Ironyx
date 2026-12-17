/// Where a user goes for the privacy policy and for help.
///
/// Google Play asks for the policy inside the app as well as in Play
/// Console. Both values are also written in `docs/PRIVACY_POLICY.md`, the
/// page the link opens, and `support_links_test.dart` holds them together.
abstract final class SupportLinks {
  static final Uri privacyPolicy =
      Uri.parse('https://soshe90.github.io/Ironyx/privacy/');

  static const String email = 'mustafa.salih15@gmail.com';

  /// A new message to [email]. The version is in the subject because it is
  /// the first thing to ask about any problem; nothing else is filled in.
  static Uri mailto({required String appVersion}) => Uri.parse(
        // Not `queryParameters`: that encodes a space as "+", which mail
        // apps show as a plus sign.
        'mailto:$email?subject=${Uri.encodeComponent('Liftanium $appVersion')}',
      );
}
