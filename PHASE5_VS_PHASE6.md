# FLOOR 13 · Phase 6 teslim raporu

İki sonu olan Godot kaynak projesi. Hikâye ayrıntılarını içerir. Karakter seslendirmesi henüz kaydedilmedi.

| Alan | Phase 5 | Phase 6 |
|---|---|---|
| Oyuncu kayıtları | 88 kayıt adayı, gerçek ses yok | 120 konuşma ve 4 tepki. TR 0/124, EN 0/124. İki ayrı dil yolu ve sahne bazlı liste |
| Canavar sesi | Takipte sınırlı varyasyon | 14 yeni olay sesi ve 10 destek sesi. Konuma bağlı çalma, engel filtresi, baskınlık kontrolü, harici dosya önceliği |
| Model | Önceki iskeletli gövde ve dikiş izi | Yeniden biçimlendirilmiş kafatası, yüz yarığı, çene, omuz ve sırt çıkıntıları. 18 kemik, 97.073 köşe, 193.424 üçgen ve beş LOD |
| Hareket | 8 ortak hareket | 11 ortak hareket. İz sürme, araştırma ve çekilme eklendi. Hamle, baş yöneltme ve geçişler değişti |
| Motosiklet | Şerit desteği ve sabit ivme | Hıza bağlı direksiyon ve ivme, gaz gecikmesi, fren, yatış, sönümlü süspansiyon, çarpma tepkisi, üç vites sesi |
| Sürüş görünümü | Sabit el ve tekerlekler | Dönen tekerlekler, gaz bileği, hız ve vites göstergesi, yönlenen far, ayna yüzeyleri |
| Hikâye | 15 kayıt noktası | 19 kayıt noktası. Sahte kurtarıcı, 1304’te kayıp kurye, imkânsız çağrı, sahte çıkış, av |
| Korku | Koridor olayları ve kovalamacalar | Ekrana özgü hayalet, yaklaşınca yer değiştiren ses, eşik döngüsü, gürültüye yönelen avcı, yakalanma darbesi |
| Otomatik rotalar | Asansör 11,8 dk, merdiven 12,8 dk | Asansör 14,4 dk, merdiven 15,4 dk. Artış 2,6 dk. İnsan oynanışında 5–10 dk ek süre henüz doğrulanmadı |
| Ortam | Mevcut bina ve yağmurlu yol | 1304’te fişler, çanta, fotoğraf ve telefon, inceleme ışığı, bakım borularında işaret ışığı ve yağmur geçişi |
| Müzik | Düşük gerilim katmanı | Takipte karışan yeni döngü ve iki ayrı son motifi |
| Performans | Kamera güncelleme sırası | Aynı kamera bütçesi, uzaklık ağları ve eşzamanlı yaratık sesi sınırı. Gerçek GPU farkı ölçülmedi |
| Test | 329 geçti, 0 kaldı, 1 atlandı | 399 geçti, 0 kaldı, 1 atlandı. İki son doğrulandı |

## Modelin yapısı

assets/meshes/entity.res doğrudan yüklenen, ağırlıkları kaydedilmiş Godot ArrayMesh kaynağıdır. tools/bake_rigs.gd ile örtük yüzeyden oluşturuldu. Dört ağırlık yuvası, UV ve UV2 üzerinden bağlama pozundaki koordinatlar ve oyuk değeri, shaders/skin.gdshader ile normal ve pürüzlülük haritaları kullanılır. Hareketler scripts/entity/rig_animator.gd içinde çalışma anında üretilir. Dışarıdan model indirme veya yeniden üretim gerekmiyor.

Değiştirmek istersen metre biriminde +Y yukarı ve +Z öne bakan, yaklaşık 2,2 m boyunda bir GLB hazırla. scripts/entity/rig.gd içindeki ENTITY düzeniyle aynı kemik adlarını, hiyerarşiyi ve dinlenme dönüşümlerini kullan veya animasyonları yeniden hedefle. Baş ve çeneyi ayrı ağırlıklandır. Standart UV’li yeni bir varlık için malzemeyi de değiştir. Mevcut gölgelendirici özel bindirme koordinatları bekler. Bu sürümdeki özgün modelin profesyonel görsel kabulü yapılmadı.

## Teslim durumu

Paket içindeki 108 WAV’ın 20’si yeni, 16 bit 32 kHz mono üretimdir. Bunların 14’ü canavar, ikisi nefes, biri aktarma sesi, üçü müzik. Seslerin tamamı sentez ve katmanlama ile hazırlandı. Gerçek insan sesi, stüdyo performansı veya dışarıdan alınmış bir yaratık paketi yok. Harici gereksinim lisanslı karakter kayıtlarıdır. Canavar dosyalarının değiştirilmesi isteğe bağlıdır.

Manuel kabul, test ayrıntıları ve bir paralel koşudaki kapanma TEST_REPORT.md ile KNOWN_ISSUES.md içinde. Kayıt teslim yöntemi VOICE_INTEGRATION.md içinde.
