# Kılavuz – Noctra

[Deutsch](manual.de.md) · [English](manual.en.md) · [Français](manual.fr.md) · [Español](manual.es.md) · [Italiano](manual.it.md) · [Português](manual.pt.md) · Türkçe

## İlk gününüz

1. kitty’yi açın. Karşılama ekranı en önemli kısayolları gösterir.
2. `noctra` yazın ve menüye bakın. Orada kısa bir **rehber** de var.
3. `p` yazın ve bir proje seçin. Son kullanılanlar en üsttedir, ● şu anlama gelir: zaten çalışıyor. tmux, *code*, *shell* ve *git* pencereleriyle açılır.
4. **Ctrl+A**, sonra **d** ile projeden çıkın. Her şey çalışmaya devam eder, `p` sizi geri götürür.

## Shell

| Girdi | Etki |
|---|---|
| Tab | arama ve önizlemeyle tamamlama |
| → | gri öneriyi kabul et |
| ↑ | yazdığınızla aynı şekilde başlayan son komut |
| Ctrl+R | tüm geçmişte ara |
| Ctrl+T / Alt+C | dosya ekle / klasöre geç |
| Ctrl+X, Ctrl+E | komutu editörde düzenle |
| Alt+A | açıklamayı komuta dönüştür (AI) |
| `z ad` | sık girdiğiniz bir klasöre git |
| `y` | dosya yöneticisi; çıktığınızda shell aynı klasöre geçer |
| `ll`, `la`, `lt` | liste, gizli dosyalarla, ağaç olarak |
| `b dosya` / `md dosya` | dosyayı renkli göster / Markdown’ı işleyerek göster |
| `v dosya` / `btop` | editör / sistem monitörü |
| `mkcd klasör` / `..` / `...` | klasör oluştur ve içine gir / bir düzey yukarı / iki düzey |

Git kısayolları: `g` Git, `gs` durum, `ga` stage, `gd` diff, `gds` stage edilmiş diff, `gc` commit, `gcm` AI önerisiyle commit,
`gl` geçmiş, `gp` push, `gpl` pull, `gsw` branch değiştir, `lg` Lazygit. `git dft` söz dizimine göre diff gösterir.

`noctra` ve Tab tüm komutları gösterir. Tab; temaları, dilleri, ortamları ve yedekleri de tamamlar.

## kitty

| Tuşlar | Etki |
|---|---|
| Ctrl+Shift+T | aynı klasörde yeni sekme |
| Ctrl+Shift+Enter | pencereyi böl |
| Ctrl+Shift+Eksi / Ctrl+Shift+\ | alt alta / yan yana böl |
| Ctrl+Shift+I veya Alt+I | AI yan panelini aç/kapat |
| Alt+ok tuşları | pencereler arasında geçiş yap |
| Ctrl+Shift+Z | pencereyi büyüt ve geri al |
| Ctrl+Artı / Ctrl+Eksi | font boyutu, Ctrl+0 sıfırlar |

## tmux

Her kısayol **Ctrl+A** ile başlar.

| Ardından | Etki |
|---|---|
| `c` / `1`–`9` | yeni pencere / pencere seç |
| <code>&#124;</code> / `-` | yan yana / alt alta böl |
| `h` `j` `k` `l` | bölmeler arasında geçiş yap, büyük harfle: boyutlandır |
| `p` / `g` | üst katmanda proje / Lazygit |
| `t` | yüzen terminal, açılır ve gizlenir, kalıcıdır (`noctra float`) |
| `N` | projenin notları |
| `b` | tüm bölmelere birden yaz |
| `a` | AI yan panelini aç/kapat |
| `i` | kedi ve havalı pano |
| `[`, sonra `v` ve `y` | kaydır, seç, kopyala |
| `r` | yapılandırmayı yeniden yükle |

## Çalışma alanları, yüzen terminal ve notlar

**Bilgisayar yeniden başladıktan sonra** tmux boştur. Noctra her dakika nerede olduğunuzu not eder:

- **Geri getirme:** `noctra project` ilk yarım saat boyunca bunu ilk girdi olarak sunar. `noctra workspace restore` her zaman çalışır, `noctra workspace` son durumları gösterir, `noctra workspace restore 2` daha eskisini alır.
- **Geri gelenler:** oturumlar, pencereler, yerleşim ve klasörler. Neovim, Vim, Helix, Lazygit, Lazydocker, Yazi, btop, htop ve k9s yeniden başlar, diğer her şey bir kabuk alır.
- **Kaydedilmeyenler:** yazdıklarınız, çıktılar ve programların argümanları. Dosyalar bu bilgisayarda kalır.
- **Kapatma:** `noctra workspace off`. `noctra workspace forget` hatırlananları siler.

**Yüzen terminal:** Ctrl+A, sonra `t` onu pencerenizin üzerinde açar, aynı tuşlar gizler. İçinde çalışan sürer. Her oturumun kendi terminali vardır. `exit` bitirir.

**Notlar:** Ctrl+A, sonra `N` projenin notlarını düzenleyicinizde açar. `noctra note sertifikayı yenile` bir satır ekler, `noctra note show` hepsini gösterir. Projelerin dışında ortak bir dosya vardır. Notlar `~/.local/share/noctra/notes` içindedir, depoda değil.

## Neovim

Boşluk tuşu kısa bir beklemeden sonra tüm komutların özetini açar.

| Tuşlar | Etki |
|---|---|
| Boşluk, Boşluk | dosya bul |
| Boşluk, `f` `g` | projede metin bul |
| Boşluk, `f` `b` / `f` `r` | açık / son kullanılan dosyalar |
| Boşluk, `f` `s` / `f` `d` | dosyadaki semboller / hatalar ve uyarılar |
| Boşluk, `e` | dosya ağacı |
| `gd` / `K` | tanıma git / dokümantasyon |
| Boşluk, `c` `a` / `c` `r` / `c` `f` | eylem / yeniden adlandır / biçimlendir |
| Boşluk, `c` `d` / `g` `l` | bu noktadaki mesaj / commit’ler |
| Boşluk, `g` `g` / `g` `d` / `g` `h` | Lazygit / değişiklikleri göster / bu noktanın geçmişi |
| Boşluk, `t` `t` / `t` `f` / `t` `a` | bu noktadaki test / dosyadaki tüm testler / projedeki tüm testler |
| Boşluk, `t` `l` / `t` `o` / `t` `s` | son testi tekrarla / çıktı / genel bakış |
| F9 veya Boşluk, `d` `b` | breakpoint koy ve kaldır, koşullu olarak `d` `B` |
| F5 veya Boşluk, `d` `c` | programı hata ayıklayıcıda başlat, sonra devam ettir |
| Boşluk, `t` `d` | bu noktadaki testi hata ayıklayıcıda başlat |
| Boşluk, `d` `n` / `d` `i` / `d` `o` | sonraki satır / fonksiyonun içine / fonksiyonun dışına |
| Boşluk, `d` `v` / `d` `u` / `d` `x` | imlecin altındaki değer / görünümü aç/kapat / durdur |
| Boşluk, `/` / `x` / `?` | satırı yoruma al / buffer’ı kapat / tüm tuşlarda ara |
| Boşluk, `w` / `q` | kaydet / kapat |
| Ctrl+H / J / K / L | pencereler arasında geçiş yap |
| Ctrl+\ | terminali aç/kapat; kaydırmak ve kopyalamak için içinde iki kez Esc’ye basın |

Kendi ayarlarınızın yeri `~/.config/noctra/nvim.lua` dosyasıdır, örneğin `vim.g.format_on_save = true`.

Dil sunucuları ilk başlatmada arka planda kendiliğinden kurulur. `:Mason` ilerlemeyi gösterir.
TypeScript, Python, Rust, Go, Java ve Dart sunucuları projedeki kodu çalıştırabilir. Bu yüzden editör, ilk
açılışta projeye güvenip güvenmediğinizi sorar. `:NoctraTrust` yanıtı evet, `:NoctraTrust!` hayır olarak değiştirir.

### Testler ve hata ayıklama

JavaScript ve TypeScript (Vitest, Jest), Python (pytest, unittest), Go ve Rust ile çalışır. ✓ ve ✗ testin yanında, mesaj ise hatanın olduğu
satırda görünür. Program durduğunda görünüm; değişkenleri, çağrıları, breakpoint’leri ve çıktıyı gösterir. Noctra hata ayıklayıcıyı ilk seferinde indirir.
Testler ve programlar yalnızca güvendiğiniz projelerde çalışır.
F10 ve F11 de çalışır: sonraki satır ve fonksiyonun içine. GNOME Terminal ve Ptyxis’te F11 bunun yerine tam ekrana geçer.

## Komutlar

| Komut | Amaç |
|---|---|
| `noctra` | menüyü aç |
| `noctra help` / `noctra help konu` | tüm komutları listele / bir konunun rehberi, örneğin `ai` veya `git` |
| `noctra guide` | konu listesiyle rehber |
| `noctra project`, `p` | bir proje seç ve tmux içinde aç |
| `noctra workspace` / `noctra workspace restore` | hatırlanan çalışma alanlarını göster / geri getir |
| `noctra note` / `noctra note …` | projenin notlarını aç / bir satır ekle |
| `noctra run`, `nr` | projenin görevlerini göster ve çalıştır: `nr test`, `nr build`, `nr start` |
| `noctra env` / `noctra env set AD` | projenin değişkenleri / anahtarlığa gizli bilgi koy |
| `noctra db` / `noctra db query SQL` | projenin veritabanlarına bak / SQL ile sor |
| `noctra new` / `noctra new next shop` | şablondan yeni proje |
| `noctra ssh` / `noctra ssh web1` | sunucu seç / Noctra ile bağlan |
| `noctra ssh --tiles web1 web2` / `--run "uptime" web1 web2` / `--look web1` | birkaç sunucu yan yana / hepsi için tek komut / orada ne çalıştığını göster |
| `noctra speed` | internet hızını ölç |
| `noctra scene` / `noctra scene saver 10` | canlı sahneler, ekran koruyucu olarak da |
| `noctra backdrop` / `noctra backdrop off` | metnin arkasında hareketli arka plan |
| `noctra container` | çalışan bir konteyner seç ve Noctra ile içine gir |
| `noctra sync` / `noctra sync add .gitconfig` | ayarları diğer bilgisayarlarda aynı tut / başka bir dosya ekle |
| `noctra ai`, `ai` | AI ajanı, aşağıya bakın |
| `noctra ai until "just test"` | yapay zekâ komut başarılı olana kadar çalışır |
| `noctra commit`, `gcm` | stage edilmiş değişiklikler için AI’ya commit mesajı önert |
| `noctra theme` | temayı canlı önizlemeyle değiştir veya doğrudan: `noctra theme dawn` |
| `noctra theme auto` | sisteme göre açık ve koyu |
| `noctra theme new` | kendi temanızı oluşturun, Noctra kontrastı denetler |
| `noctra motion on` / `noctra motion off` | animasyonları aç veya kapat |
| `noctra dash` / `noctra cat` | tüm araçlarla canlı pano / yalnızca kedi, tam pencere |
| `noctra gadgets` / `noctra gadgets city Ankara` | araçları aç veya kapat / hava için şehir |
| `noctra focus 25` / `noctra focus stop` | sonunda bildirim veren odak sayacı |
| `noctra todo Text` / `noctra todo done 1` | görev yaz / bitir |
| `noctra agenda` / `noctra agenda add` | önümüzdeki iki haftanın randevuları / takvim ekle |
| `noctra status` / `noctra status add sahip/proje` | sitelerinizin ve CI’nizin durumu / bir siteyi veya GitHub projesini izle |
| `noctra gadgets new kahve` / `noctra gadgets test kahve` | kendi gadget’ınızı oluşturun / deneyin |
| `noctra notify 30` / `noctra notify off` | 30 saniyeden uzun komutlar için bildirim / kapat |
| `noctra lang` | dili değiştir |
| `noctra stack` / `noctra stack rust` | programlama dillerini göster ve ekle |
| `noctra keys` | kısayollar |
| `noctra doctor` / `noctra doctor --fix` | kurulumu kontrol et / bulunan sorunları onar |
| `noctra bench` | shell’in açılış süresini ölç |
| `noctra install` | kurulumu tamamla veya onar, seçenekler için `--help` |
| `noctra update` | yeni sürümü indir ve kur |
| `noctra restore` | yedekleri listele ve geri yükle |
| `noctra uninstall` | yapılandırmanızdan kaldır |

## Proje çalıştırma ve oluşturma

`noctra run`, kısaca `nr`, projenin yapabildiği her şeyi gösterir ve seçtiğinizi çalıştırır. Ad verirseniz hemen başlar: `nr test`, projeye
göre örneğin `pnpm run test`, `cargo test` veya `php artisan test` çalıştırır. Diğer argümanları sonuna eklemeniz yeterli: `nr test --watch`.
Noctra doğru paket yöneticisini lock dosyasından bulur. `package.json`, `composer.json`, `justfile` ve `Makefile` içindeki görevler de listededir.
Liste yalnızca dosyaları okur, projenin kodu ancak siz bir görev seçince çalışır.

`noctra new`, framework’ün resmî şablonuyla bir proje oluşturur; Git’i ve `mise.toml` içinde dilin sürümünü de ekler. Dil
eksikse Noctra kurmayı önerir. Proje, ilk proje klasörünüze yerleşir, bu genellikle `~/Projects` olur. Şablonlar internetten gelir.
Yeni bir Next.js projesini `nr dev` ile başlatın, çünkü orada `nr start` önce `nr build` bekler.

## Gizli bilgiler ve .env

Bir proje çoğu zaman parola ve anahtar ister. Noctra ile bunlar okunabilir bir dosya yerine sistemin anahtarlığında durabilir ve `noctra run` onları başlarken programa verir. `.env` dosyası tek başına veya anahtarlıkla birlikte çalışmaya devam eder.

| Komut | Amaç |
|---|---|
| `noctra env` | tüm değişkenlerin adları ve nereden geldikleri, değerler asla |
| `noctra env set AD` | değeri sorar ve kaydeder, uzun olanlar şöyle: `noctra env set KEY <key.pem` |
| `noctra env show AD` / `noctra env remove AD` | bir değeri göster / sil |
| `noctra env import` / `noctra env export` | `.env` içeriğini anahtarlığa al / anahtarlıktan `.env` yaz |
| `noctra env file on` / `noctra env file off` | `noctra run` `.env` dosyasını da yükler / artık yüklemez |
| `noctra env run komut` | herhangi bir komutu değişkenlerle başlat |
| `noctra env copy klasör` | başka bir projeden al, örneğin klasör taşındıktan sonra |
| `noctra env list` / `noctra env clear` | değişkeni olan tüm projeler / bu projeninkileri sil |

- **.env eskisi gibi:** Hiçbir şey yapmanız gerekmez. Çoğu framework dosyayı kendisi okur. Bunu yapmayan programlar için `noctra env file on` var, başka bir adla da olur: `noctra env file .env.local`.
- **Hangisi geçerli:** önce kabukta zaten tanımlı olan, sonra anahtarlık, sonra dosya.
- **Proje sayılan:** `.git` içeren klasör, Git yoksa değişkenleri kaydettiğiniz klasör ve altındaki her şey. Daha sonra aynı yerde başka bir proje olursa Noctra önce sorar.
- **İçe alma:** Dosyanız olduğu gibi kalır. Her şey onsuz çalışınca onu kendiniz silin. `$` içeren değerler olduğu gibi alınır.
- **Sınırlar:** Anahtarlık değerleri diskte korur ve Git’e girmelerini önler. Başlattığınız program onları görür, hesabınızdaki başka programlar da kilidi açık bir anahtarlığa sorabilir. Noctra değerleri yalnızca bu bilgisayarda saklar, `noctra sync` onları kopyalamaz.
- **Yapay zekâ ajanı:** Değişkenleri almaz, `noctra run` üzerinden de almaz. Kendiniz onlarsız başlatmak için: `NOCTRA_ENV=0 noctra run`.
- **Nerede:** Linux’ta GNOME Keyring veya KWallet, Mac’te anahtarlık, WSL’de Windows tarafından şifrelenir. Anahtarlığı olmayan bir sunucuda `.env` kullanın.

## Veritabanları

`noctra db` bir projenin veritabanlarındaki tabloları ve satırları gösterir. Yalnızca okur.

| Komut | Amaç |
|---|---|
| `noctra db` / `noctra db shop.sqlite` | görünümü aç / belirli bir veritabanı veya dosyayla |
| `noctra db list` | bulunan tüm veritabanları |
| `noctra db tables` / `noctra db show orders` | tablolar / bir tablonun ilk satırları |
| `noctra db query "select …"` | SQL ile tek soru, betikler için `--json` veya `--csv`, satır sayısı için `--limit 50` |
| `noctra db explain "select …"` | veritabanının satırları nasıl bulduğu, soruyu sormadan |

Birden çok veritabanı varsa `--on AD` birini seçer.

- **Neleri bulur:** projedeki SQLite dosyalarını, kabuktan, anahtarlıktan ve `.env` dosyasından `DATABASE_URL` gibi adresleri ve Laravel’in `DB_…` değişkenlerini, ayrıca projenin PostgreSQL, MySQL veya MariaDB çalıştıran kapsayıcılarını.
- **Diğer kapsayıcılar:** Noctra onları kendiliğinden açmaz, yalnızca adıyla: `noctra db AD`.
- **Programların kaydettiği parolalar:** `noctra db`, `~/.mylogin.cnf` dosyasını kullanmaz. `~/.pgpass` içinde bir satır `*:` ile başlıyorsa bu dosya, projedeki bir dosyanın belirttiği başka sunucular için geçerli olmaz. Böyle bir satır olmadığı sürece sabit sunuculu satırlar çalışır.
- **Ne gerekir:** SQLite için ve Docker ya da Podman içindeki veritabanları için hiçbir şey. Başka yerdeki bir sunucu için `psql` veya `mariadb` (ya da `mysql`) kurulu olmalıdır.
- **Tuşlar:** oklar gezdirir, Enter tüm satırı gösterir, `s` sıralar, `/` tüm sütunlarda arar, `d` yapıyı gösterir, `y` kopyalar, `:` SQL ile sorar, `?` tüm tuşları gösterir, Esc geri döner.
- **Başvuruları izle:** `↗` başka bir tabloyu gösteren sütunları işaretler. `f` oradaki ilgili satıra atlar. Diğer her sütunda satıra bağlı olan her şeyi, ona başvuran tabloları da satır sayısıyla gösterir. Esc adım adım geri döner.
- **Plan:** `x` veritabanının satırları nasıl bulduğunu gösterir. Sarı, bir adımın tüm satırları dolaştığı anlamına gelir.
- **Dosyaya:** `e` görünümü araması ve sırasıyla, adın uzantısına göre CSV veya JSON olarak kaydeder, en çok 100.000 satır. Var olan dosyalar değişmez.
- **Geçmiş:** Ctrl+R önceki SQL sorularını gösterir. Enter yeniden sorar, → düzenler, `*` birini kalıcı saklar, `x` siler. `~/.local/state/noctra/db` içinde şifresiz durur, yalnızca siz okuyabilirsiniz. Boşlukla başlayan bir soru kaydedilmez.
- **Salt okunur:** Noctra her seferinde tek bir okuma sorusu kabul eder, sunucularda metin içinde bile `;` olmadan, ve veritabanına değişiklikleri reddetmesini söyler. Bu, yanlışlıklara karşı korur. Veritabanının başka etkileri olan işlevleri yine de çalışır; önemli veriler için yalnızca okuyabilen bir hesap kullanın.
- **Sınırlar:** Bir soru 15 saniye sonra biter. Parola ortam üzerinden gider, asla bir komut satırına yazılmaz. Noctra, kabuktan veya anahtarlıktan gelen bir parolayı yalnızca `.env` içinde duran bir adrese göndermez. SQLite, `-wal` ve `-shm` yardımcı dosyalarını veritabanının yanına koyabilir.

## Sunucular ve konteynerler

`noctra ssh web1`, `ssh web1` gibi bağlanır, ama Noctra’nın prompt’u, renkleri ve kısayollarıyla. ssh seçenekleri çalışmaya devam eder,
örneğin `noctra ssh -p 2222 ben@web1`. Ad vermezseniz `~/.ssh/config` içindeki sunuculardan seçersiniz.

- **Sunucuda:** Noctra hiçbir şey kurmaz ve root yetkisi istemez. Dosyaları `~/.cache/noctra-lean` içindedir, oradaki dosyalarınız değişmeden kalır.
- **Sunucunun ayarları** önce yüklenir. tmux ve Vim için kendi ayarları kalır; starship, Oh My Zsh ve Powerlevel10k da öyle. Noctra, orada `NOCTRA_PROMPT=0` ayarlamadığınız sürece diğer tüm prompt’ların yerini alır.
- **`local.zsh` asla aktarılmaz**, çünkü gizli bilgiler içerebilir.
- **Sunucuda tmux:** Orada da Ctrl+A. Kendi bilgisayarınızda zaten tmux içindeyseniz içteki tmux için Ctrl+A’ya iki kez basın.
- **Birkaçı yan yana:** `noctra ssh --tiles web1 web2 web3` onları tek bir tmux penceresinde açar. Listede Tab birkaçını işaretler. Ctrl+A, sonra `b` çerçeve kırmızı olduğu sürece hepsine birden yazar. Bölünmüş her pencerede çalışır. Sonradan açtığınız bölmeler de buna dahildir, yapay zekâ kenar çubuğu da.
- **Hepsi için tek komut:** `noctra ssh --run "uptime" web1 web2` komutu aynı anda çalıştırır ve yanıtları sırayla gösterir. Bir sunucuda başarısız olursa kod 1 olur. ssh burada parola sormaz, bu yüzden bir anahtar gerekir.
- **Orada ne çalışıyor:** `noctra ssh --look web1` veya listede Ctrl+O yükü, belleği ve diski, tmux ve screen oturumlarınızı ve çalışan kapsayıcıları gösterir. Enter seçtiğinizi açar. Kapsayıcıları, kullanıcınız orada Docker veya Podman’ı root olmadan kullanabiliyorsa görürsünüz.
- **Kaldırma:** `noctra ssh --clean web1`
- **Çalışmazsa**, örneğin kısıtlı bir shell’de, orada doğrudan `ssh` kullanın.

`noctra container` aynısını çalışan Podman ve Docker konteynerleri için yapar. Alpine gibi bash ve zsh içermeyen konteynerlerde prompt daha sadedir.

Dev container’lar için VS Code’da Noctra’yı dotfiles olarak girin. Böylece her yeni dev container prompt, renkler ve kısayollarla başlar:

```json
"dotfiles.repository": "alfavers/noctra"
```

## İnternet testi

`noctra speed` yaklaşık 20 saniyede indirmeyi, yüklemeyi ve yanıtın ne kadar hızlı geldiğini ölçer.

- **Not**, A+ ile F arasında, hat doluyken yanıtların ne kadar geciktiğini gösterir. Kötü bir not, hat hızlı olduğu hâlde görüntülü görüşmelerin neden takıldığını açıklar. Yönlendiricide SQM veya QoS çoğu zaman yardımcı olur.
- **Önceki sonuçlar:** `noctra speed history` gösterir, `noctra speed history clear` siler. Betikler için `--json` vardır.
- **Karşı taraf** Cloudflare’in herkese açık ölçüm hizmetidir. Her web sitesi gibi IP adresinizi görür. Noctra yalnızca komutu başlattığınızda ölçer, sonuçlar bilgisayarınızda kalır.
- **Veri miktarı:** hat ne kadar hızlıysa o kadar çok. 500 Mbit/s yön başına yaklaşık 250 MB ister, yön başına 4 GB’ı geçmez. Küçük bir mobil pakette kullanmayın.
- **Çok sık değil:** Cloudflare bir adresin ne kadar isteyebileceğini sınırlar. Büyük ölçümlerden sonra bir saate kadar ara gerekebilir; Noctra süreyi söyler.
- **Sınırlar:** vekil sunucu kullanılmaz, aynı anda başka indirmeler sonucu bozar.

## Sahneler ve ekran koruyucu

`noctra scene` pencereyi fareye tepki veren küçük bir dünyayla doldurur:

| Sahne | Fare | Tıklama |
|---|---|---|
| `pond` koi havuzu | dalga yapar | yem, koiler gelir |
| `space` yıldız uçuşu | yön verir | sıçrama |
| `fire` kamp ateşi | rüzgârdır | kıvılcım |
| `fireworks` havai fişek | – | oraya bir roket gönderir |
| `aurora` kuzey ışıkları | ateş böcekleri onu izler | kayan yıldız |
| `code` kod yağmuru | karakterleri uzak tutar | içlerinden bir halka geçirir |

- **Tuşlar:** ← ve → sahneyi değiştirir, 1–6 doğrudan seçer, Boşluk rastgele bir yere tıklar, `q` çıkar.
- **Ekran koruyucu:** `noctra scene saver 10` tuşa basılmadan geçen 10 dakikadan sonra rastgele bir sahne başlatır, `noctra scene saver off` kapatır. Başlangıçta kapalıdır. Her tuş ve her fare hareketi onu bitirir. Programlar arkada çalışmayı sürdürür. tmux’taki kendi kilidiniz ya da zsh’deki kendi `TMOUT` değeriniz kalır, o zaman orada başlamaz.
- **Kilit değildir:** parola sormaz. Kilitlemek için sisteminizi kullanın.
- **Nerede başlar:** tmux içinde her zaman, dışında yalnızca kabuk komut beklerken. tmux dışında yeni ayar yeni pencerelerde geçerlidir.
- **Renkler** temanızdan gelir. Animasyonlar kapalıysa (`noctra motion off`) tek bir durağan resim görünür. Pilde ve SSH üzerinden saniyede daha az resim vardır.

## Hareketli arka plan

`noctra backdrop` metnin arkasına temanızın renklerinde hareketli bir resim koyar: `aurora` kuzey ışıkları, `space` yıldız bulutları, `pond` su, `snow` kar, `embers` kor.

- **Ayarlama:** `noctra backdrop` bir seçim açar, pencere onu hemen gösterir. `noctra backdrop space soft` bunu doğrudan yapar, güçler `soft`, `normal` ve `strong`. `noctra backdrop off` kapatır. Başlangıçta kapalıdır.
- **Nerede çalışır:** kitty 0.49 ve sonrasında ve Ghostty içinde, tmux ve Neovim ile de. Ghostty ayarı Ctrl+Shift+, ile, Mac’te Cmd+Shift+, ile yeniden okur. Ptyxis veya GNOME Terminal gibi diğer terminaller bunu yapamaz, onlar için `noctra scene` var.
- **Yük:** resmi ekran kartı çizer. kitty içinde resim yalnızca pencerede çalışırken veya bir program orada bir şey yazarken hareket eder, sonra durur ve hiçbir şey harcamaz. Pilde çalışma süresini kısaltır, orada `off` daha iyidir.
- **Okunaklılık:** parlaklığın sabit bir sınırı vardır, metin, çubuklar ve seçim olduğu gibi kalır. Soluk yorumlar en kolay `soft`, en zor `strong` ile okunur. `noctra motion off` ile duran bir resimdir.

## Birden fazla bilgisayar

`noctra sync` temayı, dili, adı, programlama dillerini, AI modelini, `local.zsh` dosyasını ve yazi ile btop ayarlarını tüm bilgisayarlarda aynı tutar.

1. **İlk bilgisayar:** `noctra sync`. GitHub’da `gh` ile oturum açtıysanız Noctra orada `noctra-sync` adlı özel depoyu oluşturur. Aksi hâlde: boş bir Git deposunun adresiyle `noctra sync setup`.
2. **Anahtar:** `noctra sync key` anahtarı gösterir. Anahtarı parola yöneticinizde saklayın. Anahtar olmadan verileri kimse okuyamaz, siz bile.
3. **Başka bir bilgisayar:** Orada da `noctra sync`, ardından anahtarı yapıştırın.

Bundan sonra, bir şey değiştirdiğinizde her bilgisayarda `noctra sync` yeterlidir.

- **Şifreli:** `age` her şeyi bilgisayarınızda şifreler. Depoda yalnızca okunamayan tek bir dosya bulunur.
- **Daha fazla dosya:** `noctra sync add ~/.gitconfig` ev dizininizden dosya veya klasör ekler, `noctra sync remove` çıkarır.
- **Asla dahil edilmeyenler:** AI anahtarları ve AI’nın belleği. Noctra, özel anahtar ve parola içeren tipik dosyaları eklediğiniz klasörlerde bile dışarıda bırakır. Diğer dosyalardaki parolaları tanımaz.
- **İki bilgisayarda değiştirilmişse:** Noctra farkı gösterir ve sorar. Üzerine yazılan her şeyi `noctra restore` ile bulursunuz.
- **Silme:** Eşitlenen bir dosyayı veya temayı silerseniz sonraki `noctra sync`, diğer bilgisayarlardan da silinip silinmeyeceğini sorar. Hayır derseniz geri gelir. Bu arada başka bir bilgisayar onu değiştirdiyse kalır. Orada silinenleri `noctra restore` ile bulursunuz. Bunun için tüm bilgisayarlarda Noctra 1.28 gerekir. Bir şey yalnızca disk bağlı olmadığı için eksikse Ctrl+C ile durdurun. `noctra sync remove` bir girdiyi eşitlemeden tamamen çıkarır, dosyalar o zaman her bilgisayarda kalır.
- **Durdurma:** `noctra sync off`

## Kendi temanız

`noctra theme new` bir yardımcı açar. Arka planı ve vurguyu siz seçersiniz, Noctra diğer renkleri bulur. Değiştirirken bir resim istemi, kodu ve farkları gösterir, her rengin yanında kontrastı yazar.

- **Okunaklı:** Metin arka planda 7:1, diğer renkler 4,5:1 kontrast ister. ✗ zor okunanı gösterir, `f` onu olabilecek en küçük değişiklikle onarır. **Kontrast: yüksek** tüm renklerde 7:1 (WCAG AAA), seçimlerde ve vurgulanan sözcüklerde 4,5:1 ister.
- **Tuşlar:** ←→ değiştirir, `+` `-` parlaklık, `<` `>` güç, Enter `#7fb0ff` gibi bir renk alır, `z` rastgele seçer, `u` geri alır, `s` kaydeder.
- **Başka bir terminalden:** `noctra theme import Dracula.conf` kitty, Ghostty ve Windows Terminal (JSON) temalarını okur.
- **Sorusuz:** `noctra theme new deniz --background '#0a1a20' --accent '#ff9966'`, ayrıca `--light`, `--soft`, `--strong` veya `--contrast` ile.
- **Denetleme:** `noctra theme check deniz` tüm renklerin kontrastını listeler, `--fix` onları onarır. `noctra theme edit deniz` ve `noctra theme remove deniz` de vardır.
- **Paylaşma:** Tema, `~/.config/noctra/themes/deniz.theme` dosyasıdır. Yalnızca renk içerir, içindeki hiçbir şey çalıştırılmaz. `noctra sync` onu diğer bilgisayarlarınıza taşır. Bir temayı silerseniz sonraki eşitleme, orada da silinip silinmeyeceğini sorar.

## Açık, koyu ve yüksek kontrast

`noctra theme auto` temayı sistemle birlikte açık ve koyu arasında değiştirir. Şu anki temanız koyuysa koyu mod için, açıksa açık mod için kullanılmaya devam eder.
İkisini birden şöyle seçersiniz: `noctra theme auto dawn velvet`. `noctra theme night` gibi sabit bir tema geçişi sona erdirir.

- **Yüksek kontrast:** `contrast-dark` ve `contrast-light`. Her metin rengi, arka planda ve değişen satırlarda en az 7:1 oranına (WCAG AAA) ulaşır. Vurgulanan sözcükler ve seçimler en az 4,5:1 oranındadır.
- **Sistemde kontrast açıksa:** `auto` ile Noctra kontrast temalarını kendiliğinden kullanır.
- **Açık pencereler:** tmux, Neovim ve kitty hemen, açık shell’ler bir sonraki prompt’ta değişir.
- **Nasıl çalışır:** Linux ve macOS, değişikliği `auto` tarafından kurulan küçük bir servis aracılığıyla bildirir. WSL’de ve servis yoksa Noctra her shell açılışında kontrol eder.

## Programlama dilleri

`noctra stack` ortamları gösterir ve ekler. Bir projede başka bir sürüm için orada `mise use node@24` çalıştırın.
Sürüm `mise.toml` dosyasına kaydedilir ve klasöre girdiğinizde etkinleşir.

| Ortam | İçerik |
|---|---|
| `node`, `deno` | JavaScript ve TypeScript, pnpm ve Bun ile veya Deno ile |
| `python`, `ruby`, `php` | Python, Ruby, Composer ile PHP |
| `go`, `rust`, `zig`, `cpp` | Go, Rust, Zig, C ve C++ için CMake ve Ninja. C derleyicisi sistemden gelir |
| `java`, `kotlin`, `dotnet`, `swift` | Java, Gradle ile Kotlin, C# ile .NET, Swift |
| `flutter` | Flutter ve Dart |
| `infra`, `cloud` | OpenTofu ve Helm, kubectl, k9s ve lazydocker |

Neovim bunlar için dil sunucularını ve söz dizimi renklerini kendisi kurar. Framework’leri `package.json` dosyasından tanır: Vue, Nuxt, Svelte, Astro,
Angular, Tailwind CSS, Prisma, GraphQL ve Biome. Bunların dil sunucusu, güvendiğiniz ilk projeyle birlikte gelir. React, Next.js, Django,
Laravel, Rails ve Spring kendi dillerinin dil sunucusunu kullanır. Boşluk, sonra `cf` projenin Prettier’ı ile, yoksa Biome, Ruff veya dil sunucusuyla biçimlendirir.

## Animasyonlar

Her terminalde: yeni sekmede ve menüde logonun üzerinden geçen bir ışık, Neovim’de hareket ve AI göstergesi. İmleç izi yalnızca kitty’de vardır.
`noctra motion off` her şeyi kapatır, `noctra motion on` yeniden açar.
Kendiniz seçim yapmadıysanız sisteminizin azaltılmış hareket ayarı geçerlidir. Açık Neovim pencereleri hemen uyum sağlar.

## Araçlar

`noctra dash` veya Ctrl+A, sonra `i` panoyu açar: saat, hava, işlemci, bellek, ağ, ekran kartı, pil, depolama, odak, görevler, müzik, commit’leriniz, takvim, yoğun programlar, konteynerler, dünya saati ve GitHub. Küçük değerler tmux’un üstünde ve karşılamanın altında da görünür.

Orada bir kedi yaşar. İşlemci çok çalışınca koşar, müzikle dans eder, siz odaklanırken birlikte çalışır, gece uyur, pil boşalınca yorulur ve commit’ten sonra zıplar. Arkasında şehrinizin gerçek havası görünür: yağmur, kar, sis veya fırtına; şehir yoksa mevsim.

- **Açma ve kapama:** `noctra gadgets` hepsini gösterir, panoda `e` tuşuna basın. Doğrudan: `noctra gadgets off cat media`, tmux için `noctra gadgets bar off`, karşılama için `noctra gadgets welcome off`, hepsi için `noctra gadgets off`.
- **İnce veya tasarruflu:** `noctra gadgets quality high` kedi ve gökyüzünü iki kat çözünürlükle ve daha akıcı çizer, `eco` daha büyük noktalarla ve daha az işlemle. `auto` ince olanı, pilde ve SSH ile tasarruflu olanı seçer. Panoda `h` tuşu değiştirir.
- **Hava:** yalnızca `noctra gadgets city Ankara` komutundan sonra. Open-Meteo.com arama için adı, sonra yalnızca yaklaşık bir kilometreye yuvarlanmış konumu alır. `noctra gadgets city off` konumu siler, `noctra gadgets unit f` Fahrenheit gösterir. Veriler: Open-Meteo.com, CC BY 4.0.
- **Randevular:** `noctra agenda add` bir takvim dosyası, böyle dosyaların olduğu bir klasör veya bir takvimin özel adresini (iCal, `https://…`) sorar; Google, Outlook, iCloud ve Nextcloud bunu sunar. Noctra onu 15 dakikada bir okur ve içinde hiçbir şeyi değiştirmez. Adres parola gibidir: `~/.config/noctra/calendars.txt` içinde kalır, bu dosyayı yalnızca siz okuyabilirsiniz ve `noctra sync` onu dışarıda bırakır. tmux yalnızca sonraki randevunun saatini gösterir, başlığını asla.
- **GitHub:** başta kapalıdır. `noctra gadgets on github`, `gh` oturumunuzla açık pull request’leri gösterir.
- **Durum:** `noctra status add example.com` bir siteyi, `noctra status add sahip/proje` ise oturum açtığınız `gh` ile bir GitHub projesinin CI sonucunu izler; CI başka yerde çalışıp GitHub’a yalnızca sonucu bildirse de olur. Noctra, çubuğuyla tmux veya panel açık olduğu sürece 5 dakikada bir sorar. Bir şey bozulursa bildirim göndermeden önce ikinci kez bakar, yeniden çalışınca da haber verir. Kart, bir sertifika bitmeden 14 gün önce de uyarır. Bir sorun varsa `noctra status` 1 koduyla, durum anlaşılamazsa 3 koduyla biter, bu betiklerde işe yarar. Adresler bu bilgisayarda `~/.config/noctra/status.txt` içinde kalır.
- **Dünya saati:** `noctra gadgets world America/New_York Asia/Tokyo`.
- Diğer tüm değerler bilgisayarınızda kalır. Bazıları her yerde yoktur: müzik yalnızca Linux’ta, işlemci sıcaklığı macOS’ta yok.
- Araçlar için `python3` gerekir. `noctra motion off` ile görüntü durur.

## Kendi gadget’larınız

`noctra gadgets new kahve` `~/.config/noctra/gadgets` içinde küçük bir program oluşturur, `noctra gadgets test kahve` onu çalıştırır, kartı ve tüm hataları gösterir. Programlama dili serbesttir.

- Yazdığı metin karta dönüşür. İlk satır aynı zamanda tmux ve karşılama için kısa metindir. Sekme karakteri satırın kalanını sağa taşır.
- `:green Metin` bir satırı renklendirir (red, orange, yellow, green, cyan, blue, purple, pink, muted), `:bar 70` yüzde çubuğu, `:graph 1 4 2 8` eğri çizer.
- Dosyanın başındaki yorumlar görünümü belirler: `noctra-title`, `noctra-icon`, `noctra-every` (`30s`, `5m`, `1h`), tmux için `noctra-bar: on` ve karşılama için `noctra-greeting: on`.
- Böyle bir program sizin haklarınızla çalışır, bu yüzden yalnızca bildiğinizi ekleyin. Noctra yalnızca size ait olan ve başka kimsenin değiştiremediği programları başlatır ve 20 saniye sonra durdurur. `noctra sync` onları kopyalamaz.
- Çıktı yoksa kart da yoktur. `noctra gadgets off kahve` onu kapatır; açık bir panel yeni gadget’ı yeniden başlatınca bulur.

## Bildirimler

Bir komut 20 saniyeden uzun sürdüyse ve penceresi görünmüyorsa, bir bildirim bittiğini veya başarısız olduğunu söyler. `noctra notify 60` süreyi değiştirir, `noctra notify off` kapatır, `noctra notify test` deneme için bir tane gönderir.

- Yalnızca programın adı geçer, örneğin `just test`; seçenekler, dosya adları veya sonrası asla.
- Editörler, `ssh`, `less` ve içinde çalıştığınız diğer programlar sessiz kalır, Ctrl+C ile bitirdiğiniz her şey de. Eklemek için: `~/.config/noctra/local.zsh` içinde `NOCTRA_QUIET=(name)`.
- SSH üzerinden bildirimi kendi terminaliniz gösterir: kitty, Foot, iTerm2, Ghostty ve WezTerm bunu yapabilir.
- Terminal, penceresinin önde olup olmadığını söylemiyorsa bildirim her zaman gelir. Mac’te Noctra o zaman hangi programın önde olduğuna bakar.

## Terminaller

Noctra, `noctra install` sırasında bulduğu bu terminallerin her birini ayarlar. Birini sonradan mı kurdunuz? `noctra install --config-only`.

| Terminal | Kurulumdan sonra |
|---|---|
| kitty | yapılacak bir şey yok |
| iTerm2 | kurulum **Noctra** profilini varsayılan olarak önerir, sonradan bunu `noctra doctor --fix` yapar. Ardından iTerm2’yi yeniden başlatın. Profilleriniz olduğu gibi kalır |
| Ghostty | açık sekmeler temaya bir sonraki komut satırında uyar; tmux içinde veya kendi renkleriniz varsa uymaz. O durumda yapılandırmayı yeniden yükleyin: Linux’ta Ctrl+Shift+, tuşları, macOS’ta Cmd+Shift+, tuşları |
| WezTerm, Alacritty | yapılacak bir şey yok, tema değişiklikleri hemen etkili olur |
| GNOME Terminal | kurulum **Noctra** profilini varsayılan yapmayı önerir, sonradan bunu `noctra doctor --fix` yapar. Tema değişiklikleri hemen etkili olur |
| Ptyxis (Fedora), Flatpak sürümü hariç | GNOME Terminal gibi, Noctra ayrıca fontu da değiştirir. Font, Ptyxis’te tüm profiller için geçerlidir |
| Foot, Terminator | yapılacak bir şey yok, yeni pencereler Noctra kullanır. Terminator’ı daha önce ayarladıysanız sağ tıklayın ve Profiller altında **Noctra** profilini seçin |
| Konsole, Tilix, COSMIC Terminal | o terminalde `noctra doctor --fix` çalıştırın, sonra yeni bir sekme açın. Konsole yeni temayı ancak yeniden başlatıldıktan sonra gösterir |
| Xfce Terminal 1.1 veya üzeri | Konsole gibi. Profilleri yoktur, bu yüzden Noctra ayarların kendisini değiştirir ve kaldırma sırasında eski hâline getirir |
| macOS Terminal | iTerm2 gibi, ama kurulumu bu terminalde çalıştırırsanız yeniden başlatma gerekmez. macOS 26 ve sonrası için, eski sürümler tüm renkleri göstermez. Terminal, yüklenmiş bir profilin renklerini saklar. Kendi temanızı değiştirirseniz Noctra onu yeniden yüklemeyi önerir. Elle: önce profili ayarlarda silin, sonra dosyayı açın, yoksa adının sonunda 1 olan ikinci bir profil oluşur. Açık pencereler bu sırada varsayılan profile geçer |
| Windows Terminal | yeniden başlatın ve profil listesinden **Noctra (Ubuntu)** profilini açın, aşağıya bakın |

WezTerm için kendi yapılandırmanız veya Alacritty’de kendi `[general]` bölümünüz zaten varsa kurulum, eklemeniz gereken satırı
gösterir. Eski bir `alacritty.yml` dosyasını önce `alacritty migrate` ile dönüştürün. Bu terminallerde Ctrl+Shift+I AI’yı yan panel olarak, 110 sütundan dar pencerelerde ise tüm pencerede açar.
Foot ikisini de tanır; diğer Linux terminallerinde ve Windows Terminal’de Alt+I, macOS Terminal’de `noctra ai side` kullanın. tmux dışında Noctra bunun için shell ile birlikte sona eren bir tmux oturumu açar.
Mac üzerinde iTerm2, Ghostty, WezTerm, kitty ve Terminal, macOS 27 ve Apple Silicon ile test edildi.

### WSL 2 ile Windows Terminal

Noctra WSL içinde çalışır. WSL henüz yoksa PowerShell’i yönetici olarak açın, `wsl --install -d Ubuntu` çalıştırın ve Windows’u yeniden başlatın.
Ardından PowerShell’de, yönetici hakları olmadan:

```powershell
irm https://raw.githubusercontent.com/alfavers/noctra/main/install.ps1 -OutFile install.ps1
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

İlk satır betiği yalnızca indirir, böylece önce okuyabilirsiniz. `Bypass` yalnızca bu tek çağrı için geçerlidir. Zaten WSL içindeyseniz orada normal kurulum yeterlidir.

- **Font:** Windows Terminal’i yeniden başlattıktan sonra eksikse Windows oturumunu kapatıp yeniden açın.
- **AI yan paneli:** Alt+I, tmux içinde ayrıca Ctrl+A, sonra a.
- **Pano:** Neovim’de `y` Windows’a kopyalar, Ctrl+Shift+V Windows’tan yapıştırır.
- **API anahtarları:** Windows bunları Windows kullanıcınız için şifreler. `~/.config/noctra/keys` içinde saklanırlar.
- **Otomatik mod:** Komutlar WSL’de yine onay ister, sandbox orada henüz kullanıma açılmadı.

Bu yol henüz gerçek bir Windows bilgisayarında test edilmedi.

## AI

`noctra ai setup` sağlayıcıyı kurar, `noctra ai` sohbeti başlatır, `noctra ai "soru"` tek bir görev çalıştırır.
Yanıtlar yazıldıkça paragraf paragraf görünür. Ctrl+C ajanı durdurur. `noctra ai forget` kayıtlı anahtarları siler.

**Ollama:** `noctra ai setup ollama` kendi bilgisayarınızdaki bir modeli kullanır, anahtar ve ücret gerekmez. Kodunuz ve sorularınız orada
kalır. Ollama’yı ollama.com adresinden kurun ve araç kullanabilen bir model yükleyin, örneğin `ollama pull qwen3:8b`. Kurulum yalnızca uygun
modelleri sunar, Ollama’nın kendi bulutunda çalıştırdıklarını sunmaz. Küçük modeller, sağlayıcıların büyük modellerinden daha çok hata
yapar, bu yüzden değişikliklerini dikkatle inceleyin. Ekran kartı yoksa bir yanıt dakikalar sürebilir. Noctra 32.768 token’lık bir bağlam
kullanır; `OLLAMA_CONTEXT_LENGTH=65536` daha uzun sohbetlere izin verir ve daha çok bellek ister. Ajan en az 8.192 token’lık bir model ister.
`OLLAMA_HOST` başka bir adres belirtir. Başka bir bilgisayarsa https gerekir ve kodunuz oraya gider.

**Yan panel:** Ctrl+Shift+I veya Alt+I paneli açar ve kapatır, tmux içinde ayrıca Ctrl+A ve sonra a. `noctra ai side`
aynısını yapar. Panel kapalıyken ajan çalışmaya devam eder, onu yalnızca `/exit` sonlandırır. Her projenin kendi sohbeti vardır.

| Sohbette | Etki |
|---|---|
| `/auto` | otomatik modu aç/kapat |
| `/until komut` | bu komut başarılı olana kadar çalış; `/until off` bitirir |
| `/undo` | son görevdeki dosya değişikliklerini geri al |
| `/compact` | sohbeti özetle; önemli olanı ekleyebilirsiniz |
| `/sessions` | bu projenin tüm sohbetlerini numara, tarih ve modelle göster |
| `/resume [no.]` | son veya seçilen sohbete devam et, sağlayıcı ve model aynı olmalı |
| `/rename [no.] ad` | bu veya seçilen sohbeti yeniden adlandır |
| `/delete no.` | bir sohbeti onay aldıktan sonra kalıcı olarak sil |
| `/memory` | notları göster |
| `/remember metin` | bu proje için hatırla, başında `user:` ile tüm projeler için |
| `/forget 2` | 2 numaralı notu sil |
| `/new`, `/help`, `/exit` | yeni sohbet, yardım, çıkış |

**Otomatik mod:** Ajan değişiklikleri sormadan kaydeder. Komutlar, ağ erişimi olmayan bir sandbox içinde projenin kopya görünümü
üzerinde çalışır, ardından değişen dosyalar aktarılır. `/undo` bunları da geri alır. Şu durumlarda yine size sorulur:

- kendiliğinden program başlatan dosyalarda, örneğin `mise.toml`, Git hook’ları veya dotfiles,
- tek seferde 2000’den fazla değişen dosyada veya 100 MB’ın üzerinde,
- bir komut sandbox içinde başarısız olursa veya daha fazlasını gerektirirse, örneğin `npm install` veya `git commit`. Bu durumda
  ondan hiçbir şey aktarılmaz ve normal çalışıp çalışamayacağına siz karar verirsiniz.

Sandbox için Linux ve Bubblewrap 0.11 veya üzeri gerekir. Yoksa, macOS’ta da olduğu gibi, her komut onay ister. Ajanın yazdığı kod,
siz veya programlarınızdan biri onu başlattığı anda sizin yetkilerinizle çalışır, örneğin bir editör veya dosyaları
izleyen bir servis. Önce `gd` ile değişikliklere bakın.

**Bellek:** Ajan hatırlamak istediği şeyi önerir ve yalnızca onayınızla kaydeder. Notlar,
`~/.config/noctra/memory` içindeki okunabilir dosyalardır. Parolalar ve anahtarlar oraya ait değildir.

**Uzun sohbetler** otomatik olarak özetlenir. Her yanıttan sonra bağlamın ne kadar dolu olduğunu görürsünüz. Tüm sohbetler
`~/.local/state/noctra/ai` içinde şifrelenmeden saklanır.

### Gerçekten çalışana kadar

`noctra ai until "just test"` yapay zekâyı turlar hâlinde çalıştırır: değiştir, denetle, düzelt. Bir görev de ekleyebilirsiniz: `noctra ai until "just test" "Bir arama ekle"`. Sohbette `/until just test` aynısını yapar ve sonraki her istek için geçerli olur.

- **Noctra kendisi denetler:** Komutu yapay zekâ değil Noctra başlatır. İşi yalnızca onun sonucu bitirir, yapay zekânın sözü değil.
- **Sınırlar:** 8 turdan sonra ya da yapay zekâ artık bir şey değiştirmeyince biter. `/undo` tüm turların değişikliklerini bir kerede geri alır.
- **Onay:** Değişiklikler her zamanki gibi sorar, `a` hepsine izin verir. Denetim korumalı alanda çalışır, çünkü orada başlayanı yapay zekâ yazmış olabilir. Geçmezse ya da korumalı alan yoksa Noctra bu komutun normal çalışıp çalışamayacağını bir kez sorar.
- **Değişen testler:** Yapay zekâ testleri de değiştirdiyse sonunda yazar. Onlara bakın, çünkü bir test zayıflatılarak da geçilebilir.
- **Maliyet:** Her tur, sağlayıcınıza yeni bir istektir.

`/until` olmadan da değişiklik içeren her istek, sonrasında başarılı olan son komutla ya da değişikliklerin denetlenmediği notuyla biter. Normal izin verilen bir komutun kendi değiştirdiği ya da sildiği dosyalar sayılmaz.

## Özelleştirme

| Ne | Nerede |
|---|---|
| Alias’lar, değişkenler, kendi fonksiyonlarınız | `~/.config/noctra/local.zsh` |
| Daha fazla proje klasörü | `~/.config/noctra/settings.conf` içinde `projects=/home/ben/Projects:/srv/code` |
| kitty, tmux, Git | ilgili dosyada, Noctra bloğunun altında |
| yazi | `~/.config/noctra/yazi/yazi.toml`; `ya pkg` ile kurulan eklentiler korunur |
| Karşılama ekranını kapatma | `~/.zshenv` içinde `export NOCTRA_WELCOME=0` |

Neovim, yazi, btop ve Lazygit için kendi yapılandırmalarınız Noctra’nınkilerden önceliklidir.

## Bir şey takılırsa

| Sorun | Çözüm |
|---|---|
| Belirsiz hata | `noctra doctor` nedeni ve komutu söyler |
| Simgeler kutu olarak görünüyor | terminalde *JetBrainsMono Nerd Font* fontunu seçin; kitty’de zaten ayarlıdır |
| Eski bir dosyayı geri getirme | `noctra restore` |
| Shell yavaş açılıyor | `noctra bench`, ardından `local.zsh` dosyasını kontrol edin |
