# Perde

Perde, macOS masaüstünde videoları döngüde oynatan Türkçe ve İngilizce bir uygulamadır. Kendi MP4, MOV ve M4V dosyalarını ekleyebilir veya dört hazır 1080p videodan birini seçebilirsin.

**[Perde 2.0.0 · DMG](https://github.com/CagilDisbudak/perde/raw/refs/heads/main/Dagitim/Perde.dmg)** · **[ZIP](https://github.com/CagilDisbudak/perde/raw/refs/heads/main/Dagitim/Perde-Mac.zip)** · [SHA-256](Dagitim/SHA256SUMS.txt) · [Kullanım kılavuzu](Kullanim.md)

Eski sürüm çalışıyorsa önce Perde’den çık. DMG veya ZIP dosyasını açıp **Perde.app** dosyasını Uygulamalar klasörüne taşı. Uygulama yerel olarak imzalandı. Apple noter onayı bulunmadığından macOS açılışı engelleyebilir.

## Perde 2.0

- **Keşfet** ile beş ücretsiz [4K video](Packs) arasından seçim yap. Küçük resimler çevrimdışı kullanılabilir.
- **Stüdyo** içinde video kırp, döngüyü ayarla, tasarımını paylaş ve ekran başına ayrı video seç. Haftalık koleksiyonlar, hava, gün ışığı ve sistem görünümü için kurallar ekle.
- **Performans** bölümünde kaynak kare hızını koru veya 15, 24, 30, 60 FPS seç. Pil tasarrufunu, oyunlarda duraklatmayı ve HEVC dönüşümünü buradan yönet.
- **Araçlar** içinden ayarlarını yedekle, kısayolları aç ve sürüm geçmişini incele. **Ayarlar → Dil / Language** ile arayüz dilini değiştir.

<img src="Media/Kesfet.png" width="900" alt="Perde 4K duvar kâğıtları">

## Geçişler ve kilit ekranı

- Video hazır olana kadar Perde önizleme karesini gösterir. Masaüstleri arasında kısa süreli geçişlerde oynatma sürer.
- **Kilit ekranı → Seçtiğim videoyu takip et** varsayılan olarak açıktır. Bu seçenek macOS ayarlarını tek başına değiştirmez. İlk kullanımda **Perde’yi kataloğa ekle** ile kurulumu onayla. Ardından sistemin özel ekran koruyucuları arasından **Perde • Seçili video** seçeneğini seç. macOS 26 ve 27’de bu özellik deneyseldir.
- Kilit ekranında ayrı bir video istiyorsan takibi kapatıp videoyu seç.

## Masaüstü özellikleri

- Uygulama ve menü çubuğu aynı gün batımı desenini kullanır.
- **Masaüstü → Tam ekran geçişi** açıkken Perde, video penceresinin arkasına aynı videodan bir kare yerleştirir. Tam ekran alanına girildiğinde geçiş karesi yeniden denetlenir. Bu özellik varsayılan olarak açıktır ve sistem duvar kâğıdını geçici olarak değiştirir. Ayrıntılar için [kullanım kılavuzuna](Kullanim.md) bak.
- Karartma ve ses değişiklikleri anında görünür. Perde sürgü hareketlerini tek kayıtta birleştirir. Otomatik geçiş kapalıysa veya video duraklatılmışsa geçiş zamanlayıcısı beklemez, tamamen durur.
- Yeni kurulumlarda masaüstü tamamen örtüldüğünde video duraklar. Önceki sürümde kaydedilmiş seçimler korunur.

## Menü çubuğundan başla

Perde açıldığında Dock’ta simge veya ekranda büyük bir pencere belirmez. Üst menü çubuğundaki **gün batımı simgesine** tıkla. Video adına tıklayarak başka bir video seçebilir, hız, ses, karartma, yerleşim ve otomatik geçişi ayarlayabilirsin. Sağ tık kısa komut menüsünü açar.

<img src="Media/Hizli-Ayarlar.png" width="346" alt="Perde hızlı ayarlar paneli">

## Uygulama içinden güncelleme

1.0 veya 1.1 kullanıyorsan güncel sürümü bir kez elle kur. Bundan sonra Perde, çalışırken günde bir kez [GitHub’daki imzalı sürüm listesini](Dagitim/appcast.xml) denetler. Yeni sürüm bulunduğunda menü çubuğunda aşağı ok belirir. Hızlı paneldeki **↓** düğmesine veya **Ayarlar → Güncellemeler → Güncelle** seçeneğine tıkla. **Yükle** ve ardından **Yükle ve Yeniden Başlat** ile onayla.

**Ayarlar → Güncellemeler** bölümünde otomatik denetimi kapatabilir veya **Şimdi denetle** ile istediğin zaman kontrol edebilirsin. [Sparkle](https://sparkle-project.org/documentation/) listeyi ve indirilen paketi Perde’nin açık anahtarıyla doğrular. Duvar kâğıtların Mac’inde kalır.

## Kitaplık

Panelde **Kitaplığı aç** düğmesine bas. Üstteki sekmelerden masaüstü ve kilit ekranı ayarlarına geçebilirsin.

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

macOS 27 SDK, Swift 6.4 ve Apple Command Line Tools ile derlendi. İlk derlemede betik, Sparkle 2.11.1’i GitHub’dan indirir, SHA-256 değerini doğrular ve uygulamaya ekler. Proje klasöründe aşağıdaki komutu çalıştır.

```sh
bash build.sh
```

Çıktı `build/Perde.app` konumundadır. Derleme betiği arm64 ve x86_64 sürümlerini birleştirir, ekran koruyucuyu ve uygulamayı yerel olarak imzalar. Kaynak videolar ve simgeler hazır olduğu için yeniden üretilmeleri gerekmez.

Uygulama ikonunu yeniden üretmek için şu komutları kullan.

```sh
swift Art/Icon.swift build/Perde.iconset
python3 Art/icns.py build/Perde.iconset Media/Perde.icns
cp build/Perde.iconset/icon_128x128.png Media/Logo.png
bash build.sh
```

## Yerel testler

```sh
bash test.sh
build/Test.app/Contents/MacOS/Perde "$PWD/build/Tests"
```

Geçiş karesi testlerinde okuma ve yazma işlemleri benzetimle yapılır. Gerçek macOS tam ekran animasyonu test edilmez. Testler, macOS tercihleri yerine bellekte tutulan geçici bir katalog ayarı ve ayrı bir klasör kullanır. Test sırasında hızlı panel ve kitaplık kısa süreliğine açılır. Masaüstü penceresi gizli tutulur. macOS 27 ve HEVC donanım kodlayıcısı üzerinde çalıştırıldı. Görünüm testlerini ayrı çalıştırmak için test programına `--ui` ekle. Testler Sistem Ayarları’ndaki gerçek katalog görünürlüğünü veya kilit animasyonunu doğrulamaz.

Güncelleme testleri için şu komutları kullan.

```sh
swift Tests/VerifyRelease.swift Dagitim
bash test-update.sh
```

İlk komut listedeki sürümü, GitHub adresini, uzunluğu ve iki imzayı doğrular. İkinci komut Python 3 ile yalnızca 127.0.0.1 üzerinde geçici bir sunucu açar. Test kopyasına ayrı bir uygulama kimliği ve geçici bir anahtar verir. Otomatik denetimi, simgeyi ve kurulum penceresini sınar. Üretim anahtarı gerekmez.

## Yeni sürüm yayımlama

1. `Info.plist` içinde hem `CFBundleShortVersionString` hem de sayısal `CFBundleVersion` değerini yükselt. `Notes.txt` dosyasına sürüm notunu yaz ve README’deki indirme bilgisini güncelle.
2. `bash build.sh` ve `bash test.sh` çalıştır. Yerel testlerden sonra `bash release.sh` ile paketi ve imzalı listeyi oluştur. Bu adım, ilk sürümde kullanılan Mac Anahtar Zinciri’ndeki `local.perde.video.updates` imzalama anahtarını gerektirir. Özel anahtarı depoya ekleme.
3. `bash test-update.sh` ile dene. Üretilen `Dagitim` dosyalarını değişikliklerle birlikte commit et. İmzalanan XML veya ZIP dosyasını sonradan düzenleme.
4. Sürüm numarasının başına `v` ekleyerek aynı commit’i etiketle ve etiketi ana dalla birlikte gönder. Paket adresi bu etikete bağlıdır. Yalnızca GitHub etiketi oluşturmak otomatik güncelleme yayımlamaz.

```sh
tag="v$(plutil -extract CFBundleShortVersionString raw Info.plist)"
git tag -a "$tag" -m "Perde $tag"
git push --atomic origin main "refs/tags/$tag"
```

## Dizinler

- `Sources` kitaplık, oynatma motoru, arayüz, video dönüşümü ve isteğe bağlı katalog yönetimini içerir.
- `Screen.swift` ve `Screen.plist` bağımsız ekran koruyucuyu oluşturur.
- `Media` dört sessiz 1080p video, önizlemeler ve uygulama simgesini içerir.
- `Art` özgün Metal sahnelerini, video üreticisini ve simge üretim araçlarını içerir.
- `Tests/Check.swift` yerel doğrulamaları çalıştırır.
