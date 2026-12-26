# Perde · Mac için video duvar kâğıdı

## Üst menü çubuğundan başla

Perde.app’i açınca yalnızca üst menü çubuğunda bir gün batımı simgesi belirir. Dock’ta simge veya otomatik açılan bir kitaplık penceresi yoktur. Eski bir sürümden elle geçiyorsan önce Perde’den çık. Ayarların ve kitaplığın korunur.

- **Sol tık** hızlı paneli açar. Tekrar tıklayarak veya panelin dışına tıklayarak kapatabilirsin.
- **Video adına tıkla** ve listeden bir video seç. Video doğrudan masaüstüne uygulanır. Ortadaki oynat düğmesi seçili videoyu başlatır veya duraklatır. Kare düğme masaüstü videosunu kapatır.
- **Karartma, ses, hız, yerleşim ve otomatik geçiş** ayarları doğrudan masaüstüne uygulanır. Ses parçası olmayan videoların ses kontrolü pasiftir.
- **Sağ tık** kısa komut menüsünü açar. Simgeye erişemezsen çalışan Perde’yi Finder’dan yeniden açarak kitaplığa ulaşabilirsin.
- **Güç düğmesi** Perde’yi kapatır. Kitaplık penceresini kapatmak ise masaüstü videosunu durdurmaz.

**Kitaplık** düğmesine bas, hazır videolardan birini seç ve **Masaüstüne uygula** düğmesine tıkla. Kendi videonu kullanmak için **Video ekle** düğmesine bas veya dosyayı pencereye bırak. MP4, MOV ve M4V içinde macOS’in oynatabildiği videolar desteklenir.

## Stüdyo

- **Görünüm** içinde videoyu seç. Başlangıç ve bitiş saniyelerini, doygunluğu ve bulanıklığı ayarla. **Döngü ve filtreleri kaydet** ile sonucu önizle. Karartma tüm videolara uygulanır. **Dışa aktar** kırpma, renk, karartma, bulanıklık ve videonun orijinal sesini bir MOV dosyasına kaydeder. Masaüstündeki saat, fare hareketi ve parçacıklar canlı katmanlardır. Kilit ekranında kaynak video kullanılır.
- **Müzikle hareket** için yerel bir ses dosyası seç. Perde bu oturum boyunca dosyayı tekrarlar ve masaüstü görüntüsünü ses seviyesine göre hareket ettirir. Mikrofon ve sistem sesi kaydı kullanılmaz.
- **Listeler** altında bir koleksiyon oluştur, videoları sırayla işaretle ve günlere bağla. Masaüstü bölümünden geçiş aralığını belirle. Karışık oynatma ve favori filtresi listeye de uygulanır.
- **Kurallar** içinde monitörleri eşleştir. Masaüstü bölümünde Tüm ekranlar seçili olmalı. Bir koşul değiştiğinde hava, gün ışığı, görünüm ve günlük liste sırasıyla değerlendirilir. Oynatma kapalıysa kendiliğinden başlamaz.
- Hava ve gün ışığı varsayılan olarak kapalıdır. Etkinleştirmeden önce enlem ve boylamı gir. Örnek koordinatlar İstanbul’a aittir. [Open-Meteo](https://open-meteo.com/en/docs) hava ve güneş verilerini sağlar. Koordinatlar bu servise yarım saatte bir iletilir. Veriler [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) kapsamında hava gruplarına ve gündüz/gece durumuna çevrilir.
- **Performans** panelindeki enerji tahmini uygulamanın CPU etkinliğine dayanır. Pilde tasarruf 15 FPS ve sade katmanlar kullanır. Masaüstü ayarlarında pille çalışırken duraklatma açıksa bu ayar önceliklidir. Oyun algılama, oyun kategorisi bildiren uygulamalarda çalışır.
- **Araçlar** altında ⌥⌘P ve ⌥⌘← / ⌥⌘→ tuşlarını etkinleştir. Kestirmeler’de URL’leri Aç eylemiyle `perde://play`, `perde://pause`, `perde://toggle`, `perde://next`, `perde://previous` veya `perde://stop` kullan. JSON yedekleri videoları içermez. Koordinatları ve liste adlarını içerebildikleri için yedekleri özel tut. Başlangıç ve güncelleme tercihleri ayrıca yönetilir.
- **Keşfet** yalnızca İndir düğmesine bastığında GitHub’a bağlanır. Dosya doğrulandıktan sonra Eklediklerim’e girer. Paylaşım için [paket kılavuzuna](Packs/README.md) bak.

## Güncellemeler

1.0 ve 1.1 sürümleri için güncel sürümü bir kez elle yükle. ZIP’i açıp **Perde.app** dosyasını Uygulamalar klasörüne taşı ve oradan başlat.

- Perde ilk açılışta ve çalışırken yaklaşık günde bir kez GitHub’daki imzalı sürüm listesini denetler. Yeni sürüm varsa menü çubuğundaki gün batımı simgesi aşağı oka dönüşür.
- Hızlı paneldeki **daire içindeki aşağı oka** tıkla. Alternatif olarak menü çubuğu simgesine sağ tıkla veya **Ayarlar → Güncellemeler** bölümünü aç.
- Sürüm notlarını okuyup **Yükle**’ye tıkla. İndirme ve doğrulama bitince **Yükle ve Yeniden Başlat**’ı seç. Yalnızca Perde yeniden başlar.
- **Güncellemeleri otomatik denetle** seçeneğini kapatsan bile **Şimdi denetle** çalışır. Kontrol için internet gerekir. Videoların GitHub’a gönderilmez.

## Tam ekran geçişleri

**Masaüstü → Tam ekran geçişi** varsayılan olarak açıktır. macOS tam ekran bir uygulamaya geçerken video penceresini kısa süreliğine gizleyebilir. Perde, o anda eski duvar kâğıdının görünmesini azaltmak için seçili ekrandaki sistem arka planına videonun önizleme karesini yerleştirir. Bu sabit kare, o sırada oynayan kareden farklı olabilir. Perde, tam ekran alanına girildiğinde önceki resmin yeniden görünüp görünmediğini kontrol eder ve gerekiyorsa geçiş karesini o alanda da uygular.

**Duraklat** geçiş karesini korur. **Masaüstü → Kapat**, geçiş seçeneğini kapatmak veya Perde’den çıkmak, Perde’nin karesi hâlâ seçiliyse önceki resmi ve yerleşimi geri getirir. Diğer alanlarda kalmış geçiş kareleri, Perde çalışırken o alana dönüldüğünde geri alınır. Farklı bir resim seçilmiş alanlarda Perde o resmi korur. Bir kesinti olursa önceki resmin yolu ve yerleşimi Perde’nin uygulama destek klasöründeki `Gecis/ekranlar.json` dosyasında kalır. Perde’yi yeniden açıp masaüstü videosunu kapatabilirsin.

macOS önceki resmin dosyasını bildirmezse Perde sistem arka planını değiştirmez. Dinamik duvar kâğıtları, fotoğraf sıralamaları ve farklı Masaüstü alanlarında sonuç değişebilir. Bu düzenlerin tüm özellikleri tek bir resimden geri yüklenemeyebilir. Bu durumda geçiş seçeneğini kapatabilirsin.

## Masaüstü

- **Masaüstü** bölümünde tüm ekranları veya tek bir ekranı seç. Videoyu doldurabilir, sığdırabilir veya esnetebilirsin. Hızı, karartmayı ve ses düzeyini buradan değiştir. İlk açılışta ses kapalıdır. Önizleme her zaman sessizdir.
- **Otomatik geçiş** için bir süre belirle. Sıralı veya karışık oynatmayı seçebilirsin. Kalp simgesini kullanarak oluşturduğun favorileri ayrı bir oynatma listesi olarak kullanabilirsin.
- Sağ üstteki dişli simgesinden ulaşacağın **Ayarlar** bölümünden pilde, düşük güç modunda veya masaüstü görünmüyorken oynatmayı duraklat. Oturum açıldığında otomatik başlatmayı kullanmak istiyorsan önce Perde.app’i Uygulamalar klasörüne taşı.
- Pencereyi kapatınca masaüstü oynatımı sürer. Menü çubuğundaki gün batımı simgesinden uygulamayı yeniden açabilirsin. **Masaüstü → Kapat** ile görüntüyü kaldırabilir, **⌘ Q** ile Perde’den çıkabilirsin. Daha önce seçtiğin macOS duvar kâğıdı görünür. Perde’yi yeniden açtığında etkin masaüstü seçimi hatırlanır.

| Kısayol | İşlem |
| --- | --- |
| ⌘ O | Video ekle |
| ⌘ P | Masaüstünde oynat veya duraklat |
| ⌘ → | Sonraki video |
| Esc | Büyük önizlemeden çık |
| ⌘ W | Pencereyi kapat |

## Kilit ekranı · macOS 26 ve 27

**Deneysel özellik.** Kilit ekranındaki hareketi macOS yönetir. Uygulama, kendi videonu sistemin hareketli duvar kâğıtları arasından seçilebilir hâle getirmeyi dener. macOS sürümüne göre video listelenmeyebilir veya kilit açılırken sabit görüntüye geçebilir. Bu özellik ilk açılıştaki giriş ekranını, parola gereksinimini ya da kilit süresini değiştirmez.

### Seçimi otomatik takip et

1. **Kilit ekranı → Perde’yi kataloğa ekle** düğmesiyle tek seferlik kurulumu onayla. Perde kişisel hareketli duvar kâğıdı kataloğunu etkinleştirir ve duvar kâğıdı hizmetini yeniler.
2. **Sistem Ayarları → Duvar Kâğıdı → Ekran Koruyucu → Özel** altında **Perde • Seçili video** seçeneğini seç. Ekran koruyucunun ne zaman başlayacağını ve parola ekranını macOS yönetir. [Apple’ın ekran koruyucu kılavuzu](https://support.apple.com/en-euro/guide/mac-help/mchl4b68853d/27/mac/27) bu ayarları açıklar.
3. **Seçtiğim videoyu takip et** başlangıçta açıktır. Kitaplıkta seçtiğin video, menü çubuğundan başlattığın video ve otomatik geçişler aynı katalog kaydını günceller. Video değişince sessiz kopya hazırlanır. Hazır olduğunda bir sonraki ekran koruyucu oturumunda kullanılır. Sistem önbelleği görüntüyü geciktirebilir.
4. Kilit ekranında hep aynı videoyu kullanmak için takibi kapatıp üstteki listeden bir video seç. Takibi yeniden açtığında kitaplıktaki seçim geçerli olur.

### Tek bir videoyu ayrı ekle

1. Perde’de **Kilit ekranı** bölümünü aç. Videoyu seç ve **Kataloğa ekle** düğmesine bas. İşlemi onaylarsan sessiz bir MOV kopyası hazırlanır. Uzun veya yüksek çözünürlüklü videolar zaman ve ek disk alanı gerektirir.
2. **Duvar Kâğıdı’nı aç** düğmesine tıkla. Sistem Ayarları’nda **Perde** grubundan videoyu seç ve ekran koruyucuyu **Otomatik** yap. macOS bu seçimi masaüstünün temel görüntüsüyle birlikte kullanır. Perde, masaüstünde bunun üzerinde dilediğin videoyu oynatabilir.
3. Hazır olduğunda **Kontrol + ⌘ + Q** ile Mac’ini kilitleyerek sonucu görebilirsin. Kilit ekranında oynatma süresi ve hızını macOS belirler. Ekranın uykuya geçmesi oynatmayı keser.
4. Liste güncellenmezse Sistem Ayarları’nı kapatıp Perde’den **Kataloğu yenile** seçeneğini kullan. Gerekirse oturumu yeniden aç.

**Ne değişiyor?** Perde, Apple’ın özgün kataloğunu kaynak olarak okuyup kullanıcı klasöründe ayrı bir kopya oluşturur. Kişisel katalog tercihini bu kopyaya yönlendirir ve yalnızca kendi kullanıcının duvar kâğıdı hizmetini yeniler. Ekran kısa süre değişebilir. Başka bir özel katalog etkinse üzerine yazmaz. Perde macOS’in seçili duvar kâğıdı dosyasını doğrudan düzenlemez.

**Geri alma.** Önce Sistem Ayarları’ndan farklı bir duvar kâğıdı ve gerekirse farklı bir ekran koruyucu seç. Sonra **Perde → Kilit ekranı** altında her kaydın yanındaki **Kaldır** düğmesini kullan. Son kaydı kaldırdığında Perde’nin katalog yönlendirmesi de kaldırılır. Uygulamayı silmeden önce bu işlemi tamamla. Çıkış yapmak ya da videoyu yalnızca kitaplıktan kaldırmak kişisel katalog kaydını silmez.

## Ekran koruyucu

**Kilit ekranı → Perde.saver oluştur** ile bir klasör seç. Oluşan dosyaya çift tıkla, macOS’in kuruluma izin vermesi hâlinde yükle ve ekran koruyucu seçeneklerinden Perde’yi seç. Video, ekran koruyucu etkinken oynar. Kilit ekranı parolası ve zamanlaması için Sistem Ayarları’nı kullan. Bu dosya videonun sessiz bir kopyasını içerir. Paylaşırken bunu dikkate al.

## Dosyalar ve uyumluluk

- Uygulama macOS 14 ve üstü için Apple Silicon ve Intel olarak derlendi. Apple Silicon üzerinde ayrı test klasöründe denendi. Intel, gerçek kilit ekranı, oturum açılışı ve fiziksel çoklu ekran kurulumu ayrıca denenmedi.
- Yerel imza kullanıldı. Apple Developer ID ve noter onayı bulunmuyor. Başka bir Mac’e aktarıldığında macOS çalıştırmayı veya ekran koruyucuyu yüklemeyi engelleyebilir.
- Kitaplık ve ayarlar `~/Library/Application Support/Perde` altında tutulur. **Ayarlar → Klasörü aç** içe aktarılan kopyaları gösterir. Özgün dosya korunur. Perde videoları herhangi bir sunucuya yüklemez.
- İsteğe bağlı kişisel katalog `~/Library/Application Support/com.apple.wallpaper/aerials/Perde/entries.json` konumundadır. Katalog videoları ve küçük resimleri bu dizinin yanındaki `videos` ve `thumbnails` klasörlerine benzersiz adlarla yazılır.
- [Apple’ın duvar kâğıdı ayarları](https://support.apple.com/en-euro/guide/mac-help/mchlp1103/27/mac/27) ve [ekran koruyucu kılavuzu](https://support.apple.com/en-gb/guide/mac-help/mchl4b68853d/27/mac/27) sistem seçeneklerini açıklar. Kişisel katalog, [yerel katalog tercihi hakkındaki teknik notta](https://gist.github.com/elisetless/79c8a7225cdc139e736cfb3e978cee8e) ve [Vidwall Hub’ın video uyumluluğu açıklamasında](https://github.com/jaywcjlove/vidwall-hub) ele alınan, Apple’ın uygulamalara yönelik genel bir arayüz olarak sunmadığı davranışlara dayanır.

