# Perde

Perde, macOS masaüstünde videoları döngüde oynatan Türkçe bir uygulamadır. Kendi MP4, MOV ve M4V dosyalarını ekleyebilir veya dört hazır 1080p videodan birini seçebilirsin.

**[Perde 1.0’ı indir · macOS (27 MB)](https://github.com/CagilDisbudak/perde/raw/refs/heads/main/Dagitim/Perde-Mac.zip)** · [SHA-256](Dagitim/SHA256SUMS.txt) · [Kullanım kılavuzu](Kullanim.md)

ZIP dosyasını açıp **Perde.app** dosyasını Uygulamalar klasörüne taşı. Uygulama yerel olarak imzalandı. Apple noter onayı bulunmadığından macOS açılışı engelleyebilir.

![Perde kitaplığında Kuzey Işıkları ve diğer hazır videolar](Media/Perde-Onizleme.png)

## Kullanım

**Video ekle** ile dosyanı seç veya pencereye sürükle. Ardından **Masaüstüne uygula** düğmesine tıkla. Pencere kapandığında oynatmayı menü çubuğundan yönetebilirsin.

- Tek ekran veya tüm ekranlar için oynatma, hız, ses ve karartma ayarları
- Favoriler, karışık oynatma ve zamanlanmış video geçişleri
- Pilde, düşük güç modunda ve masaüstü görünmediğinde otomatik duraklatma
- Sessiz ekran koruyucuyu bağımsız bir `.saver` dosyasına aktarma

**Uyumluluk** — macOS 14 ve üzeri için Apple Silicon ve Intel sürümleri aynı pakettedir. Çalıştırma testleri Apple Silicon üzerinde yapıldı.

**Kilit ekranı** — macOS 26 ve 27 için isteğe bağlı katalog desteği deneyseldir. Ayrı bir klasörde katalog ekleme ve kaldırma test edildi. Gerçek kilit ekranındaki animasyon doğrulanmadı. Etkinleştirme ve geri alma adımları için [kullanım kılavuzuna](Kullanim.md) bak.

## Derleme

macOS 27 SDK, Swift 6.4 ve Apple Command Line Tools ile derlendi. Ek paket gerekmez. Proje klasöründe aşağıdaki komutu çalıştır.

```sh
bash build.sh
```

Çıktı `build/Perde.app` konumundadır. Derleme betiği arm64 ve x86_64 sürümlerini birleştirir, ekran koruyucuyu ve uygulamayı yerel olarak imzalar. Kaynak videolar ve simgeler hazır olduğu için yeniden üretilmeleri gerekmez.

## Yerel testler

```sh
bash test.sh
build/Test.app/Contents/MacOS/Perde "$PWD/build/Tests"
```

Testler, macOS tercihleri yerine bellekte tutulan geçici bir katalog ayarı ve ayrı bir klasör kullanır. Masaüstü penceresi gizli tutulur. macOS 27 ve HEVC donanım kodlayıcısı üzerinde çalıştırıldı. Görünüm testlerini ayrı çalıştırmak için test programına `--ui` ekle. Testler Sistem Ayarları’ndaki gerçek katalog görünürlüğünü veya kilit animasyonunu doğrulamaz.

## Dizinler

- `Sources` kitaplık, oynatma motoru, arayüz, video dönüşümü ve isteğe bağlı katalog yönetimini içerir.
- `Screen.swift` ve `Screen.plist` bağımsız ekran koruyucuyu oluşturur.
- `Media` dört sessiz 1080p video, önizlemeler ve uygulama simgesini içerir.
- `Art` özgün Metal sahnelerini, video üreticisini ve simge üretim araçlarını içerir.
- `Tests/Check.swift` yerel doğrulamaları çalıştırır.
