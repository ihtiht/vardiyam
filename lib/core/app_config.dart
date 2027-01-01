/// Uygulama genel ayarları ve GitHub güncelleme adresi.
class AppConfig {
  static const String appName = 'Vardiyam';
  static const String fallbackVersion = '1.0.0';

  /// GitHub deponuzu oluşturduktan sonra buraya "kullanici_adi/repo_adi" yazın.
  /// Örn: 'ahmetyilmaz/vardiyam'
  /// GitHub Actions ile release yayınlandığında Android uygulaması buradan güncellenir.
  static const String githubRepo = 'ihtiht/vardiyam';

  static const String githubReleasesApi =
      'https://api.github.com/repos/$githubRepo/releases/latest';

  static bool get isGithubConfigured =>
      githubRepo.isNotEmpty && !githubRepo.contains('KULLANICI_ADI');

  /// Referans tarih: 1 Ocak 2027 (doğrulanmış 12/24 - 12/48 başlangıcı)
  /// B: Gündüz (08:00-20:00), D: Gece (20:00-08:00), C: Gece Çıkışı, A: Tam Tatil
  static final DateTime anchorDateUtc = DateTime.utc(2027, 1, 1);
}
