# bayrak

Omarchy kilit açma (Plymouth) ekranındaki **Omarchy wordmark**'inin içinde dalgalanan bayraklar ve bunları bar'dan seçmeni sağlayan gerçek Omarchy shell eklentisi.

## İçerik

- `flags.plymouth/` — kurulabilir Omarchy shell eklentisi (`bar-widget`)
- `menu/omarchy-menu.jsonc` — **Görünüm → Kilit aç** satırını bayrak seçiciye bağlayan menü override'ı
  (`~/.config/omarchy/extensions/omarchy-menu.jsonc` içine kopyalanır)
- `flags.plymouth/themes/<ülke>/` — 31 bağımsız, kendi kendine yeterli Plymouth teması
  (30 animasyon karesi, script, metadata, `install.sh` / `revert.sh`)

Ülkeler (31): Türkiye, Hindistan, Almanya, Fransa, ABD, Ukrayna, Rusya, İtalya,
Çin, İspanya, Brezilya, Venezuela, Küba, Kuzey Kore, Endonezya, Arjantin, İran,
Danimarka, Avusturya, Hollanda, İngiltere, Güney Afrika, Pakistan, İsviçre,
Malezya, Vietnam, Filipinler, Meksika, Şili, Kolombiya, Peru.

## Önizleme

Sıralı görsel: [`preview/all-flags-in-order.png`](preview/all-flags-in-order.png)  
Sırayla geçen animasyon: [`preview/all-flags-in-order.gif`](preview/all-flags-in-order.gif)

## Kurulum

```bash
cp -r flags.plymouth ~/.config/omarchy/plugins/
omarchy plugin enable flags.plymouth --section centerEnd
mkdir -p ~/.config/omarchy/extensions
cp menu/omarchy-menu.jsonc ~/.config/omarchy/extensions/omarchy-menu.jsonc
omarchy restart shell
```

**Görünüm → Kilit aç** artık 31 bayrağın tamamını, stok Omarchy kilit temalarını ve varsayılan ekranı gösteren görsel seçiciyi açar. Bar ikonu da aynı seçimi sunar. Uygulama görünür bir terminalde `sudo` ile yapılır; efekt sonraki açılışta görünür. Sağ tık veya son satır stok Omarchy kilidini geri yükler.

Seçici etiketleri `~/.config/omarchy/language` dosyasını izler (Türkçe/İngilizce). Omarchy'nin görsel seçici etiketleri dosya adından ASCII-only regex ile başlıklandırdığı için `İspanya` → `İSpanya` oluyordu; `make_selector_previews.py` doğru etiketi 1600×900 önizlemenin içine çizer ve seçici `--show-labels` olmadan açılır. Dosya adları yalnızca eşleştirme için ASCII slug'tır.

Bayrak önizlemelerinde şeritler afiş oranında çizilir; arma/yıldız/hilal gibi öğeler resmi görsellerden en-boy oranı bozulmadan yapıştırılır (İspanya arması, Brezilya elmas/gökyüzü, Çin yıldızları, Meksika kartalı vb. ezilmez).

## Test

```bash
bash flags.plymouth/test_plugin.sh
omarchy plugin validate flags.plymouth
```

Eklenti kimliği `flags.plymouth` (Omarchy'nin reserved `omarchy.*` alanı kullanılmıyor).

## Lisans

MIT — bakınız `LICENSE`.
