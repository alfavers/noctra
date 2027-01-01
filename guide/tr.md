## start · İlk adımlar

1. `noctra` menüyü açar, `noctra help` tüm komutları listeler.
2. `p` ile bir proje seçersiniz; proje tmux içinde *code*, *shell* ve *git* pencereleriyle açılır.
3. **Ctrl+A**, sonra **d** ile projeden çıkarsınız. Her şey çalışmaya devam eder, `p` sizi geri götürür.
4. **Ctrl+Shift+I** veya Alt+I yandaki AI panelini açar ve kapatır.

Bir kısayolu mu unuttunuz? `noctra keys`. Bir şey mi takıldı? `noctra doctor`.

## shell · Daha hızlı yazın

- **Tab** arama ve önizlemeyle tamamlar, **→** gri öneriyi kabul eder.
- **Ctrl+R** geçmişte arar, **Ctrl+T** dosya ekler.
- `z ad` sık girdiğiniz bir klasöre gider, `y` dosya yöneticisini açar.
- `nr` projenizi başlatır, test eder ve derler, `noctra new` yeni bir proje oluşturur.
- `noctra env set AD` projenin gizli bir bilgisini anahtarlığa koyar, `nr` onu programa verir. `.env` dosyaları çalışmaya devam eder.
- `noctra db` projenin veritabanlarını salt okunur gösterir: SQLite ile kapsayıcılardaki PostgreSQL ve MySQL. `f` diğer tablolara giden başvuruları izler.
- `ll`, `la` ve `lt` dosyaları listeler, `b dosya` renkli gösterir, `md dosya` Markdown’ı işleyerek gösterir.
- **Alt+A** "büyük dosyaları bul" gibi bir metni komuta dönüştürür, ama çalıştırmaz.

## tmux · Projeler ve pencereler

Her kısayol **Ctrl+A** ile başlar, ardından:

- `|` ve `-` bölmeyi böler, `h` `j` `k` `l` bölmeler arasında geçiş yapar
- `c` pencere açar, `1` ile `9` arası pencere seçer
- `p` proje, `g` Lazygit, `t` shell, `a` AI
- `[` geriye kaydırır, `v` seçer, `y` kopyalar

Noctra projeleri `~/Projects` ve benzeri klasörlerde bulur.

`noctra ssh` prompt ve kısayollarınızı sunuculara, `noctra container` konteynerlere taşır.

Ctrl+A, sonra `b` bir pencerenin tüm bölümlerine birden yazar ve çerçeve kırmızı olur. `noctra ssh --tiles web1 web2` birkaç sunucuyu böyle yan yana açar.

## git · Git

- `gs` durum, `gd` değişiklikler, `ga` stage, `gc` commit
- `gcm` AI’ya commit mesajı önertir
- `gl` geçmiş, `gsw` branch değiştir, `gp` push, `gpl` pull
- `lg` diğer her şey için Lazygit’i açar

## editor · Neovim

`v dosya` editörü açar. **Boşluk tuşu** kısa bir beklemeden sonra tüm komutları gösterir. En önemlileri:

- Boşluk Boşluk: dosya bul, Boşluk `f` `g`: metin bul
- Boşluk `e`: dosya ağacı, Boşluk `/`: satırı yoruma al
- `gd`: tanıma git, `K`: dokümantasyon, Boşluk `c` `r`: yeniden adlandır
- Boşluk `t` `t`: bu noktadaki test, F9: breakpoint, F5: hata ayıklamayı başlat
- **Ctrl+\\**: terminali aç/kapat
- Boşluk `?`: tüm tuşlarda ara
- Boşluk `w`: kaydet, Boşluk `q`: kapat

Kendi ayarlarınızın yeri: `~/.config/noctra/nvim.lua`.

## ai · AI ajanı

`noctra ai setup` Claude, OpenAI, Mistral veya bilgisayarınızdaki bir modeli (Ollama) kurar. Ardından `ai` projede sohbeti başlatır.

- Neye ihtiyacınız varsa yazmanız yeterli: "Testin neden başarısız olduğunu bul."
- Her değişiklik ve her komut önce onay ister. `/auto` ajanın kendi başına çalışmasını sağlar, `/undo` değişiklikleri geri alır.
- `/remember metin` bir not kaydeder, `/memory` tüm notları gösterir.
- `/compact` uzun bir sohbeti özetler, `/resume` son sohbete devam eder.
- Her sohbet kaydedilir: `/sessions` listeler, `/resume 2` açar, `/rename 2 ad` yeniden adlandırır, `/delete 2` siler.

Ajanın okuduğu dosyalar seçtiğiniz sağlayıcıya gider. Gizli bilgi içeren dosyalar engellenir.

## look · Görünüm ve dil

- `noctra theme` temayı önizlemeyle, `noctra lang` dili değiştirir.
- `noctra theme auto` sistemle birlikte açık ve koyu arasında geçiş yapar, `noctra theme contrast-dark` özellikle yüksek kontrastlıdır.
- `noctra theme new` kendi temanızı oluşturur ve kontrastı denetler.
- `noctra motion off` tüm animasyonları kapatır, `noctra motion on` yeniden açar.
- `noctra dash` hava, bilgisayar ve kediyle panoyu açar. `noctra gadgets` her parçayı açar veya kapatır, `noctra gadgets city Ankara` şehri seçer.
- `noctra focus 25` odak süresi tutar, `noctra todo Metin` görev kaydeder.
- `noctra agenda add` takviminizi ekler, `noctra agenda` gösterir. `noctra notify 30` uzun bir komut bitince haber verir.
- `noctra status add example.com` bir siteyi veya `sahip/proje` ile bir CI’yi izler. `noctra gadgets new kahve` kendi gadget’ınızı oluşturur.
- `noctra stack` programlama dillerini kurar.
- Kendi Zsh ayarlarınızın yeri: `~/.config/noctra/local.zsh`.
- `noctra sync` ayarlarınızı şifreli olarak diğer bilgisayarlara taşır.

## trouble · Bir şey çalışmadığında

- `noctra doctor` her şeyi kontrol eder ve çözümü söyler, `noctra doctor --fix` hemen onarır.
- Simgeler yerine kutular mı görünüyor? Terminalinizde *JetBrainsMono Nerd Font* fontunu seçin.
- `noctra install` kurulumu onarır ve ayarlarınıza dokunmaz.
- `noctra restore` bir yedeği geri yükler, `noctra uninstall` Noctra’yı kaldırır.
