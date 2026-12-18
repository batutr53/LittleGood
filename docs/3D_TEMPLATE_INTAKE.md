# Yeni 3D temel — 29 Ekim 2026

Kullanıcının seçtiği temel doğrudan indirildi: https://github.com/devmoreir4/godot-3d-multiplayer-template.
Sabitlenen upstream commit: `51b2614fbd92e4c79a3353832256d41d79a6cf4a`.
Tam ve değiştirilmemiş Git checkout: `D:/LittleGod/tools/reference-projects/godot-3d-multiplayer-template`.
Çalışılan Godot projesi: `D:/LittleGod/client3d/project.godot`.
Kaynak MIT lisansı ve üç ayrı üçüncü taraf asset atıf dosyası korundu.

## Kullanım

- `D:/LittleGod/Launch LittleGod.cmd`: yeni şablonun orijinal Host/Join menüsü.
- `D:/LittleGod/Launch LittleGod 3D Template.cmd`: tek tıkla yerel host, Arden, UDP 18080, yalnızca loopback.
- `D:/LittleGod/Join LittleGod 3D Local.cmd`: ikinci gerçek istemci, Misafir, aynı yerel host.
- `D:/LittleGod/Launch LittleGod Legacy City.cmd`: mevcut şehir/kampanya istemcisi ve mevcut kayıtları.
- Runtime: `D:/LittleGod/tools/godot/Godot_v4.7.2-stable_win64.exe`.

WASD hareket, Shift koşu, Space çift zıplama, sol tık saldırı animasyonu,
E eşya toplama, I çanta, T sohbet, Tab oyuncular, V kamera, Esc menü.
İnceleme için açık bırakılan pencere gerçek şablon sahnesidir.

## Gerçek içerik

Orijinal 3D robot, dört renk, test arenası, kamera, hareket, animasyonlar,
ENet oturumları, oyuncu isimleri, çanta, giyme/çıkarma, çanta genişletme,
eşya bırakma/toplama, sohbet, oyuncu listesi ve menüler korundu.
Asset envanteri: 7 GLB, 7 FBX, 22 PNG, 1 SVG, 4 TRES ve font; bu sayı
karakter sınıfı veya tamamlanmış MMO bölgesi sayısı değildir.

Şablonun saldırısı yalnızca görseldir. Mob AI, gerçek hasar/HP/MP, boss,
görev, XP, sınıflar, upgrade, şehir üretimi, hesap girişi ve kalıcı kampanya
bu repoda hazır gelmez. Klavye/fare kontrolleri vardır; mobil dokunmatik
oynanış henüz yeni istemciye uyarlanmamıştır.

Hareket client-authoritative'dir. Çanta RPC'leri sunucuda doğrulanır;
bu, tüm MMO simülasyonunun sunucu otoriteli olduğu anlamına gelmez.
Önceki LittleGod sunucusu/hesapları ve şehir simülasyonu parent projede
korunmuştur; henüz yeni istemciye bağlanmadılar. Yeni bir hesap sistemi kurulmadı.

## Uygulanan küçük uyarlamalar

Orijinal oyun görünümü ve mekanikleri korunarak başlık değiştirildi;
isteğe bağlı `--host`, `--join=`, `--nick=`, `--skin=`, `--port=` ve
`--local-test` başlatma seçenekleri eklendi. Varsayılan orijinal menü ve
UDP 8080 çalışması sürer. Yerel testler UDP 18081 kullanır.

İki istemcinin ayrılmasında görülen ENet kapalı kanal hatası için oyuncu
node'u queue_free öncesinde ağaçtan ayrılır; senkronizasyon anında durur.
Tekrar koşuda sunucu hata listesi boş kaldı.

## LittleGod oyun katmanı — 29 Ekim 2026

`client3d/scripts/littlegod/` şablonun üstüne eklenen uyarlama katmanıdır.
Orijinal Godot projeleri `client3d/legacy/` altına kopyalanır; bunlar özgün
LittleGod kaynak kodu ve oyun kurallarıdır. `devtools/sync_client3d_core.py`
ile sürümlü kaynak senkronlanabilir. Yeni `session.gd` oyuncu profillerini ve
komutları sunucuda tutar, eski `Adventure.step`, `enemy_phase`, `interact`,
`Hero`, `RPG progression`, `Kingdom`, `Industry`, `Estate`, `Colony` ve
`Regions` kurallarını çalıştırır. Bu sayede sefer hareketi, vuruş/hasar,
düşman HP ve tepkisi, ölüm, ganimet/XP, sınıf, stat/skill puanı, ekipman,
bölge kapıları, üretim, bina/işçi ve ürün toplama aynı simülasyon verisine
bağlandı. Sefer bölgeleri eski harita koordinatlarından 3D zemin ve engel
yerleşimine çevrilir; Warrior ve mevcut Meshy ekipman profili sahnede
gösterilir. İlk sürümde diğer oyuncular aynı bölgedeki düşmanları ve odayı
paylaşır; ekonomileri oyuncu başına özeldir.

Yeni HUD'da HP/MP, bölge, hedef HP, sohbet, çanta, beceri, görev, üs ve bölge
panelleri var. Ekrandaki saldırı/beceri/kaçınma/iksir/topla düğmeleri komutları
sunucuya yollar. Mobil dokunmatik sol analog hareketi ve panel açıkken hareketi
durdurma eklendi. Çanta gerçek `industry.items` örneklerini, sınıf gereksinimini,
etkileri ve takılı durumu gösterir; geçerli eşya kuşanma/çıkarma sunucuda
doğrulanır. Stat artırımı yerel önizleme, tek işlemde onay şeklinde; seferde
değişiklik reddedilir. Üs paneli işçi durumlarını, bina seviyesini/inşaatını ve
hazır ürünleri listeler; geçersiz bina hücresi için uygun boş hücre aranır.

### Bu hâlâ tamamlanmış bir MMO/3D yeniden yapım değildir

- Meshy Warrior ve bazı çevre modelleri taşındı; tüm sınıfların, zırhların,
  silahların ve mobların rigli, türe özgü üretim modelleri taşınmadı. Birçok
  düşman geçici geometri kullanır.
- Bütün LittleGod dünya/yerleşim ızgarası 3D sahnede bina bina kurulmuş değildir;
  şehir paneli simülasyonu kontrol eder. Binalar için serbest 3D seçme, taşıma,
  yükseltme ve kaynak düğümlerini tıklayarak toplama henüz görsel olarak
  bağlanmadı. Üs kontrolünden başlatılan yapılar en yakın geçerli hücreye kurulur.
- Beceri düğmesi şimdilik sunucuda birinci beceri yuvasına bağlıdır; birden fazla
  yetenek yuvası seçici HUD'a henüz eklenmedi. Görev paneli ilerleme özetidir;
  bütün görevleri kabul/ödül kullanıcı akışıyla listelemez.
- Seçilen şablon menüsü LAN host/join ve oyuncu adını sağlar; hesap oturumu,
  kalıcı çevrimiçi kayıt, gerçek bölge/kanal sunucusu ve anti-cheat servisi
  kurulmadı. Sunucu profili şu anda oturum belleğindedir; yeniden başlatmada
  kalıcı saklama yoktur.
- İki istemci doğrulaması var, fakat uzak WAN sunucusu, Android APK'sı ve fiziksel
  telefon doğrulaması bu entegrasyon turunda yapılmadı. Kullanıcı Escape ile
  Computer Use'u durdurduğundan bu turda canlı ekran görüntüsü incelemesi
  yapılamadı; aşağıdaki mevcut görüntüler önceki, LittleGod katmanı eklenmemiş
  şablonun oynanış/çantasıdır.

## Doğrulama

- Godot 4.7.2 ile headless import başarılı.
- Gerçek dedicated server + iki ayrı Godot istemcisi: **46/46** kontrol geçti.
  Her iki oyuncunun bağlanması, iki model, başlangıç eşyaları, gerçek equip RPC,
  karşı istemcide ekipman görünümü, iki yönlü sohbet, non-owner equip reddi,
  çanta X ve sohbet kapanması doğrulandı.
- Gerçek Vulkan/Forward+ render: **9/9** ek kontrol geçti. Oyun input action'ı
  karakteri hareket ettiriyor; çanta hareketi durduruyor; I/menü/chat akışı ve
  X/Esc kapanmaları çalışıyor. Native Computer Use tuş enjeksiyonu bu oturumda
  güvenilir sonuç vermedi; action kontrolleri Godot InputEventAction üzerinden
  ayrı grafik testinde doğrulandı.
- Kanıt logları: `D:/LittleGod/builds/template-tests/report.json`,
  `D:/LittleGod/builds/template-tests/server.log`,
  `D:/LittleGod/builds/template-gui-host.log`.
- Tekrar çalıştırma: Python ile `D:/LittleGod/devtools/test_template_network.py`.
- Son güncel sonuç: `D:/LittleGod/builds/template-tests/report.json`.
- Headless Godot 4.7.2 client3d import ve başlangıç kontrolü başarılı; iki istemcili
  testin server error listesi boş.
- HUD'nin gerçekten oluşması, LittleGod çanta içeriğinin dolu metinle çizilmesi,
  hedef düşman seçimi, panel açıkken hareket kilidi ve X ile kapanması da iki
  istemcide denendi.
- Orijinal parent simülasyon testleri: son koşu **51/51**.
  Tarihsel 822 kontrolün tamamının tekrar çalıştırıldığı iddia edilmiyor.

![Gerçek şablon oynanışı](screenshots/three-d/template-gameplay-20261029.png)
![Gerçek şablon çantası](screenshots/three-d/template-inventory-20261029.png)

## Korunan önceki çalışma

Meshy modelleri, ham GLB'ler, animasyonlar, ekipman prototipi ve Android
inceleme APK'sı parent projede duruyor. Önceki inceleme APK'sı:
`D:/LittleGod/builds/android/LittleGod-3D-Review-debug.apk`.
Bu APK **yeni multiplayer şablonunun APK'sı değildir**.

Önceki inceleme APK'sı emülatörde kuruldu. SwiftShader shader uniform sınırı
nedeniyle boş görüntü üretti; `-gpu host` ile NVIDIA emülatörde gerçek 3D render
doğrulandı. 30 saniyelik ilk idle örneklem Engine delta'sından alındığından
kesin frame-time kanıtı sayılmamalı; yeni monotonic örnekleyici henüz yeniden
ölçülmedi. Fiziksel cihaz bağlı değildi. Yeni şablonun Android build/testi yok.

Bu aşama repo alımı ve çalışan temel teslimidir; bütün LittleGod mekanikleri
henüz bu temele taşınmış değildir. Bundan sonraki ana çalışma projesi client3d'dir.
