# Perde 4K

Vadi, Sakura, Sedef, Titan ve Neon sekiz saniyelik sessiz 4K HEVC döngüleridir. Bu depodaki Metal sahnelerinden üretilir. Keşfet önizlemeleri ve SHA-256 değerleri uygulamayla gelir. Video yalnızca İndir düğmesine basıldığında GitHub’dan alınır.

## Tasarım paylaşma

Stüdyo → Görünüm’de döngü ve filtreleri kaydet, ardından Dışa aktar seçeneğiyle MOV oluştur. Paylaşmadan önce dosyayı ve sesini kontrol et. Pakete bir çalışma önermek için kendi ürettiğin veya dağıtma hakkına sahip olduğun içeriği, önizlemeyi ve kullanım izni bilgisini bir GitHub pull request ile gönder. Kişisel dosyalar otomatik yüklenmez.

## Yeniden üretme

Proje kökünden `swift Art/Render.swift --pack` komutunu çalıştır. Üretici var olan MOV dosyalarını atlar. Yeni bir paket hazırlarken küçük resimleri 640 piksele indir, catalog.json içindeki özetleri güncelle ve MediaJobs içindeki paket etiketini yeni sürüme taşı. Daha önce yayımlanmış etiketleri değiştirme.
