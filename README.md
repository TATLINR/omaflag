# omaflag

Omarchy kilit açma (Plymouth / disk şifresi) ekranındaki **OMARCHY** yazısının
içinde dalgalanan bir bayrak. Bar'daki 󰈻 ikonundan bayrağı seçersin, bir sonraki
açılışta yazının içinde dalgalanır.

*A waving flag inside the Omarchy wordmark on the Plymouth unlock (disk
password) screen. Pick it from the bar icon; it shows on the next boot.*

![Türkiye](preview/tr.gif)

## Bayraklar / Flags (48)

Türkiye en başta; geri kalanı kabaca Omarchy kullanımına göre sıralı
(indirmelerin ~%28'i ABD'den, site trafiğinde ardından Brezilya ve Rusya, kişi
başına en çok İzlanda/Norveç/Danimarka):

Türkiye, ABD, Brezilya, Rusya, Almanya, Hindistan, Birleşik Krallık, Fransa,
Kanada, Polonya, Hollanda, İspanya, İtalya, Ukrayna, Japonya, Güney Kore,
İsveç, Norveç, Danimarka, Finlandiya, İzlanda, Avustralya, Çekya, Portekiz,
Belçika, İsviçre, Avusturya, Romanya, İrlanda, Yunanistan, Macaristan,
Yeni Zelanda, Çin, Endonezya, Arjantin, Meksika, Şili, Kolombiya, Peru,
Güney Afrika, Pakistan, Malezya, Vietnam, Filipinler, Venezuela, Küba, İran,
İngiltere.

![Bayraklar](preview/flags.jpg)

Yeni bayrak eklemek: `flags/<kod>.svg` koy ve `flags/flags.tsv`'ye bir satır ekle.

## Kurulum / Install

Gereksinimler (Omarchy'de zaten kurulu): `imagemagick`, `librsvg`
(`rsvg-convert`), `plymouth`, `sudo`. Omarchy 4.5+ ile test edildi.

```bash
git clone https://github.com/TATLINR/bayrak ~/.config/omarchy/plugins/io.github.tatlinr.omaflag
omarchy plugin enable io.github.tatlinr.omaflag --section centerEnd
```

İsteğe bağlı: **Görünüm → Kilit aç** menüsünü görsel bayrak seçiciye bağlamak
için `extras/omarchy-menu.jsonc` içeriğini
`~/.config/omarchy/extensions/omarchy-menu.jsonc` dosyasına ekle. Seçicide
bayrakların yanında Omarchy'nin kendi kilit temaları ve "Varsayılan Omarchy"
de durur.

Panel bir kısayola da bağlanabilir: `omarchy-shell io.github.tatlinr.omaflag toggle`.

## Kullanım / Usage

- Bar ikonuna tıkla → bayrağı seç (ok tuşları + Enter da çalışır).
- Açılan terminalde `sudo` şifreni gir. Kareler kullanıcı olarak üretilir,
  yalnızca Plymouth teması kurulumu ve initramfs yenileme root ile yapılır.
- Sağ tık veya listedeki son satır stok Omarchy ekranını geri getirir.

Komut satırı:

```bash
omaflag.sh list            # bayraklar
omaflag.sh apply tr        # Türkiye bayrağını kur
omaflag.sh current         # etkin bayrak
omaflag.sh reset           # stok Omarchy kilidine dön
omaflag.sh menu            # görsel seçici
omaflag.sh render tr dir/  # sadece kareleri üret (root gerekmez)
```

## Nasıl çalışır / How it works

- Kareler kurulum anında, yüklü Omarchy'nin kendi yazı logosundan
  (`$OMARCHY_PATH/default/plymouth/logo.png`) şablon olarak ImageMagick ile
  üretilir; bu yüzden depo 48 bayrak için yalnızca ~370 KB SVG taşır ve yazı
  şekli Omarchy sürümüyle hep uyumludur.
- Bayrak yazının genişliğine yayılırken arma/yıldız/hilal gibi öğeler oranını
  korur (`flags.tsv` içindeki `keep_left/keep_right/zoom`).
- `omaflag` adında ayrı bir Plymouth teması kurulur: stok `omarchy.script`
  alınır, logo yerine 30 kare konur ve yenileme döngüsüne kare adımı eklenir.
  Tema renkleri ve şifre kutusu varsayılanla aynı kalır. Stok tema dosyalarına
  dokunulmaz.
- Omarchy'de **Görünüm → Kilit aç**'tan stok bir tema seçmek omaflag'i
  otomatik olarak devre dışı bırakır.

## Kaldırma / Removal

```bash
~/.config/omarchy/plugins/io.github.tatlinr.omaflag/omaflag.sh reset
omarchy plugin remove io.github.tatlinr.omaflag
```

`reset`, Plymouth'u `omarchy` temasına döndürür, `/usr/share/plymouth/themes/omaflag`
klasörünü siler ve initramfs'i yeniden üretir. Menü eklemesi yaptıysan
`~/.config/omarchy/extensions/omarchy-menu.jsonc` içinden `appearance.unlock`
satırını sil.

## Test

Omarchy 4.5.0 ISO'su QEMU'da şifreli (LUKS) kurulup denendi: bar paneli,
terminalde `sudo` ile kurulum, açılışta dalgalanan bayrak, `reset` ve görsel
seçici.

```bash
bash tests/test.sh
```

Not: Omarchy 4.5'in `omarchy plugin validate/remove/update` komutları kimliği
`[A-Za-z0-9]` ile kontrol ediyor; sistem yereli `tr_TR` olduğunda bash bu
aralıkta `i` harfini eşleştirmiyor ve `io.github...` "invalid plugin id"
hatası veriyor. Geçici çözüm: `LC_ALL=C.UTF-8 omarchy plugin validate ...`.

## Lisans / License

MIT — `LICENSE`. Bayrak SVG'leri [flag-icons](https://github.com/lipis/flag-icons) (MIT).
