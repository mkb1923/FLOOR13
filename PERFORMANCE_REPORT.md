# Phase 9 · Performans ölçümü

**RTX 4070 Laptop üzerinde 1080p / 60 FPS henüz doğrulanmadı.** Buradaki değerler Linux Godot 4.8 headless modunda iki process_frame arasındaki duvar saati farkıdır. Görüntü üretmeyen 64 × 64 ortamda GPU süresi sıfır bildirilir. Bu değerleri ekrandaki FPS’ye çevirmek veya grafik ayarlarının hızını bunlarla sıralamak doğru olmaz. Aynı ortamda başka testler de yürüdü.

Her konumda 60 ısınma karesi ve 600 ölçüm var. Toplam 16.800 örnek. CCTV sütunu istenen kamera güncellemelerini sayıyor. Gerçek çizim süresini ölçmüyor. Tam çıktı docs/benchmark.txt içinde.

| Ayar | Konum | p50 ms | p95 ms | p99 ms | CCTV |
|---|---|---:|---:|---:|---:|
| LOW | street | 0.76 | 1.28 | 2.17 | 0 |
| LOW | lobby | 0.65 | 0.97 | 2.47 | 0 |
| LOW | corridor | 0.62 | 0.83 | 1.24 | 0 |
| LOW | flat | 0.63 | 0.85 | 1.34 | 0 |
| LOW | security | 0.66 | 0.84 | 1.23 | 420 |
| LOW | stairs | 0.65 | 0.84 | 1.18 | 0 |
| LOW | passage | 0.70 | 0.89 | 1.22 | 0 |
| MEDIUM | street | 0.69 | 0.89 | 1.39 | 0 |
| MEDIUM | lobby | 0.74 | 1.04 | 1.45 | 0 |
| MEDIUM | corridor | 0.73 | 0.97 | 1.24 | 0 |
| MEDIUM | flat | 0.67 | 0.87 | 0.97 | 0 |
| MEDIUM | security | 0.71 | 1.05 | 1.72 | 450 |
| MEDIUM | stairs | 0.69 | 0.97 | 1.33 | 0 |
| MEDIUM | passage | 0.66 | 0.88 | 1.01 | 0 |
| HIGH | street | 0.65 | 0.89 | 2.25 | 0 |
| HIGH | lobby | 0.67 | 0.92 | 1.30 | 0 |
| HIGH | corridor | 0.65 | 0.92 | 1.39 | 0 |
| HIGH | flat | 0.69 | 0.91 | 1.04 | 0 |
| HIGH | security | 0.70 | 0.88 | 1.14 | 481 |
| HIGH | stairs | 0.73 | 0.98 | 1.22 | 0 |
| HIGH | passage | 0.81 | 1.04 | 2.74 | 0 |
| ULTRA | street | 0.68 | 0.95 | 1.70 | 0 |
| ULTRA | lobby | 0.76 | 1.02 | 1.74 | 0 |
| ULTRA | corridor | 0.71 | 0.95 | 1.51 | 0 |
| ULTRA | flat | 0.65 | 0.79 | 0.91 | 0 |
| ULTRA | security | 0.66 | 0.85 | 1.05 | 540 |
| ULTRA | stairs | 0.65 | 0.84 | 1.05 | 0 |
| ULTRA | passage | 0.66 | 0.86 | 0.97 | 0 |

## Uygulama ve sonraki kontrol

Yüz geometrisi yakındaki saldırı ve dünya modeli arasında paylaşılıyor. Ayna olayı ek kamera gerektirmiyor. Yakın saldırı efektleri önceden yükleniyor. Kapı ve çevre algılama yaklaşık 0,14 saniye arayla çalışıyor. Testler güvenlik odasında kare başına en çok bir kamera güncelleme isteğini ve takip başlarken canlı yayınların kapandığını denetliyor. Gerçek VRAM kullanımı, ilk shader derlemeleri ve uzun oturumlarda ses belleği ölçülmedi.

Diğer örnekleri kapatıp hedef makinede proje klasöründen aşağıdaki komutu çalıştır. Godot PATH üzerinde yoksa uygulamanın tam yolunu kullan.

```
godot --path . --resolution 1920x1080 res://tests/benchmark.tscn
```

Çıktıdaki pencere boyutunu ve GPU adını doğrula. Medium ve High için özellikle security, passage ve stairs satırlarını 16,67 ms kare bütçesiyle karşılaştır. Soğuk başlangıç, kovalamaca ve asansör geçişlerinde de ayrı bir kayıt al. Sabit noktalar bu ani yükleri temsil etmez.
