# Phase 9 · Eksik konuşmalar

MISSING_RECORDINGS.csv her dil ve dosya için ayrı satır içerir. Teslim anındaki 64 boşluğun 62’si konuşma. İki RX_IMPACT için elle kaydedilmiş boğuk irkilme gerekir. Araç bunu seslendirmez ve parantezli talimatı metin olarak okumaz.

Python 3.10 veya üzeriyle proje kökünde `python tools/missing_voice.py` çalıştırmak yalnızca yerel dosyaları tarar. `python tools/test_missing_voice.py` teslim anındaki listeyi ve üzerine yazma korumasını sınar. Daha sonra kayıt eklendiğinde başlangıç envanteri testi doğal olarak değişir. Güncel eksikler için tarayıcıyı yeniden çalıştır.

### İsteğe bağlı ücretli üretim

Yalnızca lisanslı ses kimlikleriyle, ayrı bir klasörde UTF-8 JSON eşlemesi oluştur. İlk deneme için örnek yapı aşağıdadır. Değerleri kendi kimliklerinle değiştir. Diğer roller için CSV’deki karakter adlarını aynen kullan. Anahtarı proje dışındaki ELEVENLABS_API_KEY ortam değişkeninde tut. FFmpeg PATH içinde bulunmalı.

```json
{"tr":{"Müşteri":"VOICE_ID_TR"},"en":{"Müşteri":"VOICE_ID_EN"}}
```

```text
python tools/missing_voice.py --lang tr
python tools/missing_voice.py --generate --lang tr --limit 1 --voice-map ../voices.json
```

İkinci komut açıkça çağrıldığında sağlayıcıya replik metnini gönderir ve kredi tüketebilir. İş sırası ana manifestodaki sıradır. Mevcut WAV, OGG ve MP3 dosyaları atlanır. Önceden var olan bir WAV güncellenmez. Tek seferde küçük gruplarla ilerle, metni ve sesi onayla, ardından Godot ile yeniden içe aktar. Oyun CSV durum sütununu kontrol etmez. Dosyanın varlığına göre çalışır. Sağlayıcı hatası veya FFmpeg hatası olursa daha önce gönderilmiş metin için kredi kullanılmış olabilir.

Servis başvurusu https://elevenlabs.io/docs/api-reference/text-to-speech/convert

# Harici ses kayıtlarını ekleme

Her dil için 124 anahtarın 92’sinde dosya mevcut. INSTALLED dosyanın kurulu olduğunu, MISSING harici kayıt olmadığını belirtir. Henüz kaydedilmemiş konuşmaların altyazısı gösterilir. Canavar efektlerinin 6’sında dış dosya, 18’inde oyunun kendi sesi kullanılır.

İki dilde eksik dosya kökleri

P_CUSTOMER_1, C3_CALL_1, C3_CALL_3, C3_CALL_5, C5_SEC_1, C5_SEC_2, C5_SEC_3, C5_SEC_4, C5_SEC_5, C5_SEC_6, C5_TAPE_1, C5_TAPE_2, C5_TAPE_3, C5_TAPE_4, C5_TAPE_5, V5_RESIDENT, V5_TAPE, V5_SEC, V5_SEC2, V6_G1, V6_G2, V6_G3, V6_G4, V6_G5, V6_T1, V6_T2, V6_T3, V6_S1, V6_S2, V6_S3, V6_S4, RX_IMPACT

1. VOICE_RECORDING_MANIFEST.csv dosyasını UTF-8 ve virgülle ayrılmış metin olarak aç. Türkçe için turkish_dialogue, İngilizce için english_dialogue sütununu kullan. Sadece metni seslendir. Rol, yönlendirme ve tetikleyici sütunlarını okutma. RX_ satırlarındaki köşeli parantezler sözsüz oyunculuk talimatıdır.
2. Her rol için tutarlı, kullanımına izin verilen bir ses seç. İki dilde aynı karakter için benzer tını ve yaş kullan. Ayrı dosyalar üret. Türkçe ve İngilizceyi bir kayıt içinde birleştirme. Kayıtları tek kanallı PCM WAV, 16 bit, 48 kHz ve taşmasız hazırla. Başta en çok 80 ms, sonda yaklaşık 150 ms boşluk bırak. Müziği, telefon filtresini, yankıyı ve taklit bozulmasını kayda ekleme. Kısa gözlemleri tek nefeste oku. C5_TAPE_4 içindeki sıfır dahil dört rakamı ayrı söyle.
3. res://, project.godot dosyasının bulunduğu klasördür. Örneğin ilk güvenlik aramasını assets/voice/tr/V6_S1.wav ve assets/voice/en/V6_S1.wav olarak koy. Büyük küçük harfleri koru. Her dil ve anahtar için tek dosya tut. Ogg Vorbis, WAV, MP3 sırası ile aranır. Aynı oyuncunun repliği varlık tarafından tekrarlandığında oyun aynı dosyayı efektle kullanır.
4. MONSTER_AUDIO_MANIFEST.csv içindeki dosyaların 30’unun de oyun için üretilmiş karşılığı var. Orijinaller assets/audio içindedir. İstediğin sesleri kuru mono olarak yeniden üret ve örneğin assets/monster/m6_attack.wav konumuna koy. Burada WAV, OGG, MP3 sırasıyla önceliklidir. Klasör boşsa özgün sesler çalar. Saldırı, adım ve çarpma seslerinde başlangıca boşluk ekleme. Şiddet ve süreyi orijinale yakın tut.
5. Godot editöründe içe aktarmanın bitmesini bekle. Tek seferlik dosyalarda döngüyü kapat. Çalışan oyunu yeniden başlat. Dağıtım için yeniden dışa aktar. Paketlenmiş PCK yanına klasör kopyalamak yeterli olmaz.
6. Proje dizininde isteğe bağlı olarak Python 3.10+ ile `python tools/check_recordings.py --list` çalıştır. Araç eksikleri ve birden çok biçimi kontrol eder. Dosya varlığı sesin doğru, lisanslı veya kaliteli olduğunu göstermez.
7. Ayarlarda metin ve ses dilini ayrı seç. Telefonda V6_S1 ile asansör içindeki V6_S3’ü karşılaştır. Kayıt yoksa diğer dil otomatik çalmaz. Altyazı okuma süresi kullanılır. Ses varsa temel süre dosya uzunluğunun oynatma hızına bölümüdür. Ardışık diyaloglarda 0,35 sn pay vardır. HUD ayrıca kısa görünme ve sönme animasyonu uygular. Hareket sırasında söylenen bağımsız yorumlar sonraki olayla örtüşebilir.

## Kapsam

Konuşulan cevaplar, eski ve yeni kayıtlar, taklitler, etkileşim yorumları ve iki son dahildir. Ekranda kalan müşteri mesajları, evrak, fotoğraf açıklaması ve C5_TAPE_6 sessizliği seslendirilmeyecek. V5_HOME ile C6_ME_1 asansör sonuna, V5_FREE merdiven sonuna aittir. Sözsüz tepkiler her iki dilde aynı lisanslı dosya kullanılarak doldurulabilir. Kaynak ve izin belgelerini proje dışında sakla. Oyun harici servise bağlanmaz ve API anahtarı istemez.
