# FLOOR 13 · Phase 9 · Extreme Horror & Survival

**Motorla başlamak için Yeni Oyun seç.** Devam Et eski kaydı açabilir. Kaynak proje Windows için hazırlanmıştır. EXE dahil değildir. Karakter replikleri iki dilde altyazılıdır. İki dilde 92’şer ses dosyası ve 6 harici yaratık efekti kurulu. Eksik replikler altyazıyla oynar.

## İlk sürüş

1. 03.08’de açık telefondan adresi kontrol et. **E** ile onayla. Tekrar **E** ile motoru çalıştır.
2. **W** gaz, **S** fren, **A/D** yön verir. Virajlarda hızını düşür. **Ctrl** basılıyken şeride ortalarsın. Gaz vermeden ilerleyemezsin. Son metrelerde hız ve park çizgisi desteklidir.
3. Park noktasında **E** ile kontağı kapat, tekrar **E** ile in. Kutuya dönünce **E** ile paketi al. Giriş panelinde telefondaki daireyi ara.
4. Kumandada sol çubuk sürüş, A onay ve RB ortalama. Ayarlar → Korku ve kontroller → Yönlendirme ve ses bölümünde görev paneli, ipuçları, saydamlık, boyutlar, kayıt dili ve ses grupları bulunur. Kamera hareketi ayarını azaltabilirsin.
5. Sürüş ortasında kapatırsan siparişe dönersin. Parkı onaylayınca inişten önceki aşama kaydedilir. Paketi alınca yaya bölümü kaydedilir.

## Phase 9

Bu sürüm ani yakın çekimler, yüksek gerilim ve kısa ışık değişimleri içerir. İlk açılışta ses düzeyini düşük tut. Korku yoğunluğu, kamera hareketi, ışık azaltma ve ani ses düzeyi ayrı ayarlanabilir.

**G** paketi bırakır, **E** yakından alır. **V** uygun kapıyı kontrol eder. **B** saklanırken nefesi tutar. **M** zili susturur. Önceki profil zorluk numarasını korur. Eski Normal artık Zor seviyesine denk geliyor. Ayrıntılar için CONTROLS.md ve KNOWN_ISSUES.md dosyalarına bak.

**QuickPlay** needs the Godot 4.8 application. Extract the whole archive, run Oyna.cmd and select Godot. Choose New Game for the introduction. Both packages share the same user profile. Back up the profile before switching versions. See CONTROLS.md for new inputs and TEST_REPORT.md for verification limits.

Kaynak projeyi kullanıyorsan aşağıdaki Windows bölümüne geç. Ayrı QuickPlay paketinde içe aktarma gerekmez. O paketin tamamını çıkartıp Oyna.cmd ile bilgisayarındaki Godot 4.8 uygulamasını seç. İki paketi karıştırma. Oynarken Godot dışında Steam, Python, internet veya bir ses hizmeti gerekmez.

Yeni kamera olayını görmek için ikinci bölümde elektriği geri getirdikten sonra koridordaki ekranı izlemeyi sürdür. Önceki kayıtlarda bu noktayı geçtiysen sahne atlanır. Eski kayıtlar aynı klasörü kullanır. Önce aşağıdaki yedekleme notunu oku.

Yüzün Blender ön izlemelerini docs/Creature.png ve docs/Watch.png içinde görebilirsin. Eksik sesleri MISSING_RECORDINGS.csv listeler. Test ve donanım sınırlarını TEST_REPORT.md ve PERFORMANCE_REPORT.md açıklar.

## Oynanış

Kısa sürüşten sonra görevleri sol üstte takip et. Sipariş geçmişi ve personel kayıtlarındaki tarihleri karşılaştır. Dolap yanında H ile isteğe bağlı saklanabilirsin. Hikâyede H ile saklanman istendiğinde yeşil ışığı bul, feneri kapat ve adımlar uzaklaşınca H ile çık. Ctrl ile eğilerek yürü. Sol üstteki görev ve gecikmeli ipuçlarını takip et. Yeni bölümdeki belgeler gizli son için ek koşul oluşturmaz.

Önceki kayıtlarını korumak için oyunu kapatıp %APPDATA%\Godot\app_userdata\FLOOR 13 klasörünü yedekle. Geri dönmek için önceki ZIP’i ayrı klasörde aç ve yedeklediğin profili geri yükle. Geri dönüş için sesli Phase 8 arşivini koru.

Kayıt hazırlığı için VOICE_INTEGRATION.md, VOICE_RECORDING_MANIFEST.csv ve MONSTER_AUDIO_MANIFEST.csv dosyalarını kullan. Tam rapor DEVELOPMENT_STATUS.md ve TEST_REPORT.md içinde. Bunlar ve docs/Creature.png sürprizleri açıklar.

## Windows’ta başlatma

**Kısa yol** ZIP’in tamamını çıkar. Oyna.cmd dosyasını aç ve Godot 4.8 uygulama dosyanı seç. Başlatıcı Windows PowerShell üzerinden önce içe aktarır, ardından oyunu açar. Windows üzerinde denenmedi. Editör yolunu da kullanabilirsin.


1. ZIP’i yeni bir klasöre çıkar. Eski proje klasörünün üzerine yazma.
2. Godot 4.8 proje yöneticisinde **İçe Aktar / Import** ile bu klasördeki **project.godot** dosyasını seç. Varlıkların içe aktarılması bitince F5’e bas.
3. Ayarlarda Türkçe dilini seç. İlk deneme için Orta grafik ve Normal zorluk önerilir. Zorluk seçenekleri Normal, Zor ve Kâbus.
4. E ile etkileşime gir, Shift ile ileri koş, Ctrl ile eğil. Q telefonu açar. 1, 2 ve 3 sekmeleri değiştirir. Uzun metinleri Page Up / Page Down veya Shift + fare tekerleğiyle kaydır.
5. Güvenlik odasında yeşil ışıklı kapıyı izle. Bakım odasına geçince arkana dönüp E ile kapıyı sürgüle.

H ile yakındaki ek nesneyi kullan veya saklan. F ışığı açar. R yedek pili takar. Ayarlar → Korku ve kontroller bölümünde korku yoğunluğu, nefes, nabız, ani ses, dayanıklılık göstergesi ve kumanda seçenekleri bulunur. Ayrıntılar GAMEPLAY_SYSTEMS.md içinde.

**Kayıtlar** önceki sürümlerle aynı Windows kullanıcı klasöründe tutulur. İlk yedek progress.cfg.original adıyla saklanır. Daha önce bir yedek oluştuysa otomatik olarak yenilenmez. İki sürümü dönüşümlü deneyeceksen önce %APPDATA%\Godot\app_userdata\FLOOR 13 klasörünün bir kopyasını al. Geri dönmek için oyunu kapat, mevcut progress.cfg dosyasını farklı adla sakla ve eski kopyayı progress.cfg adıyla geri koy. Ayarlar settings.cfg içindedir.

**Ölçüm ve test** için PERFORMANCE_REPORT.md ile TEST_REPORT.md dosyalarına bak. Bu paket Godot kaynak projesidir. Bu ortamda 4.8 ile görüntüsüz test edildi.

## Windows x64 export

Godot 4.8 içinde Editor → Manage Export Templates ile aynı sürümün şablonlarını kur. Project → Export → Windows Desktop → Export Project yolunu izle. Yeni ve boş bir klasörde FLOOR13.exe adını seç. EXE, PCK ve üretilen DLL dosyalarını birlikte tut. Dağıtımdan önce motor lisanslarını ekle ve oyunu temiz bir Windows hesabında dene.

## Teknik notlar

HORROR_DESIGN.md ve ENTITY_AI.md karşılaşmaları açıklar ve spoiler içerir. Ses kaynakları AUDIO_DESIGN.md içinde. KNOWN_ISSUES.md doğrulama sınırlarını listeler.

## Project

First-person psychological horror, Godot 4.8 (Forward+, Jolt, D3D12), Turkish and English. The complete story: a prologue, six chapters and two endings.

`STORY_BIBLE.md` contains spoilers. Current state: `DEVELOPMENT_STATUS.md`. Test results: `TEST_REPORT.md`.

## Launch

Open the folder in Godot 4.8 and press **F5**, or:

```
godot --path .                          # play
godot --path . res://tests/benchmark.tscn -- --live    # security practice, progress writes disabled
```

Checkpoints: `dispatch arrival prologue ch1 ch2 ch3 ch3_security rescue archive misdial ch4 ch4_room ch4_chase ch4_after hunt ch5 ch5_collapse ch6 ch6_stairs`

On a fresh copy without the `.godot` folder, let the editor import once first. The CSV is the source for both translations.

## Controls

Start Game for the new prologue. E / pad A reviews, starts, parks, dismounts and takes the package on separate presses. W accelerates, S brakes, A/D steer. Use the left stick on pad. Hold crouch (Ctrl / RB) for lane assistance. The engine stops at the destination when you confirm parking.

| Key | Action |
| --- | --- |
| W A S D / arrows | Move |
| Mouse | Look |
| Shift | Run (forwards) |
| Ctrl or C (hold) | Crouch |
| E | Interact, take the photo, close a note |
| Q or Tab | Raise or lower the phone |
| 1-3 or mouse wheel | Phone pages: delivery, messages, notes |
| F | Flashlight |
| Esc | Pause, back |

Language (Turkish/English), graphics, volume, sensitivity, camera motion and reduced flashing are under Settings. The first launch follows the system language and shows a content warning.

The game saves by itself at every checkpoint. **Continue** and **Endings** appear in the main menu once there is something to show. Progress is in `user://progress.cfg`; deleting it resets the game.

## Layout

| Path | Purpose |
| --- | --- |
| `main.tscn`, `scripts/core/` | Application flow, play session, settings, audio |
| `scripts/player/`, `scripts/interaction/` | Controller, interaction ray, interactables |
| `scripts/elevator/` | Lift state machine and cabin |
| `scripts/environment/` | 13th floor (`building`, `rooms`), street and lobby (`ground`), staircase (`stairs`), doors, lamps, materials |
| `scripts/story/` | Story engine, one script per chapter, random glimpses (`haunting`) |
| `scripts/entity/` | Entity controller, procedural animation, couriers |
| `scripts/phone/`, `scripts/cctv/` | The in-world phone; cameras and screens |
| `scripts/loop/`, `scripts/horror/`, `data/loops.json` | Look and ambience of the corridor per chapter |
| `scripts/ui/`, `localization/strings.csv` | HUD, keypad, menus, text |
| `shaders/`, `assets/` | Surface shaders, generated textures, meshes and sounds |
| `tools/` | Offline procedural baking scripts and recording audit. Preserve external audio separately. |
| `tests/` | Test suite, screenshots, benchmark |

## Editing the story

- **A chapter** is one script in `scripts/story/` that reads from top to bottom: `await until(["zone:mid"])`, `await say("C1_ME_1")`, `message(...)`, `offer("telephone")`. The vocabulary is in `chapter.gd`.
- **A checkpoint** is an entry in `Story.CHECKPOINTS` plus a `story.mark("id")` where it is reached.
- **The look of the corridor** (lamps, decay, fog, numbers, ambience) is in `data/loops.json`, one entry per chapter.

## Replacing sounds

Put an `.ogg`, `.wav` or `.mp3` with the same base name in `assets/audio/`. `.ogg` is preferred over `.wav` if both exist. Names starting with `loop_` are looped.

## Adding voices

The project includes 92 files per language. Unrecorded dialogue retains subtitle timing. Put a recording at `assets/voice/<tr|en>/<LINE_KEY>.ogg` (or `.wav`, `.mp3`) and it enables playback for that line and language. Consult `VOICE_RECORDING_MANIFEST.csv` for recording keys, including both endings. The recording selector works independently of subtitle language. Lines the entity imitates reuse the original recording with an effect.

## Tests

```
godot --headless --fixed-fps 60 --path . res://tests/run_tests.tscn
godot --headless --fixed-fps 60 --path . res://tests/run_tests.tscn -- --only=true_escape --fast
godot --path . res://tests/shots.tscn -- <output folder> [name filter]
godot --path . --resolution 1920x1080 res://tests/benchmark.tscn
```

With a window instead of `--headless`, `--capture=<folder>` saves a picture at every passed check. To keep test windows from taking keyboard focus (stray keys would disturb the bot), put this in a temporary `override.cfg` and delete it afterwards:

```
[display]
window/size/no_focus=true
```

Close other running copies of the game before using the benchmark.
