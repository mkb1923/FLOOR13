# Phase 8 · Konumsal ses

Yaratık, çıplak ayak ve mekândaki konuşmalar için en fazla 12 zayıf başvuru tutulur. Her 55 ms aralıktan sonra ilk fizik adımında en fazla üç kaynağın dinleyiciye doğru yolu sınanır. Duvar arkasında kesim frekansı 1450 Hz hedefine yaklaşır. Ses düzeyi en çok 4,5 dB düşer. Engel kalkınca yalnızca bu kayıp geri verilir. Duran kaynak sonraki kontrolde sıradan çıkar. Anlatımdaki ilk kayıtta ses monitörden, tekrarında sandalyeden gelir. Algısal denge kulaklıkla değerlendirilmedi.

# Phase 7 · Ses düzeni

184 dil dosyası, 6 harici canavar efekti ve 108 paket sesi, toplam 298 WAV. Her dilde 89 konuşma ve 3 sözsüz tepki kurulu. Karakter dosyaları 24 veya 48 kHz, harici canavar efektleri 48 kHz. Tümü mono. Kaynak WAV dosyalarına normalizasyon veya yeniden örnekleme uygulanmadı.

Ses yolu otomatik dil, TR ve EN ayarlarını izler. 28 kayıtlık önbellek, telefon ve telsiz filtreleri, oda yankısı, taklit perdesi ve altyazı süresi kullanılır. Sahneden çıkarken ses düğümleri sonlandırılır. RX_IMPACT bekleniyor. Bu anda önceki oyunun darbe ve soluk efektleri çalar.

Canavar sesleri için önce assets/monster, ardından assets/audio aranır. Dinleyici ile konumsal kaynak arasına duvar girdiğinde izlenen kaynaklara ek filtre ve seviye azaltımı uygulanır. Bu bir akustik oda simülasyonu değildir. Nefesler efor, korku, saklanma ve diyalog durumuna bağlıdır. Ana çıkış sınırlayıcısı korunur. Gerçek kulaklık testi yapılmadı.

Kayıt listeleri ve eksikler için VOICE_INTEGRATION.md dosyasını kullanın.
