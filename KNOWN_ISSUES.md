# Phase 9 · Sınırlar ve açık doğrulamalar

## Öncelikli kontroller

- Önceki Türkçe finalde görülen Godot signal 11 hatasının nedeni belirsiz. Bu sürümün tekrar koşularında görülmedi. Tekrar ederse oyun kapandıktan sonra Godot günlüklerini, dil, kayıt noktası ve donanım bilgilerini sakla. Kaydın üzerine yazmadan önce profil klasörünü kopyala.
- Windows 4.8 x86_64 dışa aktarma şablonları eksik. QuickPlay Godot 4.8 uygulaması gerektirir. Windows kabuk penceresi, D3D12, tam ekran, sürücü ve gerçek kumanda bu ortamda sınanamadı.
- İnsan oynanışı, korku etkisi, gerçek ekran üzerindeki saldırı hizası, shader derlemesi, sesin kulaklıkla dengesi ve gerçek FPS ölçümü bekliyor. Bot süreleri oyun süresi vaadi değildir.
- 64 ses yuvası eksik. 62 konuşma ve 2 sözsüz RX_IMPACT karşılığı. Konuşmalar altyazılı. Eksiklere yapay konuşma konmadı. Harici seslerin ve kapağın yayın hakları ayrıca kontrol edilmeli.

## Tasarım kapsamı

- Yüz ve el hareketleri prosedürel. Mevcut gövde, giysi ve rig korunuyor. Tamamen yeni profesyonel vücut, hareket yakalama veya sinema kalitesinde modelleme yapılmadı. Yakın kamera kesişmesi ve saç görünümü farklı görüş açılarında görsel kontrol bekliyor.
- Ayna olayı belirli bir odada kısa süreli bir yanılsama. Gerçek zamanlı yansıma geçişi yok. Motor ve dairelerde seçili ayrıntılar değişti. Bütün bina ve sokak modelleri yenilenmedi.
- Yaratık bölüm rotaları, oyuncu izi, ses ve saklanma kontrolleriyle çalışır. Her odada serbest dolaşan genel amaçlı bir navigasyon sistemi yok. Her mobilya saklanma noktası değildir. Sesler her senaryoyu kesmez.
- Paket kontrollü düşüş ve zemin kontrolleri kullanır. Serbest fizik simülasyonu yok. Güvenli keşifte kullanılabilir. Görev geçişleri kaybolmasını önler. Elle aralanan kapının açısı ve devam eden aramanın saniyesi yüklemede yeniden kurulmaz. Tuş değişimi kutu için sunulan seçeneklerle sınırlı.
- Eski profil aynı klasörde açılır. Otomatik testler her eski kullanıcı dosyasını ve tüm rastlantısal olay birleşimlerini kapsamaz. Kayıt profilini yedekle.
