<p align="center">
  <img src="docs/images/hero.png" alt="Headphone Dial: Sony WH-1000XM5 için gürültü engelleme, ekolayzer, ses kaynağı ve pil gösteren menü çubuğu paneli" width="100%">
</p>

<p align="center">
  <a href="https://apps.apple.com/app/id6833635897"><img src="docs/images/mac-app-store-tr.svg" alt="Mac App Store'dan indirin" height="44"></a>
</p>

<p align="center">
  <a href="README.md">English</a> · <b>Türkçe</b> · <a href="https://kulaklikkontrol.github.io/">Web sitesi</a>
</p>

Kulaklığınızın telefonda uygulaması var, Mac'te yok. Headphone Dial ile gürültü engelleme, ekolayzer, pil ve Mac ↔ iPhone geçişi menü çubuğunda, tek tık uzağınızda. SwiftUI ile yazılmış yerel bir Mac uygulamasıdır; ücretsizdir, reklam ve hesap yoktur.

> [!NOTE]
> Headphone Dial, **Kulaklık Kontrol** (Headphone Control) uygulamasının yeni adıdır. App Store'da şimdilik eski adla 1.7 sürümü var. Buradaki kod 1.8 sürümüdür.

## Neler yapar?

<table>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/images/modes.png" alt="Gürültü engelleme, ortam sesi ve kapalı düğmeleri; altında profiller ve ses geçişi"><br>
      <b>Gürültü modunu tek tıkla değiştirin.</b><br>
      Gürültü engelleme, ortam sesi ya da kapalı. Sevdiğiniz ayarları profil olarak kaydedin; görüşme başlayınca ya da bir uygulama açılınca kendiliğinden uygulansın.
    </td>
    <td width="50%" valign="top">
      <img src="docs/images/eq.png" alt="Clear Bass ve beş bantlı ekolayzer"><br>
      <b>Sesi ayarlayın.</b><br>
      Kulaklığın bildirdiği hazır ayarları kullanın ya da Clear Bass ve beş bantla kendinizinkini yapın.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/images/devices.png" alt="Eşleştirilmiş cihazlar listesi ve sesi alma düğmesi"><br>
      <b>Sesi Mac ile iPhone arasında taşıyın.</b><br>
      Sesin hangi cihazdan geldiğini görün ve devralın. İsterseniz Mac'te ses başlayınca kulaklık Mac'e geçer.
    </td>
    <td width="50%" valign="top">
      <img src="docs/images/keys.png" alt="Klavye kısayolu ayarları"><br>
      <b>Eliniz klavyede kalsın.</b><br>
      Mod, hazır ayar, profil ve ses geçişi için kısayollar. Widget'lar, Siri ve Kestirmeler de çalışır.
    </td>
  </tr>
</table>

Ayrıca pil geçmişi, düşük pil uyarısı, açık ve koyu görünüm ve sekiz dil var. Yanınızda kulaklık yoksa demo modu uygulamayı gezdirir.

## Kulaklığımla çalışır mı?

Bu projede gerçek cihazda test edilen tek model **Sony WH-1000XM5**. Diğer her şey deneysel; geri bildiriminiz çok işe yarar.

Buradaki kod 1.8 (46) ve bu sürüm o kulaklıkta denendi: bağlantı, gürültü modu, ekolayzer ve widget'lar çalışıyor. Bir kısmı şimdilik yalnız otomatik testler sınadı: macOS kontrol kanalını reddederse "Bağlan" düğmesi Bluetooth bağlantısını yeniliyor, ama denediğimiz sırada macOS kanalı reddetmedi.

| Kulaklık | Durum | Mac'ten |
|---|---|---|
| Sony WH-1000XM5 | ✅ Test edildi | Gürültü modu, EQ, Konuşarak Sohbet, cihazlar, tuşlar, pil |
| 18 Sony modeli daha (WH-1000XM4, WH-1000XM6, WF-1000XM5, LinkBuds…) | 🧪 Deneysel | Kulaklığın yanıt verdiği ayarlar |
| Bose (QuietComfort, QC Ultra, 700, QC35), Sennheiser MOMENTUM 4, JBL LIVE 770NC / Tune 770NC / Tune 670NC, CMF Buds Pro 2, REDMI Buds 8 Pro, QCY MeloBuds Pro, realme Buds Air7 Pro | 🧪 Deneysel, varsayılan kapalı | Gürültü modu; bazı modellerde EQ ve pil |
| Technics EAH-AZ100, eski Samsung Galaxy Buds modelleri | 🧪 Deneysel, varsayılan kapalı | Yalnız bilgi |
| Diğer Bluetooth kulaklıklar | 🧪 Deneysel | Bağlanma, sesi Mac'e alma, ses düzeyi; macOS bildiriyorsa pil |

[Tam liste](docs/multibrand/support-list.md) 55 markadan 430 modeli kapsar.

**Başka bir modelde mi denediniz?** [Nasıl gittiğini yazın](https://github.com/kulaklikkontrol/kulaklikkontrol.github.io/issues/new?template=model-report.yml). Bildiriminiz neyin çalıştığını ve neyi düzeltmemiz gerektiğini gösterir.

## İndirin

- **Mac App Store:** [ücretsiz indirin](https://apps.apple.com/app/id6833635897). macOS 14 ya da sonrası gerekir.
- **TestFlight:** yeni sürümleri erken denemek için [betaya katılın](https://testflight.apple.com/join/e7S1TqA1).

Uygulama işinize yaradıysa App Store'da bir puan ya da burada bir ⭐, başkalarının da bulmasına yardım eder.

## Kendiniz derleyin

macOS 14 ya da sonrası ve Xcode Command Line Tools yeterlidir.

```bash
git clone https://github.com/kulaklikkontrol/headphone-dial.git
cd headphone-dial
./build.sh
open "build/Headphone Dial.app"
```

Bu yolla widget'lar olmadan, korumalı alanda çalışan bir uygulama oluşur. Widget'lar için `HeadphoneControl.xcodeproj` dosyasını Xcode'da açıp kendi geliştirici ekibinizi seçin.

## Gizlilik

Headphone Dial hiçbir veri toplamaz. Hesap, analitik ve izleme yoktur. Pil ve dinleme geçmişi Mac'inizde kalır. Bluetooth yalnız kulaklığınızla konuşmak için kullanılır.

## Katkı

Hata bildirimi, çeviri ve gerçek kulaklıkta deneme en çok işe yarayan katkılardır. Nelerin gerektiği [CONTRIBUTING.md](CONTRIBUTING.md) dosyasında (İngilizce). App Store sürümüne girecek kod için yazarının kısa bir ek izni gerekir; nedeni ve metni de orada.

## Lisans ve teşekkür

Kod [GNU Genel Kamu Lisansı v3.0](LICENSE) altındadır. Kullanabilir, inceleyebilir, değiştirebilir ve paylaşabilirsiniz. Değiştirilmiş bir sürüm dağıtırsanız onun kaynak kodunu da aynı lisansla açmanız gerekir.

Headphone Dial adı, uygulama simgesi ve mağaza görselleri bu lisansa dahil değildir; değiştirilmiş bir sürüm kendi adını ve simgesini kullanmalıdır. Ayrıntılar [NOTICE.md](NOTICE.md) dosyasında.

Sony desteği, [SonyHeadphonesClient](https://github.com/mos9527/SonyHeadphonesClient) projesindeki protokol bilgilerine ve kendi WH-1000XM5 kayıtlarımıza dayanır. Diğer sürücüler başka açık kaynak yazarlarının çalışmalarından yararlanır. Hepsi [ThirdPartyNotices.txt](Resources/ThirdPartyNotices.txt) dosyasındadır.

Headphone Dial bağımsız bir projedir. Sony, Bose ya da başka bir kulaklık üreticisiyle bağlantısı yoktur; onlar tarafından onaylanmamıştır. Ürün adları sahiplerine aittir ve yalnız uygulamanın hangi cihazlarla konuştuğunu belirtmek için kullanılır.
