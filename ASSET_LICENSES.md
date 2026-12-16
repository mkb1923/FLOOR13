# Phase 9 · Kaynak ve izin envanteri

| Varlık | Kaynak ve durum |
|---|---|
| assets/cover.webp | Proje sahibinin bu sürüm için verdiği kapak. Orijinal ikili dosya korundu. Geniş ekran yerleşimi çalışma anında cover.gdshader ile yapılır. |
| assets/voice/tr ve en | Sağlanan Phase 6 arşivinden aynen alınan 184 WAV. Üretici, ses sahipliği ve kullanım izni belgesi doğrulanmadı. |
| assets/monster | Aynı arşivden altı harici WAV. Dağıtım ve ticari lisans belgelerini yayımdan önce sağlayıcıyla doğrulayın. |
| assets/audio | Önceki projede üretilen 108 WAV. bake_audio.gd, sound_design.py, night_audio.py ve bellkeeper.py bu seslerin üretim kaynaklarıdır. Bu sürümde tekrar üretilmedi. |
| assets/textures/patina.png | Bu proje için yazılan tools/surface7.py ile üretilen 1024² özgün maske. NumPy, SciPy ve Pillow çevrimdışı araçlar. |
| assets/meshes, kalan yüzeyler ve oyun içi nesneler | Phase 6 rigleri, özgün prosedürel ağlar, gölgelendiriciler ve doku fırınlama araçları. Yeni nesneler oyun kodunda üretilir. |
| assets/meshes/entity.res ve keeper_coat.res | Sağlanan gövdeyi değiştiren ve yeni kumaş ağını oluşturan özgün tools/tailor.gd. Rig ve temel ağ projenin önceki sürümünden. |
| docs/Creature.png ve docs/Watch.png | Yeni yüzün Blender ön izlemeleri. Oyun ekran görüntüsü değildir. |
| assets/meshes/grin.res ve shaders/grin.gdshader | tools/grin.py ve tools/grin.gd ile bu proje için oluşturulan yüz, saç ve diş geometrisi. Önceki rig ve deri dokusu üzerinde çalışır. Harici karakter ve hareket paketi alınmadı. |
| assets/audio/p9_*.wav | tools/howl9.py ile üretilen altı özgün sözsüz ses efekti. Kayıtlı insan sesi içermez. Süre ve yollar MONSTER_AUDIO_MANIFEST.csv içinde. |
| Motor, ayna ve el detayları | Proje içindeki MeshBatch ile üretilen geometri ve eklem hareketleri. Yeni üçüncü taraf veri paketi yok. |
| icon.svg, assets/startup.png ve docs/floor13.ico | Bu sürüm için çizilen özgün 13 simgesi. PNG ve ICO dönüşümleri Inkscape ve ImageMagick ile yapıldı. |
| Yeni oyun içi geometri ve gölgelendiriciler | Özgün GDScript ağları, eklem animasyonları ve yüzey kodu. Dış model paketi veya hareket yakalama verisi kullanılmadı. |

## Dağıtım öncesi

Bu envanter bağımsız bir kullanım lisansı vermez. Sağlanan seslerin, kapak görselinin ve önceki projenin yayımlama hakları proje sahibince doğrulanmalı. docs/ASSET_HASHES.sha256 dosya bütünlüğünü sınar. Kaynak ve QuickPlay paketlerine Godot ikilisi, Steam SDK’sı, özel ses modeli, API anahtarı veya üretilmiş ek konuşma dahil edilmedi. Motoru bir çalıştırıcıyla dağıtırken Godot lisans metnini ve ilgili üçüncü taraf bildirimlerini birlikte sunun. https://godotengine.org/license/
