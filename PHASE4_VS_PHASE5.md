# FLOOR 13 · Phase 4 ve Phase 5

Karşılaştırma, mevcut Phase 4 arşivi ile bu klasördeki Godot kaynakları ve test sonuçlarına dayanır. Hikâye ayrıntılarını açıklar.

**Doğrulandı** satırında belirtilen davranış otomatik testten geçti. **Uygulandı, doğrulama eksik** çalışan kodun fiziksel cihaz veya insan değerlendirmesi beklediğini gösterir. **Kısmi** hedefin bir kısmı uygulanmıştır. **Engel** gerekli dış kaynak eksiktir. **Yapılmadı** ilgili özellik eklenmemiştir.

| Alan | Phase 4 | Phase 5 | Durum |
| --- | --- | --- | --- |
| Açılış | Motorun yakınında, paket elde | 03.08 siparişi telefonda açılıyor. Onaydan sonra kontak, sürüş, park ve teslimat var. | Doğrulandı |
| Motosiklet | Sabit model ve far | Yaklaşık 1,05 km boyunca hızlanma, fren, direksiyon, yatış, ıslak yol, merkezleme, yavaşlatan temas ve son metre desteği. | Uygulandı, doğrulama eksik |
| Karakter sesleri | Dosya arama ve altyazı | Dil seçimi ayrıldı. Telefon, kaset, oda ve taklit kanalları ile perdeye göre süre eklendi. 88 kayıt adayı listelendi. İki dilde oyuncu kaydı eksik. | Kısmi |
| Canavar sesi | Ayak ve eklem efektleri, tek rasp eşlemesi | Soluk, gırtlak, hamle ve sürtünme. Takipte uzaklık, engel ve tavan değerlendirilir. Ses yüksekliği ayrı. Kulaklıkta dinleme bekliyor. | Uygulandı, doğrulama eksik |
| Ortam sesi | Yağmur, tesisat ve şehir döngüleri | Motor, lastik, marş, fren, kutu, ambalaj ve kapı arkası adımı eklendi. | Uygulandı, doğrulama eksik |
| Görev paneli | Süreli alt bildirimler | Sağ üstte görev, tamamlanma işareti, mesafe, hız, isteğe bağlı lobi ekranları. Ölçek, saydamlık ve gizleme var. | Uygulandı, doğrulama eksik |
| İpuçları | Belirli anlarda sabit metin | Üç düzey, zorluğa bağlı süre, yeni hedefle sıfırlama. Panel şifreyi veya gizli son koşullarını açıklamaz. | Doğrulandı |
| Hikâye | Döngü, kayıp kuryeler, güvenlik ve üç ipucu | İki önceki teslim alma işlemi, komşu, mavi ipli anahtar, ek kayıt metni ve kameradan gelen çelişki eklendi. | Doğrulandı |
| Karakterler | Kurye, müşteri, görevli | Kurye önce barkod hatası düşünüyor. Görevli yardım teklifinden sonra motorun üstünde birini gördüğünü söylüyor. Komşunun sorusu kasette karşılık buluyor. | Uygulandı, doğrulama eksik |
| Yaratık modeli | Projeye ait iskeletli ağ, saç ve parmaklar | Aynı ağda tek yana sabit dikiş izi ve bölgesel parlaklık. Yeni profesyonel karakter modeli yok. | Kısmi |
| Yaratık hareketi | Prosedürel pozlar | Göğüs ve çene birlikte hareket ediyor. Baş takibi yumuşatıldı, koşu ve sürünmede adımla eğim, saldırıda asimetrik kol hareketi var. | Uygulandı, doğrulama eksik |
| Yaratık davranışı | Ses algısı, arama, oyuncu izi | Yakın son ses yönüne kısa bakış ve duruma göre ses. Zorunlu kovalamacalar yine oyuncunun rotasını kullanır. | Kısmi |
| Gerilim yönetimi | Olay geçmişi ve bekleme | Fotoğraf, çağrı ve sigorta adımlarında rastgele olaylar ertelenir. Durunca duyulan ek adımlar ayrı tetiklenir. | Kısmi |
| Gerilim olayları | Kamera, gölge ve kapı olayları | Yolda anlık sıfır mesafe, rahatsız edici müşteri mesajı, 1303 arkasında ses ve kayıtta anahtar bağlantısı. | Uygulandı, doğrulama eksik |
| Çevre | Bina çevresindeki kısa sokak | Dönemeçli cadde, dükkânlar, pencereler, park etmiş otomobiller ve geçit çizgileri. İç mekânların tamamı değişmedi. | Kısmi |
| Aydınlatma | Sabit sokak ışıkları ve far | Hareketli far, yol boyunca yeniden kullanılan üç ışık ve arıza anı. GPU kontrolü bekliyor. | Uygulandı, doğrulama eksik |
| Birinci kişi | Telefon, paket, fener ve koşu | Gidonda eldivenler, iniş hareketi, paket kaldırma, pil ve şarj hareketi. Tam vücut ve bağımsız parmak animasyonu yok. | Kısmi |
| Sinematik anlatım | Kartlar, ekran geçişleri ve kamera olayları | Birinci kişi motor girişi, inişte kutuya dönüş, anahtar ve telefon üzerinden kapanışlar. Yeni yönetilmiş ara sahne seti yok. | Kısmi |
| Sonlar | FALSE ESCAPE ve TRUE ESCAPE | Ev anahtarı ve eve arama anları eklendi. Asansör ve üç ipucuyla açılan servis merdiveni akışları korundu. İki son ekranı açıldı. | Doğrulandı |
| Performans | Kamera sıralaması ve kalite seviyeleri | Yol parçaları uzaklıkla elenir, ışıklar yeniden kullanılır, park kaydında cadde üretilmez. Fiziksel GPU ölçümü yok. | Kısmi |
| Erişilebilirlik | TR/EN, hareket ve flaş ayarı, kumanda | Yardım seviyesi, panel ölçeği, opaklık, altyazı boyutu, ayrı kayıt dili ve ses seviyeleri. Fiziksel kumanda sınanmadı. | Uygulandı, doğrulama eksik |
| Kayıt | 13 kontrol noktası | dispatch ve arrival eklendi. prologue paketin alındığı bölümdür. Eski anahtarlar korunur. Önceki kişisel kayıtla geçiş bekliyor. | Uygulandı, doğrulama eksik |
| Otomasyon | 276 başarılı kontrol | Gerçek girdiyle sürüş, park, iniş, hedefler, ayarlar, kaset, komşu, diyalog sırası ve iki tam rota. Sayılar TEST_REPORT.md içinde. | Doğrulandı |
| Bilinen sınırlar | Seslendirme ve Windows kabulü eksikti | Kayıt ve dış model sağlanmadı. Windows şablonları, Godot 4.8, GPU, ekran, kulaklık ve fiziksel kumanda bu ortamda yok. | Engel |

## Üretim için kalan işler

İki dilde lisanslı, aynı karakteri koruyan kayıtlar ve ses yönetimi gerekir. Daha ayrıntılı yaratık ve gövde için modele uyarlanmış profesyonel animasyon gerekir. İnsanla ilk oynayış süresi, yön bulma ve korku etkisi ölçülmedi. 30–40 dakika ve 60 FPS tasarım hedefleridir.
