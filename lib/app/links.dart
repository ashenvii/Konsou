const _repository = 'https://github.com/ashenvii/Konsou';

/// The pages Konsou opens in the browser.
abstract final class Links {
  static final repository = Uri.parse(_repository);
  static final releases = Uri.parse('$_repository/releases');
  static final report = Uri.parse('$_repository/issues/new/choose');
  static final privacy = Uri.parse(
    'https://ashenvii.github.io/Konsou/privacy.html',
  );

  /// [page] as people write it, without the https.
  static String formatAddress(Uri page) => '${page.host}${page.path}';

  /// Where a donation is made. Konsou never sees the payment.
  static final kofi = Uri.parse('https://ko-fi.com/ashenvii_michealwarren');
}
