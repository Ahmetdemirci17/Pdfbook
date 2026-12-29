<div align="center">

# Pdfbook

**Cihazınızdaki PDF kitapları Google Play Kitaplar benzeri, akıcı ve göz yormayan bir arayüzle okumanızı sağlayan tamamen çevrimdışı Flutter Android kitap okuyucu.**

[![Flutter](https://img.shields.io/badge/Flutter-3.14+-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3.14+-0175C2?style=flat-square&logo=dart&logoColor=white)](https://dart.dev/)
[![Shader](https://img.shields.io/badge/3D_Sayfa-paper__curl_GPU-8E44AD?style=flat-square)](#-özellikler)
[![Offline](https://img.shields.io/badge/Mod-100%25_Çevrimdışı-1E8449?style=flat-square)](#-özellikler)
[![Tests](https://img.shields.io/badge/Tests-14%2F14_Passing-22C55E?style=flat-square)](#-geliştirme-ve-doğrulama)

[APK İndir](#-apk-indir) · [Ekran Görüntüleri](#-ekran-görüntüleri) · [Özellikler](#-özellikler) · [Mimari](#-proje-mimarisi) · [Derleme](#-geliştirme-ve-doğrulama)

</div>

---

## APK İndir

En güncel Android APK sürümünü doğrudan **GitHub Releases** sayfasından indirebilirsiniz:

- **[En Son Sürüm (Releases)](https://github.com/Ahmetdemirci17/Pdfbook/releases/latest)**

### Android Kurulum
1. `Pdfbook-v2.0.0-universal.apk` dosyasını telefonunuza indirin.
2. Dosyaya dokunarak yüklemeyi başlatın (gerekirse tarayıcı/dosya yöneticiniz için *"Bilinmeyen kaynaklardan uygulama yükleme"* iznini onaylayın).
3. İndirdiğiniz PDF kitapları **PDF Ekle** butonuyla kitaplığa ekleyebilir veya Dosyalar uygulamasından **"Pdfbook ile Aç"** seçeneğini kullanabilirsiniz.

---

## Ekran Görüntüleri

<div align="center">

| Kitaplık (Açık Tema) | Kitaplık (Karanlık Tema) | Görünüm & Okuma Işığı | Ayarlar & Okuma Özeti |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/library-light.png" alt="Pdfbook Açık Tema Kitaplık" width="210" /> | <img src="docs/screenshots/library-dark.png" alt="Pdfbook Karanlık Tema Kitaplık" width="210" /> | <img src="docs/screenshots/appearance-sheet.png" alt="Görünüm ve Okuma Işığı Paneli" width="210" /> | <img src="docs/screenshots/settings.png" alt="Pdfbook Ayarlar" width="210" /> |

</div>

---

## Özellikler

### Yenilikler (v2.0.0)
- **Parmak Takipli Kitap Sayfası Çevirme (`>%50` Eşiği):** Sağdan sola (veya soldan sağa) sürüklediğinizde sayfa parmağınızı 1:1 takip eder; yarısını geçip bırakınca akıcı şekilde çevrilir, yarının altında bırakınca geri kapanır. Çift dokunma ve 2 parmakla yakınlaştırma ile tek parmak sürükleme çakışması tamamen giderildi.
- **Günlük Sayfa Hedefi & Seri Takibi:** Ayarlanabilir günlük sayfa hedefi (`5 – 200`, varsayılan `20 sayfa/gün`), animasyonlu ilerleme halkası, ardışık okuma serisi ve okuyucu HUD içi canlı hedef rozeti.
- **Okuma Zamanı Grafiği & İstatistikler:** `7 Gün / 30 Gün` ve `Süre (dk) / Sayfa` geçişli, dokunmatik çubuk incelemeli etkileşimli grafik ve SQLite günlük agregasyon veritabanı (`v2`).
- **Profesyonel Editoryal UI/UX:** *Warm Paper & Ink* (Açık) ve *Obsidian Studio* (Karanlık) temalar, 4 sekmeli düzen (`Ana Sayfa · Kitaplık · İstatistik · Ayarlar`) ve 8 edebi cilt paletli otomatik kitap kapağı üreticisi.

### 4 Sayfa Çevirme Animasyonu

| Mod | Açıklama |
| :--- | :--- |
| **3D Kıvrım** *(Varsayılan)* | `paper_curl` GPU shader destekli, parmağınızı 1:1 takip eden ve `>%50` eşikli kitap sayfası kıvrımı |
| **Kaydırma** | Akıcı yatay sayfa geçişi |
| **Solma** | Düşük hareket tercih edenler için yumuşak çapraz geçiş |
| **Dikey** | Makale ve ders notları için kesintisiz dikey akış |

### 5 PDF Sayfa Rengi & Okuma Işığı Motoru

| Sayfa Rengi | Görünüm | Kullanım |
| :--- | :--- | :--- |
| **Gündüz** | Beyaz zemin, yüksek kontrast siyah metin | Gün ışığında net okuma |
| **Krem** | Yumuşak sıcak kağıt tonu | Uzun süreli gündüz okumaları |
| **Sepya** | Klasik sıcak parşömen tonu | Göz yorgunluğunu azaltma |
| **Karanlık** | Antrasit zemin üzerinde kırık beyaz metin | Akşam/oda ışığı okumaları |
| **AMOLED** | Tam siyah (`#000000`) zemin | Gece ve pil tasarrufu |

- **Okuma Işığı (Gece Işığı):** Mavi ışığı azaltan sıcak amber filtre, ayarlanabilir sıcaklık (`%0–%100`) ve **Otomatik gece ışığı** (`20:00 – 07:00`).
- **Parlaklık & Ekran Kontrolü:** Sistem parlaklığı veya özel parlaklık kaydırıcısı, ekstra karartma (`extraDim`) ve okurken ekranı açık tutma (`wakelock_plus`).
- **Akıllı Kitaplık:** *Okumaya Devam Et* kartı, ızgara/liste görünümü, canlı arama, favoriler filtresi, okunan sayfa/süre istatistikleri ve yer imi yönetimi (`sqflite`).
- **Uygulama Geneli Tema:** Material 3 **Sistem / Açık / Karanlık** temaları.

---

## Proje Mimarisi

```text
Pdfbook/
├── docs/screenshots/                         # Mobil ekran görüntüleri
├── lib/
│   ├── main.dart                             # Uygulama giriş noktası ve kontrolcü bağlantıları
│   ├── controllers/
│   │   ├── library_controller.dart           # Kitaplık durumu, arama, filtre ve sıralama
│   │   ├── reader_controller.dart            # Aktif PDF oturumu, benzersiz sayfa ve 30sn auto-flush
│   │   ├── reading_stats_controller.dart     # Günlük istatistikler, seri ve 7G/30G seriler
│   │   └── settings_controller.dart          # Kalıcı tema, günlük hedef, ışık ve animasyon tercihleri
│   ├── data/
│   │   ├── book_storage_service.dart         # PDF dosya kopyalama ve kapak önbelleği
│   │   ├── database_helper.dart              # sqflite v2 (books, bookmarks, daily_reading_stats)
│   │   └── pdf_page_cache.dart               # Hızlı sayfa önbellekleme motoru
│   ├── models/                               # Book, Bookmark, DailyReadingStat, ReaderSettings
│   ├── theme/
│   │   ├── app_theme.dart                    # Warm Paper & Ink / Obsidian Studio temaları
│   │   └── reading_light_engine.dart         # Renk matrisi ve gece ışığı hesaplama motoru
│   └── ui/
│       ├── analytics/                        # İstatistik ekranı (7G/30G grafik, KPI bento)
│       ├── home/                             # 4 sekmeli kabuk ve editoryal Ana Sayfa
│       ├── library/                          # Kitaplık ekranı ve kitap detay paneli
│       ├── reader/                           # InteractiveBookPageView, 2-parmak zoom ve HUD
│       ├── settings/settings_screen.dart     # Tema, günlük hedef, varsayılanlar
│       └── widgets/                          # BookCoverWidget, DailyGoalCard, ReadingTimeChartCard
└── test/                                     # Fizik, istatistik, model, ışık ve widget testleri
```

---

## Geliştirme ve Doğrulama

```bash
git clone https://github.com/Ahmetdemirci17/Pdfbook.git
cd Pdfbook
flutter pub get

# Statik analiz ve testler
flutter analyze
flutter test

# Android Release APK derleme
flutter build apk --release
```

---

## Teknoloji Yığını

| Katman | Teknoloji |
| :--- | :--- |
| **Çatı & Dil** | Flutter, Dart (`^3.14.0`), `material_ui` (`^1.1.0`) |
| **PDF & 3D Efekt** | `pdfx` (`^2.11.1`), `paper_curl` (`^0.1.0`) |
| **Depolama & Dosya** | `sqflite` (`^2.4.8`), `shared_preferences` (`^2.5.6`), `file_picker` (`^13.6.3`), `path_provider` (`^2.1.7`) |
| **Ekran & Ergonomi** | `screen_brightness` (`^2.1.12`), `wakelock_plus` (`^1.8.2`) |
