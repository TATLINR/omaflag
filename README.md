# bayrak

Omarchy kilit açma (Plymouth) ekranındaki **Omarchy wordmark**'inin içinde dalgalanan bayraklar ve bunları bar'dan seçmeni sağlayan gerçek Omarchy shell eklentisi.

## İçerik

- `flags.plymouth/` — kurulabilir Omarchy shell eklentisi (`bar-widget`)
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
omarchy restart shell
```

Bar'daki yeni ikona tıkla, bayrak seç. Uygulama görünür bir terminalde `sudo` ile yapılır; efekt sonraki açılışta görünür. Sağ tık veya son satır stok Omarchy kilidini geri yükler.

## Test

```bash
bash flags.plymouth/test_plugin.sh
omarchy plugin validate flags.plymouth
```

Eklenti kimliği `flags.plymouth` (Omarchy'nin reserved `omarchy.*` alanı kullanılmıyor).

## Lisans

MIT — bakınız `LICENSE`.
