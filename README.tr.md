<p align="center">
  <img src="docs/images/hero.png" alt="Headphone Dial: Sony WH-1000XM5 için gürültü engelleme, ekolayzer, ses kaynağı ve pil gösteren menü çubuğu paneli" width="100%">
</p>

<h1 align="center">Mac'inizde eksik olan kulaklık uygulaması</h1>

<p align="center">
  Gürültü engelleme, ekolayzer, pil ve Mac ↔ iPhone geçişi<br>
  menü çubuğunda, tek tık uzağınızda. Ücretsiz, yerel ve açık kaynak.
</p>

<p align="center">
  <a href="https://apps.apple.com/app/id6833635897"><img src="docs/images/mac-app-store-tr.svg" alt="Mac App Store'dan indirin" height="44"></a><br>
  ya da <a href="https://github.com/kulaklikkontrol/headphone-dial/releases/latest/download/Headphone-Dial.dmg"><b>DMG dosyasını indirin</b></a>, Apple hesabı gerekmez
</p>

<p align="center">
  <a href="README.md">English</a> · <b>Türkçe</b> · <a href="https://kulaklikkontrol.github.io/">Web sitesi</a> · <a href="https://testflight.apple.com/join/e7S1TqA1">Betaya katılın</a>
</p>

<p align="center">
  <img src="docs/images/before-after.gif" alt="Önce ve sonra: sesi Mac’e geri almak Bluetooth menülerinde yaklaşık 20 saniye, Headphone Dial’da tek tık. Sol taraf temsilidir." width="800">
</p>

<p align="center">
  ⭐ <b>Headphone Dial işine yarıyorsa bu repoya yıldız ver. Diğer Mac kullanıcıları onu böyle buluyor.</b>
</p>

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

## Güvenmeniz için yapıldı

- **Verileriniz Mac'inizde kalır.** Uygulamanın internet izni yoktur, macOS onu çevrimdışı tutar. Hesap, analitik ve reklam da yoktur.
- **Gizli hiçbir şey yok.** Kaynak kodun tamamı burada ve üçüncü taraf paket kullanılmıyor.
- **Yayımlanmadan önce test edilir.** 1.8 sürümü 671 otomatik testi geçti ve gerçek bir WH-1000XM5 ile denendi.
- **Gerçek bir Mac uygulamasıdır.** SwiftUI ile yazıldı ve Apple'ın korumalı alanında çalışır.

## Kulaklığınızla çalışır

Headphone Dial, geliştirirken kullandığımız ve test ettiğimiz **Sony WH-1000XM5** üzerine kuruldu. Diğer modellerin desteği yayımlanmış protokol çalışmalarına dayanıyor, onları henüz kendimiz denemedik.

| Kulaklık | Mac'ten neleri yönetirsiniz? |
|---|---|
| **Sony WH-1000XM5** | Gürültü modu, EQ, Konuşarak Sohbet, cihazlar, tuşlar ve pil |
| **18 Sony modeli daha**<br>WH-1000XM4, WH-1000XM6, WF-1000XM5, LinkBuds ve diğerleri | Kulaklığınızın yanıt verdiği ayarlar |
| **Bose** QuietComfort, QC Ultra, 700, QC35<br>**Sennheiser** MOMENTUM 4<br>**JBL** LIVE 770NC, Tune 770NC, Tune 670NC<br>**CMF** Buds Pro 2 · **REDMI** Buds 8 Pro<br>**QCY** MeloBuds Pro · **realme** Buds Air7 Pro | Gürültü modu, bazı modellerde EQ ve pil |
| **Technics** EAH-AZ100<br>**Samsung** Galaxy Buds, Buds+, Buds Live, Buds Pro | Pil durumu, Technics'te ayrıca o anki gürültü modu |
| **Diğer tüm Bluetooth kulaklıklar** | Bağlanma, sesi Mac'e alma, ses düzeyi, macOS bildiriyorsa pil |

Sony desteği baştan açıktır. Diğer markaları Ayarlar → Markalar bölümünden açarsınız. [Tam liste](docs/multibrand/support-list.md) 430 modelde sizi neyin beklediğini gösterir.

**Bunlardan biri sizde var mı?** [Nasıl çalıştığını yazın](https://github.com/kulaklikkontrol/kulaklikkontrol.github.io/issues/new?template=model-report.yml), gönül rahatlığıyla önereceğimiz sıradaki model sizinki olsun.

## İndirin

- **Mac App Store:** [ücretsiz indirin](https://apps.apple.com/app/id6833635897). Güncellemeler kendiliğinden gelir.
- **DMG:** [Headphone-Dial.dmg dosyasını indirin](https://github.com/kulaklikkontrol/headphone-dial/releases/latest/download/Headphone-Dial.dmg), açıp uygulamayı Applications klasörüne sürükleyin. İmzalıdır, Apple'ın güvenlik denetiminden geçmiştir, Apple çipli ve Intel Mac'lerde çalışır. Uygulama çevrimdışı kaldığı için güncellemeye bakamaz: yeni sürümler [sürümler sayfasında](https://github.com/kulaklikkontrol/headphone-dial/releases) çıkar, Watch → Custom → Releases seçerseniz GitHub size haber verir.
- **Homebrew:** `brew install --cask kulaklikkontrol/tap/headphone-dial` aynı imzalı DMG'yi kurar.
- **TestFlight:** [betaya katılın](https://testflight.apple.com/join/e7S1TqA1), yeni sürümler önce size gelsin.

Hepsi için macOS 14 ya da sonrası gerekir, birini kurmanız yeterlidir.

Headphone Dial, **Kulaklık Kontrol** uygulamasının yeni adıdır. Bu depodaki 1.8 sürümü App Store'a gelene kadar orada eski ad ve 1.7 sürümü görünür.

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

Headphone Dial hiçbir veri toplamaz. Pil ve dinleme geçmişi Mac'inizde kalır, Bluetooth yalnız kulaklığınızla konuşmak için kullanılır.

## Katkı

Hata bildirimi, çeviri ve gerçek kulaklıkta deneme en çok işe yarayan katkılardır. Nelerin gerektiği [CONTRIBUTING.md](CONTRIBUTING.md) dosyasında (İngilizce). App Store sürümüne girecek kod için yazarının kısa bir ek izni gerekir; nedeni ve metni de orada.

## Lisans ve teşekkür

Kod [GNU Genel Kamu Lisansı v3.0](LICENSE) altındadır. Kullanabilir, inceleyebilir, değiştirebilir ve paylaşabilirsiniz. Değiştirilmiş bir sürüm dağıtırsanız onun kaynak kodunu da aynı lisansla açmanız gerekir.

Headphone Dial adı, uygulama simgesi ve mağaza görselleri bu lisansa dahil değildir; değiştirilmiş bir sürüm kendi adını ve simgesini kullanmalıdır. Ayrıntılar [NOTICE.md](NOTICE.md) dosyasında.

Sony desteği, [SonyHeadphonesClient](https://github.com/mos9527/SonyHeadphonesClient) projesindeki protokol bilgilerine ve kendi WH-1000XM5 kayıtlarımıza dayanır. Diğer sürücüler başka açık kaynak yazarlarının çalışmalarından yararlanır. Hepsi [ThirdPartyNotices.txt](Resources/ThirdPartyNotices.txt) dosyasındadır.

Headphone Dial bağımsız bir projedir. Sony, Bose ya da başka bir kulaklık üreticisiyle bağlantısı yoktur; onlar tarafından onaylanmamıştır. Ürün adları sahiplerine aittir ve yalnız uygulamanın hangi cihazlarla konuştuğunu belirtmek için kullanılır.
