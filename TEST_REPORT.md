# FLOOR 13 · Phase 9 doğrulama raporu

Godot 4.8.stable.official.6b1d9928d, Linux, headless, 60 sabit simülasyon adımı. Bot fizik, giriş eylemleri ve etkileşim ışınlarını kullanıyor. Bakış yönü ve bazı test başlangıçları kodla ayarlanıyor. Sonuçlar insan oynanışını, korku etkisini veya görüntü kalitesini ölçmez.

## Geçen koşular

| Kapsam | Sonuç |
|---|---|
| Boş klasöre çıkarılan kaynak, sıfırdan import, İngilizce Normal | 490 geçti, 0 başarısız |
| Türkçe Kâbus tam turu | 490 geçti, 0 başarısız |
| Ara sürümde EN Normal, EN Hard, TR Kâbus | Her profilde 486 geçti, 0 başarısız |
| Ek dört kapı ve ayna kontrolü dahil EN Hard phase9 | 36 geçti, 0 başarısız |
| Türkçe ch5 başlangıcı, finale grubu | Normal, Zor ve Kâbus ayrı ayrı 28/28 |
| Türkçe ek gruplar | endings 14, ride 14, zero 25, empty 11, fold 13, interlude 14 geçti |
| Ses araçları | 4 birim testi geçti. 120 konuşma, 4 sözsüz anahtar, dil başına 92 dosya, 32 eksik. 30 efekt satırı ve 6 harici karşılık |
| Bütünlük | Önceki 298 WAV ve kapak için 299 SHA-256 eşleşmesi. Yeni 6 sözsüz efekt ile 304 WAV |
| Windows Desktop PCK | Paket yükleme, menüden dispatch, 304 sesin pozitif süresi, TR/EN mesajı, hayaletin görünmesi ve kaybolması geçti |
| Menü | PCK içinde her iki dilde ayarlar minimum yerleşimi 1688 × 866. Piksel ve fare kontrolü yapılmadı |

Sayılar örtüşür. 490 kontrol önceki 450 kontrolü ve 40 yeni kontrolü içerir. Profil adı başlangıç ayarıdır. Bazı testler ayarları kasıtlı olarak değiştirir. Türkçe tam turun ardından el eklemleri, yükleme çizgisi ve menü satırı boyutu değişti. Son İngilizce tur ve PCK testi bu değişiklikleri içeriyor. Kaynak arşivin son paketlemesinde raporlar ve test günlükleri güncellendi.

## Kritik yollar

- İpuçlu ve ipuçsuz iki tam rota, ana bulmacalar, dolap, arama, asansör, merdiven, ölüm, yeniden deneme, kayıt noktaları ve yerel başarımlar. Fare yakalama testi headless ortamda atlandı.
- Dört yakalanma durumunda ölüm saldırısı, ölümcül olmayan saldırı sonrası kontrol ve bekleme süresi. Sele temasında tek tetik ve gizli sonda sıfır tetik. Denetim oyun olaylarının aynı işlem karesine düşmesini ölçer. Monitör veya hoparlör gecikmesini ölçmez.
- Paket sahipliği ve konumunun geri yüklenmesi, yakınlık, sessiz mod, aramalar, nefes, kapı aralama, görev kilidi, aynanın yön koşulu ve tekrar sınırı. Düz koşu hedefleri sırasıyla 1,100 / 1,145 / 1,200. Virajlar ve dar geçitler gerçek hızı etkiler.
- Geliştirme sırasında zorunlu koşu rezervi ve Kâbus asansör eşiği başarısız oldu. Rezerv, dar geçit, son yaklaşma ve kapanan kapı zamanlamaları ayarlandı. İlgili tekrar koşuları geçti.

## Türkçe çökme incelemesi

Phase 8 raporunda ch5 sinyal dönüşünde root propagate_notification() için yanlış iş parçacığı ve native signal 11 kaydı var. Kaynak pakette özgün çökme dökümü yok. chapter_5.gd içinde sinyal, arama ekranı, görev ve kayıt devri ile phone.gd içindeki arayüz yenilemesi incelendi. Eski sayfanın gecikmeli kaydırması yeni sayfayı etkilemesin diye nesil denetimi eklendi. Aynı bildirim için ikinci zil engellendi. Bu değişiklikler native hatanın nedenini kanıtlamıyor. Tam turlar ve ayrı Türkçe finale koşularında hata tekrarlanmadı. Risk açık.

## Tekrarlama

```
godot --headless --import
godot --headless --fixed-fps 60 tests/run_tests.tscn -- --fast
godot --headless --fixed-fps 60 tests/run_tests.tscn -- --only=finale --fast
godot --headless --fixed-fps 60 tests/run_tests.tscn -- --only=phase9 --fast
python tools/check_recordings.py
python tools/test_missing_voice.py
```

Ham çıktılar docs/full_en.txt, full_tr.txt, finale_tr.txt, quickplay.txt, menu.txt ve benchmark.txt içinde. Windows EXE üretimi 4.8 x86_64 şablonları eksik olduğundan başarısız. Windows başlatıcısı, gerçek ekran kartı, ses dinleme ve insan oynanışı bekliyor. Ayrıntılar KNOWN_ISSUES.md ve PERFORMANCE_REPORT.md içinde.
