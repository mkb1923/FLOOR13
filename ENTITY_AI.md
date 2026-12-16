# Phase 7

Ses yaşı 2,35 saniyeyi aşınca konum artık takip edilemez. Şiddet zamanla düşer. Arada duvar varsa işitme yarıçapı yüzde 32’ye düşer. Saklanan hedef algılama dışındadır. Gürültüye dönme ve kontrol noktası arama, görüşle yakalamadan ayrıdır. Yakalama için doğrudan görüş gereklidir. Yakında izi kısaltmadan önce iki yandan boşluk kontrol edilir.

---

# Phase 6 · Av

scripts/story/hunt.gd arama devriyesini yönetir. Gürültü 0,26 eşiğini aşınca bakış son ses kaynağına yönelir. Yüksek gürültü devriyeyi öne çekebilir. Işık açık veya siper terk edilmişse arama tekrarlanır. İkinci bölümde 1,6 saniye sessizlik ve masaya ulaşma gerekir. Yanlış hareket toparlanabilir. Ölümcül takipler Entity içinde ayrı çalışır.

İleri sürünme tavanda ters çevrilerek kullanılır. Dönüş, araştırma ve ani bakışlar iskeletin yöneltme koduyla birleşir. On bir hareketten carry kurye içindir. Düşmana özel on bağımsız mocap kaydı yoktur.

---

# Phase 5

Arama sırasında yaratık son sesi yakından algıladıysa kısa süre kaynağa bakar. Gözlem, yaklaşma, arama ve geri çekilme farklı efektler kullanır. Kovalama sesi için mesafe, görüş ışını ve tavan yüksekliği örneklenir. Soluklar arasındaki aralık 3,3–5,7 saniyedir. Yakalanınca ayrı bir yakın ses çalınır. Kovalama rotası mevcut oyuncu izini korur. Yeni bir genel amaçlı yol bulma sistemi kurulmadı.

# Yaratık davranışı

## Keşif

Haunting bölüme bağlıdır. İkinci gövde kısa ve ölümcül olmayan olayları canlandırır. Aday havuzu koridor geometrisi, oyuncunun bakışı, ses, koşu, fener ve yakın geçmişle değişir. İnceleme dalında gözlem, sese yönelme, arama, geri çekilme ve gizlenme vardır.

Ses gücü çömelirken 0,09, yürürken 0,4, koşarken 1 olur. Bildirim 0,65, yakındaki açılan kapı 0,82 ve kapanan kapı 1 üretir. Şiddet söner. Görüş ışını ve mesafe testi başarılı olursa son konum güncellenir. Fener görüş mesafesini büyütür. İnceleme son bilinen noktaya doğru ilerler ve oyuncuya ulaşmadan kesilir. Alan kapalıysa düz çizgide ilerlemez. Saklanırken tespit engellenir. Yaklaşan ziyaretçi bu sırada öldüremez.

## Takip

Asıl gövde hikâye tetikleyicisiyle oyuncunun hareket izini takip eder. Bu kovalamacalar oyuncunun izini kaybetmez. Serbest dolaşan, her odada bağımsız arama yapan bir NavMesh düşmanı yoktur. Duvar ve kapı kontrolleri, kapı kırma gecikmesi, sürgü ve çıkış güvenliği korunur.

Ana koridordaki 4,37 metrelik geçiş 0,30–0,36 saniye sürer. İkinci bölüm geçişi yaklaşık 14,8 m/sn. Ölümcül hızlar ayrı hesaplanır. Zorluk çarpanları 0,78 / 1,015 / 1,065. Uzakta iz uzunluğu ve düz mesafe yeterliyse hız artar. Yakın ve çömelme gerektiren geçitlerde yavaşlar. Kontrol kilidinde ilerleyemez.

İskelete eklenen parmak uçları, saç değişimi, boğaz dokusu, omuz ve baş hareketleri prosedüreldir. Kameraya özel görünürlük ek parçalara da uygulanır.
