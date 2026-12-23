# Pdfbook

Cihazınıza indirdiğiniz PDF kitapları **Google Play Kitaplar** benzeri, akıcı ve göz yormayan bir arayüzle okuyabilmeniz için geliştirilmiş, **tamamen çevrimdışı** bir Flutter Android uygulaması.

## APK İndir

En güncel Android APK sürümünü doğrudan **Releases** sayfasından indirebilirsiniz:

- [En Son Sürüm (Releases)](https://github.com/Ahmetdemirci17/Pdfbook/releases/latest)

### Android Kurulum
1. `Pdfbook-v1.0.0-universal.apk` dosyasını telefonunuza indirin.
2. Dosyaya dokunarak yüklemeyi başlatın (gerekirse tarayıcı/dosya yöneticiniz için "Bilinmeyen kaynaklardan uygulama yükleme" iznini onaylayın).
3. İndirdiğiniz PDF kitapları uygulama içindeki **PDF Ekle** butonuyla kitaplığa ekleyebilir veya Dosyalar uygulamasından **"Pdfbook ile Aç"** seçeneğini kullanabilirsiniz.

## Özellikler

- **4 Sayfa Çevirme Animasyonu**
  - **3D Kıvrım (Varsayılan):** `paper_curl` GPU shader tabanlı, parmağınızı takip eden gerçekçi kağıt kıvrımı, sırt fiziği, arka yüzde hafif mürekkep geçirgenliği ve yumuşak gölgeler.
  - **Kaydırma:** Yatay akıcı sayfa geçişi.
  - **Solma:** Düşük hareket tercih edenler için yumuşak çapraz geçiş.
  - **Dikey:** Makale ve ders notları için kesintisiz dikey akış.
- **Karanlık Tema ve Okuma Işığı Modları**
  - Uygulama geneli **Sistem / Açık / Karanlık** Material 3 temaları.
  - **5 PDF Sayfa Rengi:** Gündüz, Krem, Sepya, Karanlık (yumuşak antrasit zemin üzerinde sıcak kırık beyaz metin) ve AMOLED (tam siyah `#000000` zemin).
  - **Okuma Işığı / Gece Işığı:** Mavi ışığı azaltan sıcak amber filtre ve **%0–%100 sıcaklık yoğunluğu** kaydırıcısı. Koyu ve AMOLED modlarda siyah arka planı bozmadan çalışır.
  - **Otomatik Gece Işığı:** 20:00 – 07:00 saatleri arasında otomatik devreye girme.
  - **Parlaklık & Ekstra Karartma:** Okuyucu içinden uygulama parlaklığı kontrolü ve karanlık odada okumak için ekstra yazılımsal karartma.
- **Kütüphane ve Okuyucu Deneyimi**
  - Üstte **Okumaya Devam Et** kartı, Raf (ızgara) / Liste görünümü, arama, filtre (`Tümü`, `Okunuyor`, `Bitenler`) ve sıralama (`Son Okunan`, `Yeni Eklenen`, `A–Z`, `İlerleme`).
  - İçe aktarılan PDF'ler uygulamanın yerel depolama alanına kopyalanır ve ilk sayfa otomatik kapak olarak önbelleğe alınır.
  - Tam ekran okuma modu, sol/sağ kenar dokunuşuyla sayfa çevirme, çift dokunma ve kıstırma (pinch) ile yakınlaştırma.
  - Yer imleri, sayfa notları, sayfa küçük resimleri ızgarası, önceki konuma dönme ve otomatik okuma süresi/ilerleme kaydı.
  - **%100 Çevrimdışı:** İnternet izni gerektirmez.

## Geliştirme ve Yerel Derleme

Gereksinimler: Flutter `3.50+`, Dart `3.14+`, Android SDK (API 36)

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Çıktı APK: `build/app/outputs/flutter-apk/app-release.apk`
