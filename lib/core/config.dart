class AppConfig {
  static const String supabaseUrl = 'https://ujuzlfwfnvbxilvtlnaz.supabase.co';

  static const String supabaseAnonKey =
      'sb_publishable_zlWrdUIfPLaE24hIhWkJOA_niUB4RVH';

  static bool get isConfigured =>
      supabaseUrl.contains('supabase.co') &&
      supabaseAnonKey.startsWith('sb_publishable_');
}
