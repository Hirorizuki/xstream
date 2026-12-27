class AppConfig {
  /// Super admin bawaan. Ikut diubah di firestore.rules dan
  /// supabase_schema.sql bila diganti.
  static const superAdminEmail = 'blood.demon.cry@gmail.com';

  static const String appName = 'XSTREAM';

  static const String _rawApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://sloth.go.altare.global',
  );

  static String get apiBaseUrl {
    final trimmed = _rawApiBaseUrl.trim();
    if (trimmed.isEmpty) {
      return 'https://sloth.go.altare.global';
    }
    final withScheme =
        trimmed.startsWith('http://') || trimmed.startsWith('https://')
            ? trimmed
            : 'https://$trimmed';
    return withScheme.endsWith('/')
        ? withScheme.substring(0, withScheme.length - 1)
        : withScheme;
  }

  static const String _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  static const String supabaseUrl = _supabaseUrl == ''
      ? 'https://YOUR_PROJECT.supabase.co'
      : _supabaseUrl;
  static const String supabaseAnonKey =
      _supabaseAnonKey == '' ? 'YOUR_SUPABASE_ANON_KEY' : _supabaseAnonKey;

  static String proxyImageUrl(String rawUrl, {String? title}) {
    final cleanUrl = rawUrl.trim();
    final cleanTitle = (title ?? '').trim();
    if (cleanUrl.isEmpty && cleanTitle.isEmpty) return '';

    final params = <String, String>{};
    if (cleanUrl.isNotEmpty) params['url'] = cleanUrl;
    if (cleanTitle.isNotEmpty) params['title'] = cleanTitle;

    final query = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');
    return '$apiBaseUrl/api/image?$query';
  }

  static String proxyStreamUrl(String rawUrl) =>
      '$apiBaseUrl/api/stream?url=${Uri.encodeComponent(rawUrl)}';
}
