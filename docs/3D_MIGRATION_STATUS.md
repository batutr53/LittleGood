# 3D geçiş durumu — 29 Ekim 2026

## Güncel ana temel

Kullanıcının son seçimiyle `client3d/project.godot` içindeki indirilen
devmoreir4 multiplayer şablonu yeni temel oldu. Ana başlatıcı buna yönlendirildi.
Eski şehir `Launch LittleGod Legacy City.cmd` ile korunur. Ayrıntılar ve gerçek
35 kontrol sonucu: [3D_TEMPLATE_INTAKE.md](3D_TEMPLATE_INTAKE.md).
Alttaki notlar önceki prototiplerin tarihsel durumudur.

Önceki Meshy çalışma sonuçları: beş armor varyantı kendi 24 kemikli rig'iyle,
sekiz klip (Rogue ek yay atışı), çanta/gerçek seferde aynı actor sunumu,
beş ekipman parçası ve Warrior hafif/ağır değişimi. Tapınak, kışla, meşe ve
beş silah/kalkan ile kaya kaynakları indirildi. Bunların tamamı yeni client3d
istemcisine taşınmış değildir. Bazı ham modeller/rig/grip sorunları sürer.
Son Meshy bakiyesi 907; yeni yön seçildikten sonra ilave üretim başlatılmadı.
Önceki 3D review APK'sı ayrı bir paket olarak korunur; yeni template APK'sı değildir.

- Ana çalışma talimatı: 3D_COMBAT_REFORGE_PROMPT.md.
- Geliştirme sahnesi: scenes/three_d/expedition_development.tscn. Normal oyun girişine bağlanmamıştır; özel fixture ve user://3d-development-return.json kullanır.
- Mevcut Adventure.step üzerinden hareket, saldırı, düşman ölümü, XP, loot oluşumu ve pickup çalıştırıldı. Perspektif kamera ve gerçek mesh çizimi Godot Forge ile görüntülendi; başlangıç script hatası görülmedi.
- tests/expedition_3d_development.gd son koşusunda dönüş öncesi Persistence.validate başarısızdır. Test toplamda başarısız kabul edilmelidir. Dönüş sonrası dosyanın yüklenmesi bu hatayı geçersiz kılmaz. Fixture'dan sefer sıfırlama ve görev/region ilişkileri araştırılmadan üretime bağlanmamalıdır.
- Görseller kapsül/kutu placeholder'dır. Üretim model/rig, animasyon, mobil kontrol, boss telegraphları, dört bölgenin 3D etkileşimleri ve online sunum tamamlanmamıştır. Yeni APK yoktur.
- Şehir ve üretim akışı değiştirilmemiştir. Mevcut oyuncu kayıtları üzerinde test yapılmamıştır.

## Özgün görsel çalışma — 29 Ekim 2026
Dört sınıf için düzenlenebilir parçalı mesh .tscn çalışmaları assets/three_d/original altında üretildi. Zırh/çizme/silah, Mage cüppesi ve sınıf renkleri mevcut. original_3d_actor.gd hareket/swing/defeat dönüşleri uygular; Skeleton3D/AnimationTree üretim rig'i değildir. Geliştirme haritasına özgün katmanlı çamlar ve dört ayaklı mob geometrisi eklendi. Tüm mobların bu tek geometriyi kullanması geçici sınırlamadır; türler/bosslar tamamlanmış sayılmaz. Godot gerçek sahnesi açılıp görüntülendi. Dört sınıf model yükleme/hiyerarşi/swing testi geçti. Önceden kaydedilen dönüş öncesi kayıt doğrulama hatası sürmektedir; üretim yoluna bağlanmadı. Harita, karakterler ve animasyonlar erken sanat çalışmasıdır; yeni Android build yok.

## Eski çağ ortam çalışması — 29 Ekim 2026
assets/three_d/medieval altında özgün taş tapınak harabesi (sütunlar, başlıklar, sunak, basamak, friz), ahşap gözetleme kulesi (merdiven, korkuluk, çapraz destek, çatı, sancak) ve metal taş kaideli mangal üretildi. Düzenlenebilir kaynak devtools/create_medieval_environment.py. Üç sahnenin yüklenmesi ve mesh sınırları test edildi. Gerçek Godot geliştirme sahnesi açılıp görüntülendi. Henüz dekoratifler; etkileşim ve collision, yüksek detaylı materyal, yerleşim temizliği ve ateş animasyonu tamamlanmadı. Normal şehir sahnesine eklenmedi.

## Ücretsiz kit inceleme — 29 Ekim 2026
Quaternius Animated Knight ve Medieval Village paketlerinden 14 FBX indirildi; kaynak, CC0 açıklaması ve SHA256 manifesti assets/third_party/quaternius içinde. Godot içe aktarımı ve gerçek sahne görüntüsü kontrol edildi. 12 animasyonlu humanoid candidate wrapper ile geliştirme alanına, Blacksmith binası dekor olarak eklendi. Stilize oranlar kullanıcının detaylı gerçekçi referansını tam karşılamıyor; nihai sanat onayı değildir. Meshy ücretsiz web planı araştırıldı; hesapla üretim/API veya ücretli işlem yapılmadı. Ayrıntılar 3D_ASSET_SELECTION.md içinde.
