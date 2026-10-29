# LittleGod — 3D Dönüşüm Ana Çalışma Talimatı

Tarih: 29 Ekim 2026. Çalışma dizini: D:/LittleGod.
Bu belge mevcut projede uygulanacak görev tanımıdır; tamamlanmış iş raporu değildir.

## 1. Misyon

LittleGod'un oynanabilir savaş deneyimini gerçek 3D'ye dönüştür. Kahraman, dört macera bölgesi, ortak av, moblar, bosslar, silahlar, animasyonlar, beceriler ve efektler bu kapsamdadır. Şehir, işçiler, üretim ve şehir görünümü şimdilik mevcut 2D sisteminde kalacak. Şehri silme; eski şehir ekranını yeni 3D savaşın sonucu olarak sunma. Şehirden sefere gidip gerçek savaş, XP ve ganimet kazanarak dönme döngüsünü tamamla.

Tek bir bütün hedefe bağlı çalış. Her küçük dosyadan sonra işi bitirmiş gibi durma. Çalışmayı bağımsız doğrulanabilir aşamalara böl, fakat gerekli uygulama ve testleri yürütmeye devam et. Kısa ilerleme bilgisi ver; uzun planı tekrar tekrar anlatma. Tamamlanmayan şeyi tamamlanmış ilan etme. Her aşamanın durumunu dosyada tut; oturum veya bağlam yenilendiğinde buradan devam et. Sıfır hata garantisi verme: kabul testleri ve gözlenmiş kusurlarla konuş.

## 2. İncelemeyle doğrulanan başlangıç durumu

- Motor Godot 4.7.2; mevcut proje GL Compatibility/GLES3 kullanıyor. Doğrulanmış masaüstü runtime tools/godot/Godot_v4.7.2-stable_win64_console.exe. Ana sahne scenes/main.tscn, yatay 1280×720 temel görünüm.
- scenes/adventure.tscn, scripts/adventure_scene.gd içindeki Node2D sunumu açıyor. Mevcut sahne CharacterBody2D, Camera2D, sprite ve 2D efektlere bağımlı. Tipleri körlemesine Node3D yaparak dönüşüm yapılamaz.
- scripts/adventure.gd: enter/step/exit, hasar, heal, drop, defeat_enemy, pickup ve interact için mevcut kurallar. STEP=50, sahne simülasyonu .05 saniye adımlıyor. Bu kurallar birinci geçişte korunacak.
- scripts/regions.gd: wildwood, iron_hills, ashen_desert, sanctuary. Haritalar scripts/wildwood_map.gd, iron_hills_map.gd, ashen_desert_map.gd, sanctuary_map.gd. İncelenen haritalar 960×1440 mantıksal alan, START=(240,1260) kullanıyor. Her bölgenin kaynak ve etkileşim noktaları farklı.
- scripts/adventure_3d_coordinates.gd ilk koordinat adapteridir: 40 mantıksal birim=1 metre, x→X, y→Z. Testi gerçek bölge harita engellerinin merkez ve boyutlarını dönüştürüyor. Bu bir 3D oyun motoru veya fizik doğrulaması değildir.
- scenes/three_d/wildwood_study.tscn ve scripts/wildwood_3d_study.gd yalnızca zemin, kapsül, ilkel ağaçlar ve harita engellerinin görsel taslağıdır. Bunları üretim karakteri veya oynanabilir dönüşüm olarak sayma.
- assets altında yapılan dosya taramasında .glb/.gltf/.fbx/.blend karakter modeli bulunmadı. Gerekli modellerin mevcut olduğunu varsayma; lisanslı model ve animasyon edinme/üretme işi var.
- scripts/rpg_progression.gd, hero.gd, armory.gd, equipment_sets.gd: sınıflar, statlar, beceriler, kuşanma, yükseltme/ışıma ve rezervasyon kuralları. Yeni sunum bunlara bağlanmalı.
- scripts/persistence.gd: checksum/payload, doğrulama, normalleştirme, yedek ve offline ilerleme. Kayıtların JSON alanlarına Godot Node/Resource nesnesi yazılamaz.
- scripts/parallel_play.gd ve main.gd: şehir üretimi macera sırasında ilerler; pause/modal/suspension davranışları mevcut. Dönüşüm bunları bozmamalı.
- scripts/shared_hunt.gd ve server/LittleGod.Api/WorldHub.cs: ortak av ayrı WebSocket simülasyonudur. Sunucu 100 ms tick, yetkili konum/HP/MP/XP/öz, cooldown, bir kullanımlık giriş bileti ve ödül kaydı kullanır. Yerel sefer mantığını online oyuna otorite olarak bağlama.
- Güncel yerel sade UI sürümü 114'tür. Herkese açık eski istemcinin aynı sürüm olduğunu varsayma. docs/STATUS.md ve gerçek APK manifestini kontrol et.
- Tarihsel test raporlarında 822 oyun kontrolü ve ek UI/online kontrolleri var. Bunlar yeni 3D sürümün geçtiği anlamına gelmez; yeni çalışmada tekrar koşulanları ayrı raporla.

## 3. İlk çalışma ve güvenli başlangıç

1. AGENTS.md/GODOT_AI.md varsa oku. Git durumunu, aktif branch'i, kullanıcı değişikliklerini, devam eden süreçleri ve doğru runtime'ı tespit et. Kullanıcının mevcut değişikliklerini geri alma. Özellikle önceden bulunan addons/godot_forge/LICENSE silinmesini bu işe dahil etme.
2. docs/STATUS.md, KNOWN_ISSUES.md, PARALLEL_ADVENTURES.md, ONLINE_ENTRY_BETA.md ve mevcut test raporlarını oku. Çalışan 2D seferde gerçek görüntü al ve giriş-hareket-saldırı-beceri-drop-eve dönüş akışını kaydet.
3. Gerçek fixture/kayıt kopyalarıyla eski sürümden devam etmeyi doğrula; oyuncunun asıl kayıtları üzerinde test yapma.
4. docs/3D_MIGRATION_STATUS.md oluştur: her bölüm için bekliyor/uygulanıyor/test edildi/eksik, dosyalar, son çalıştırma komutları, ölçümler, bilinen sorunlar. Prototip ve üretim yolunu açık ayır.

## 4. Mimari kararlar

### 4.1 Simülasyon ile sunumun ayrılması

Mevcut Adventure.step ve bölge durumunu mantıksal koordinatlarda koru. Yeni 3D scene/controller, giriş niyetini mevcut komut şemasına çevirsin; sonuçları actor view, HUD, ses ve VFX'e iletsin. Aynı saldırıyı hem animasyon callback'inde hem simülasyon tick'inde hasarlandırma. AnimationPlayer görsel zamanlamayı izlesin; tek yetkili hasar kararı mevcut savaş kurallarında kalsın. Güncel kuralları değiştirmek gerekiyorsa ayrı açık karar, sürüm ve test yaz.

Yerel simülasyon ile fizik hareketinin iki farklı konum üretmesini engelle. Başlangıçta mantıksal harita hareket/engel kurallarını adapter üzerinden kullanmak kabul edilir; bunu tam 3D fizik olarak adlandırma. CharacterBody3D tabanlı hareket geldiğinde tek yetkili konumun hangisi olduğunu belirle. Eğim/yükseklik gibi yeni oynanış özelliklerini ilk geçişte ekleme; gerekiyorsa ayrı sürümle.

### 4.2 Koordinatlar

40 mantıksal birim/metre dönüşümünü tek dosyada tut. Yükseklik metre cinsinden Y; mevcut kayıt x/y değerleri aynı anlamda kalır. Kamera dönüşü, oyuncu facing'i, joystick, world-to-screen HUD ve ağ konumları aynı adapteri kullanır. Float drift, yön işareti, ölçekten doğan saldırı mesafesi ve negatif koordinat testleri zorunlu. Hedef seçmek için gerçek Camera3D projection/raycast kullan; eski CanvasItem transformunu kullanma.

### 4.3 Sahne düzeni

Godot editöründe düzenlenebilir .tscn/.tres sahneler kur. Önerilen roller: Expedition3D kök, WorldEnvironment/Sun, CameraRig, Terrain, Collision, Navigation, Actors, Interactables, Effects, Audio, ayrı CanvasLayer HUD. Karakter ve düşmanlar instance edilebilir sahneler; Skeleton3D, AnimationPlayer/AnimationTree, silah attachment, collider ve selection marker ayrı düğümler. Sadece dinamik spawn/pool işleri runtime koduyla kurulsun. Büyük tek dosya ve her kare yeniden geometri oluşturma kullanma.

### 4.4 Geçiş ve hata durumu

İlk dikey kesit doğrulanana kadar 3D yolu açık geliştirme seçeneğiyle aç; asıl oyuna boş harita koyma. Hedef kabul testleri geçince yeni seferleri 3D'ye yönlendir. Ortada kalan kayıt için sahne ve durum yeniden kurulabilmeli. Yüklenemeyen model, bozuk bölge veya bağlantı hatasında okunur mesaj ve güvenli dönüş sağla. Geri dönüş eski save'i sıfırlamak değildir.

## 5. Görsel hedef ve asset üretimi

Stil: mobilde okunur, tutarlı fantastik 3D. Referansların ekipman ağırlığını, sınıf siluetlerini ve savaş okunurluğunu örnek al. Farklı oyunlardan uyumsuz modelleri rastgele birleştirme. Ölçek, materyal paleti, ışık, texel density ve kamera mesafesi için kısa sanat kılavuzu oluştur.

Kahramanlar gerçek 3D mesh olacak; kameraya dönük 2D resimler nihai çözüm sayılmaz. İlkel kapsül yalnızca teknik blokaj. Her yeni asset için kaynak URL, lisans, indirme tarihi, uyarlama ve dosya yolu kaydı tut. Kod deposunun lisansı karakter modellerini otomatik kapsamıyor. Kullanıcının verdiği LibreKO, LibreKO-Assets, LibreKO-vscode, Open-KO/KnightOnline, SandalCore, wiki.korehberi.com ve kobugda.com/drops kaynaklarını amaçlarına göre incele; edinilemeyen veya izin bilgisi bulunmayan içeriği açıkça işaretle. Modelleri dışarıdan almak mümkün değilse özgün model/rig üret; bunun kalitesi ve kapsamı dürüstçe gösterilsin. Ücretli alım veya servis başlatma.

Warrior: ağır zırh, kalkan/büyük silah; Priest: tören zırhı, topuz/kalkan, kutsal renkler; Mage: cüppe, asa ve elementler; Rogue: hafif zırh, yay veya çift hançer. Aynı sınıfın çantadaki ve sahnedeki tasarımı tutarlı olsun. Aynı item iki birime atanmasın. Weapon sockets ve zırh parçaları görünür biçimde değişsin. Upgrade/rebirth glow gerçek item durumundan beslensin; her itemi sürekli parlatma.

## 6. Kamera ve kontrol

Perspektif üçüncü şahıs/izometrik arasında okunur varsayılan açı belirle; takip mesafesi, pitch, yaw ve FOV ayarlanabilir olsun. Oyuncu öne ilerlerken kamera hareketi anlaşılır, yumuşak ve düşük gecikmeli olsun. Sphere/ray collision ile duvar arkasına geçme ve zeminin altına inme önlensin. Kamera oyundan kopuk serbest uçuş yapmasın. Dar tapınak odaları için duvar/çatı gizleme veya kısa mesafe kamera davranışını doğrula.

Sol joystick/WASD kamera eksenlerine göre yürüsün. Sağ alan sürükleme kamera; pinch zoom; ayrı saldırı/beceri/kaçınma/etkileşim. Her parmak kimliğini takip et; joystick parmağı kamera kontrolünü çalmasın. Touch cancel/focus loss/background/modals açıkken girişleri temizle. Klavye, fare ve gamepad varsa aynı intent arayüzüne bağla. Loot dokunması kamerayı veya karakteri yanlış hareket ettirmesin. Safe area ve Android geri tuşu gerçek davranışla test edilsin.

## 7. Savaş ve animasyon şartları

- Idle, yürüyüş/koşu, dönüş, saldırı zinciri, sınıf becerisi, dodge, hurt, ölüm ve defeated/return durumları. Blend süreleri, locomotion hızı ve ayak kayması kontrolü.
- Saldırı başladığında hedef, aim, kaynak ve cooldown doğrulansın; mana yalnızca kabul edilmiş cast'te harcansın. Aynı animasyon tekrar oynayınca ikinci ödül veya hasar doğmasın.
- Mevcut stat puanları, altı beceri/sınıf yapısı ve üç atanmış beceri slotu korunmalı. Kilit ve öğrenme koşulları gösterilmeli. Sefer sırasında sınıf/ekipman/stat değişim yasağı korunmalı.
- Menzilli atış için görsel mermi, atış zamanı, iz, isabet ve obstacle ilişkisi gerçek mevcut kurallara uysun. Hitscan mekanik görsel mermiyle gösteriliyorsa ilk aşamada bu sınırı belgeleyip zamanlamayı anlaşılır tut; kendiliğinden fiziksel projectile mekaniğine geçtiğini iddia etme.
- Priest heal/koruma, Mage element/alan, Warrior melee/savunma, Rogue menzil veya hızlı melee farkı gerçek kurallara bağlı olsun.
- Seçili düşmanda zemin halkası ve HP; vurunca kısa isabet tepkisi, sayı ve ses; hero hasarında sade geri bildirim. Warning şekli gerçek hasar alanıyla örtüşsün. Kritik/direnç/immune gibi durumları gerçek veri yokken icat etme.
- Ölümde collider/target ve AI durmalı; mevcut forgiving return/cargo ve respawn kuralları korunmalı.

## 8. Mob ve boss matrisi

assets/adventure/enemies.json üzerinden her kimlik için model, animasyon, telegraph, VFX ve test satırı oluştur:
Wildwood: wolf, thorn, spider, thornheart.
Iron Hills: stone_crawler, cave_stalker.
Ashen Desert: sand_stalker, dune_scorpion, ruin_sentinel.
Sanctuary: ancient_sentinel, sun_shade, sunward_warden.

İsim, HP, attack, defense, speed, range, warning, cooldown, XP, material/quantity ve ağırlıklı drop tablosunu koru. Özellikle Dikenyürek yönlü koni/kök desenleri ile tapınak nöbetçisi/gölge çizgi saldırıları incelenmeli. Her telegraphın başlangıç, hasar ve bitişini simülasyon fazına bağla. Ölmekte olan düşmanın aktif saldırı tetiklememesi; uzak oyuncuya/duvar arkasına hasar; patika tıkanması; hedef kaybı; aynı tick çift ölüm testleri zorunlu. Görsel saldırı ile gerçek range arasında fark varsa modeli veya efekti düzelt.

## 9. Dört bölgenin oynanabilir 3D karşılığı

### Wildwood
START, LANDMARK, CHEST, HERBS, BOSS konumları; ağaçlar, kök kapısı ve existing solids korunur. Okunur giriş patikası, kaynak alanı, düşman cepleri ve boss korusu oluştur. Ağaç dekoru ile engel footprint'i uyuşmalı. Çalı oyuncuyu tamamen kapatmasın.

### Iron Hills
Maden girişi, ore/stone kaynakları, geçitler ve dar yollar korunur. Kaynak tükenmesi 3D model ve etkileşim ikonunda görülür; yeniden girişte bitmiş kaynak otomatik dolmaz.

### Ashen Desert
Oasis/LANDMARK, ROAD, CRYSTAL ve mevcut düşman yerleşimi. Kum, kaya, harabe ve ölçülü toz etkisi. Çöl mekaniklerini koddan okuyup aynı doğrulukta görselleştir; sırf görsel için yeni zarar ekleme.

### Sanctuary
WALLS, DOORS, PLATES, SWITCHES, HAZARDS, INSCRIPTION, SECRET, TREASURE, LORE, RELIC tümü gerçek 3D nesne/alan ve etkileşimle temsil edilmeli. Taş kapı iki plaka, rün kapısı üç anahtar ve mevcut diğer açılma kuralları korunmalı. Dinamik kapılar açılıp kapanınca render, collision ve pathfinding aynı tick durumuna uysun. Trap warning/active/end periyotları görünür; yalnızca collision kutusu çizmek bitmiş oda değildir. Save/reload sonrası plaka/anahtar/sır/yadigâr durumları aynı kalmalı.

Her bölge için girişten göreve, boss/ganimete ve çıkışa oynanabilir rota kanıtı üret. Havada dekor, görünmez duvar, düşülen zemin, erişilemeyen drop ve kamera sıkışmasını kontrol et. Bölge büyütme ayrı tasarım değişikliğidir; mevcut görev mesafelerini fark etmeden katlama.

## 10. Dünya etkileşimleri, loot ve şehir bağlantısı

NPC/kapı/kaynak/chest/relic/loot üzerinde mesafe ve öncelik kuralları. Yakın nesnede açık isim/ikon; seçili nesnede anlaşılır eylem. Dolmuş depoda ganimet silinmesin, sebep gösterilsin. Toplanan loot instance ID'si tek kez işaretlensin; return mevcut cargo'yu tek kez bankalasın. Görev kabul/ilerleme/teslim bayraklarını rastgele tamamlama. Kahraman görevdeyken çalışan şehir üretimi ve offline süre hesapları korunmalı. Şehir görünümü bu aşamada 2D kalır.

## 11. Ortak av ve ağ

Yeni 3D online sahne server snapshot'larını görselleştirir; yerel Adventure.step çağırmaz. p.x/p.y değerleri X/Z'ye dönüştürülür. Enemy id, player id, class, hp/mp, attack/cast tick ve companion owner alanları korunur. Interpolation buffer, jitter ve ağ kopması davranışını belirle; uzak oyuncu teleport görünümü azaltılsın. Öldürülmüş düşmanın yeniden doğumu sunucu kararına bağlıdır.

Sunucunun şu anki kooperatif av alanı tam MMORPG değildir. 3D render geçişini PvP, tam şehir senkronizasyonu, online item otoritesi veya tam party sistemi tamamlandı diye raporlama. Mevcut auth/realm/ticket/refresh, chat, arkadaş ve ödül güvenliği korunmalı. İki gerçek hesaplı istemciyle hareket, saldırı, ölüm, XP/öz, companion, leave/rejoin ve disconnect testleri. İnternet yayını güncellenmeden önce backup ve geri alma; sırlar rapora veya Git'e girmesin.

## 12. UI, ses ve erişilebilirlik

Son sade mavi/yeşil UI dilini koru. Şehir ve savaş HUD'ları bağlama uygun; gereksiz ikinci HUD açılmasın. Üstte küçük HP/MP/XP ve hedef, minimap/bölge, sağda aksiyonlar, altta yüzen navigasyon. Başlıklar/ikonlar hizalı, etiketi olan butonlar okunur, dokunma alanları en az 48 dp hedeflenir; piksel/dp ölçeği gerçek cihaz yoğunluğuyla kontrol edilir. Uzun metin, Türkçe karakter, büyük yazı ve küçük yatay ekranda taşmalar doğrulansın.

Ses: ayak sesi yüzey, swing, impact, cast, loot, boss uyarısı, death ve return olaylarına bağlı; aynı olayı kare başına çalma. Ses havuzu ve eşzamanlı kanal sınırı. Ses kapama, titreşim ve reduce motion korunmalı. Warning yalnız renge bağlı olmasın. UI açıksa oyun girdi sızıntısı olmasın. Fareyle hover işlevlerinin mobil dokunma karşılığı bulunsun.

## 13. Performans planı

Önce gerçek ölçüm, sonra optimize et. Android'de GLES3 uyumunu başlangıç tercihi olarak koru; renderer değişikliği gerekçeli ayrı karar olsun. Tek shadowed directional light, baked/ucuz ambient, sınırlı transparan katman, makul materyal/texture sayısı. Model LOD, culling, MultiMesh dekor, texture atlas, effect pool ve uzak AI/animasyon cadence bütçeleri.

Başlangıç hedefleri: desteklenen cihazda 60 FPS/16.7 ms, battery mode 30 FPS/33.3 ms. Bunlar ölçülene kadar hedef olarak yazılır. P50/P95/P99 frame time, CPU sim/render, GPU süresi ölçülebiliyorsa, draw calls, üçgenler, texture/bellek, cold start ve bölge geçiş süresi kaydedilir. Kamera boss alanındayken ve birden fazla cast/loot varken uzun örnek alınır. FPS sayacı tek başına kanıt değildir.

Emülatör host GPU ile software/SwiftShader ölçümlerini ayır. Daha önce software backend blank-frame/shader-uniform hatası üretmiştir; boş screenshot ve shader-link hatası testi başarısız yapmalı. Physical ADB yoksa fiziksel cihaz testi iddia edilmez. Windows App Control veya güvenlik ayarları aşılmaz. Paket üretimi tek sıra çalışır; export_presets.cfg her seferinde korunur.

## 14. Sıralı uygulama ve çıkış kapıları

A — Audit ve başlangıç kanıtı: mevcut oyun döngüsü, fixture ve test baseline'ı; dosya ve asset matrisi.
B — Wildwood dikey kesit: menüden gerçek 3D sahne; kamera, input, mevcut sim, bir sınıf ve wolf; gerçek hasar/XP/drop/return. Capsule çalışması yalnız blokaj, üretim kapısını geçmez.
C — Model/rig/animasyon: dört sınıf ve uzmanlık ekipmanları, bütün animasyon olayları; gerçek texture/LOD bütçeleri; placeholder listesi sıfırlanmalı.
D — Tüm yerel bölgeler ve bosslar: matristeki her düşman, mekanizma, loot ve görev; her bölgede uçtan uca oynanış.
E — Online sunum: iki istemci gerçek sunucu/protokol üzerinde 3D snapshot, companion, ödül ve reconnect.
F — UI/ses/performance: gerçek cihaz/emülatör kanıtı, pil modu, kamera ve input konforu; tüm eski kontrol yolları.
G — Release: versioned APK, hash, startup/install, migration/rollback, gerçek görüntüler, durum ve Git checkpoint.

Bir kapı geçilmediyse sonraki raporda tam dönüşüm tamamlandı deme. Ara sahneler, boş geometri ve test edilmemiş APK final teslimin yerine geçmez. Kullanıcı tekrar 'devam' demeden yetki dahilindeki gerekli işi sürdür; dış bağımlılık varsa bağımsız işleri bitirip somut engeli açık yaz.

## 15. Zorunlu test matrisi

- Mevcut 822 model kontrolü + ilgili navigation, input recovery, selection, RPG, Sanctuary, parallel city, persistence ve server testleri; eski varsayımı değişen UI testlerini gerekçesiyle güncelle, kontrolleri silerek geçirme.
- Kaydedilmiş konum/facing ve tüm engeller için 2D↔3D round-trip; dinamik doors, sınırlarda hareket ve kameranın hedef konumuyla eşleşme.
- Dört sınıf, Rogue uzmanlıkları; saldırı menzili, engel, mana/cooldown, dodge, hurt/death, yanlış hedef ve çoklu dokunma.
- Her bölge yeni giriş, kayıt ortasında yükleme, boss, chest/resource/relic, cargo doluluğu, return ve ikinci return denemesi.
- Modaldan aç/kapat/geri; text entry; focus/background; bağlantı kopunca açık uyarı ve action bloklama; tekrar bağlanma.
- Aynı loot/kill/claim için tekrar isteklerinde tek sonuç; online iki istemcide aynı HP/XP/ödül ve kalıcı DB sonucu.
- 960×540, 1280×720 ve geniş yatay görüntü; kullanıcı hesabından bağımsız QA kayıtları. Görsel kanıtlar render edilen son kaynakla eşleşmeli.
- Android main/QA package ayrımı; install -r öncesi iki paketin oyuncu dosyalarını hash ile koru. Yeni süreçte restore. Anahtar/parola/token çıktısını loglama.

## 16. Dosyalar ve teslim raporu

Yeni sahne/asset/kodları anlamlı klasörlerde sakla, örneğin scenes/three_d/, scripts/three_d/, assets/three_d/. Mevcut adapter isimleri korunabilir; gerekirse referansları tek değişiklikte taşı. Asset manifesti ve lisans belgeleri; 3D model/animasyon envanteri; düşman-bölge test matrisi; ölçüm ham verileri ve komutlar; gerçek ekran görüntüleri/video; build path/hash/version ve kurulum sonucu; kayıt uyumluluğu; bilinen kusurlar; Git commit.

Ana raporda şunları ayrı belirt: çalışan ve test edilen, uygulanan ama doğrulanmayan, placeholder, eksik. Eski şehir görüntüsü veya önceki APK'nın testini yeni 3D build'e mal etme. Bitiş tanımı: kullanıcı normal girişten şehrine girer, dört bölgenin her birine 3D sefer yapar, sınıfıyla hareket/savaş/beceri kullanır, boss ve mekanizmaları tamamlar, gerçek XP/ganimet alır, kaydeder/yeniden açar ve şehre güvenli döner; online kapsam ayrıca iki istemciyle kanıtlanmıştır. Bu sonuç olmadan 'eksiksiz 3D oyun' ifadesi kullanılmaz.
