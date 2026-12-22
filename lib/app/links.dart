const _repository = 'https://github.com/ashenvii/Konsou';

/// The pages About opens in the browser.
abstract final class Links {
  static final releases = Uri.parse('$_repository/releases');
  static final report = Uri.parse('$_repository/issues/new/choose');
  static final privacy = Uri.parse(
    'https://ashenvii.github.io/Konsou/privacy.html',
  );
}
