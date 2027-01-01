# Vardiyam

**12/24 – 12/48** (A, B, C, D) dörtlü vardiya düzeninde çalışanlar için çevrimdışı çalışan **Android Mobil Uygulama (APK)** ve **iPhone PWA (Web)** projesi.

## Referans Döngü (Doğrulanmış)
| Tarih | Gündüz (08:00–20:00) | Gece (20:00–08:00) | Gece Çıkışı | Tam Tatil |
| :--- | :---: | :---: | :---: | :---: |
| **31 Ara 2026** | D | C | A | B |
| **1 Oca 2027** | B | D | C | A |
| **2 Oca 2027** | A | B | D | C |
| **3 Oca 2027** | C | A | B | D |

---

## Özellikler
- **%100 Çevrimdışı:** Takvim, sorgulayıcı, notlar ve alarmlar internet olmadan çalışır.
- **Esnek Akıllı Alarm (Android):** Sabit/varsayılan alarm saati yoktur. Kullanıcı gündüz ve gece nöbeti için ayrı ayrı **15, 20, 30, 40, 45, 50, 60, 75, 90, 120 dk kala** veya sürgü ile **10–180 dk (3 saat) öncesine kadar** seçebilir. Gece çıkışı ve tam tatil günlerinde alarm çalmaz.
- **iPhone (PWA) & Takvim Aktarımı:** 6 aylık nöbetleri ve seçilen alarm sürelerini **`.ics`** olarak Apple Takvim / Google Takvim'e tek tuşla aktarır.
- **İleri Tarih Sorgulayıcı, Boş Hafta Sonu Bulucu, Vardiya Karşılaştırma:** Arkadaşınızın vardiyasıyla ortak boş günleri anında gösterir.
- **Takas / İzin / Rapor / Not Kaydı:** Her gün için cihazda saklanan özel notlar.
- **Resmi & Dini Tatiller (2026–2029):** Yerleşik Türkiye tatil takvimi.
- **GitHub Releases Uygulama İçi Güncelleme:** Android uygulamasında *Alarm & Ayar → Güncelleme Kontrol Et* ile yeni APK indirip doğrudan kurulum ekranını açar.

---

## Kurulum & GitHub ile Otomatik Derleme

Bilgisayarınızda Flutter kurulu olmasına gerek yoktur; **GitHub Actions** sizin yerinize APK ve iPhone PWA'yı bulutta otomatik derler.

### 1. GitHub deposu oluşturun ve dosyaları yükleyin
1. GitHub'da örn. `vardiyam` adında **Public** (herkese açık) bir depo oluşturun.
2. `lib/core/app_config.dart` dosyasındaki şu satırı kendi depo adresinizle değiştirin:
   ```dart
   static const String githubRepo = 'ihtiht/vardiyam';
   ```
3. Tüm proje dosyalarını depoya yükleyin (`git push` veya GitHub web arayüzünden).

### 2. Android APK & Uygulama İçi Güncelleme
- Depoya ilk sürüm etiketini gönderdiğinizde:
  ```bash
  git tag v1.0.0
  git push origin v1.0.0
  ```
- GitHub **Actions** otomatik olarak `Vardiyam.apk` dosyasını derler ve **Releases** sayfasında yayınlar.
- Yeni güncelleme çıkaracağınızda `pubspec.yaml` içindeki sürümü artırın (örn. `1.0.1+2`) ve yeni etiket gönderin:
  ```bash
  git tag v1.0.1
  git push origin v1.0.1
  ```
- Android kullanıcıları uygulamadan **Güncelleme Kontrol Et → Güncelle** diyerek doğrudan yeni sürümü kurar.

### 3. iPhone (PWA) Yayını
1. GitHub deponuzda **Settings → Pages → Build and deployment → Source: GitHub Actions** seçin.
2. `main` dalına her gönderimde PWA otomatik yayınlanır:
   `https://ihtiht.github.io/vardiyam/`
3. iPhone kullanıcıları bu adresi **Safari**'de açıp **Paylaş → Ana Ekrana Ekle** diyerek uygulama gibi kurar.
