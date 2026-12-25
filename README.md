<p align="center">
  <img src="docs/images/hero.png" alt="Headphone Dial: a menu bar panel with noise canceling, equalizer, sound source and battery for Sony WH-1000XM5 headphones" width="100%">
</p>

<p align="center">
  <a href="https://apps.apple.com/app/id6833635897"><img src="docs/images/mac-app-store-en.svg" alt="Download on the Mac App Store" height="44"></a>
</p>

<p align="center">
  <b>English</b> · <a href="README.tr.md">Türkçe</a> · <a href="https://kulaklikkontrol.github.io/">Website</a>
</p>

Your headphones have an app on your phone, but not on your Mac. Headphone Dial puts noise canceling, the equalizer, battery and the Mac ↔ iPhone switch one click away in the menu bar. It is a native SwiftUI app, free, with no ads and no account.

> [!NOTE]
> Headphone Dial is the new name of **Headphone Control** (Kulaklık Kontrol). The App Store still has version 1.7 under the old name. The code here is version 1.8.

## What it does

<table>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/images/modes.png" alt="Noise Canceling, Ambient Sound and Off buttons, with profiles and sound switching below"><br>
      <b>Change the noise mode in one click.</b><br>
      Noise Canceling, Ambient Sound or Off. Save your favorite combinations as profiles, and let a rule apply them when a call starts or an app opens.
    </td>
    <td width="50%" valign="top">
      <img src="docs/images/eq.png" alt="Equalizer with Clear Bass and five bands"><br>
      <b>Tune the sound.</b><br>
      Use the presets your headphones report, or build your own with Clear Bass and five bands.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/images/devices.png" alt="Paired devices list with a Play here button"><br>
      <b>Move sound between Mac and iPhone.</b><br>
      See which device is playing and take the sound over. If you like, the headphones can switch to the Mac when Mac audio starts.
    </td>
    <td width="50%" valign="top">
      <img src="docs/images/keys.png" alt="Keyboard shortcut settings"><br>
      <b>Keep your hands on the keyboard.</b><br>
      Shortcuts for modes, presets, profiles and sound switching. Widgets, Siri and the Shortcuts app work too.
    </td>
  </tr>
</table>

There is also a battery history, low battery alerts, light and dark appearance, and eight languages: English, Turkish, German, French, Spanish, Italian, Japanese and Simplified Chinese. No headphones nearby? Demo mode shows you around.

## Does it work with my headphones?

Only one model has been tested on real hardware by this project: the **Sony WH-1000XM5**. Everything else is experimental, and reports are very welcome.

The code here is 1.8 (46), and we tried that build on it: connecting, noise mode, equalizer and widgets work. One part has only been checked by automated tests. When macOS refuses the control channel, "Connect" now renews the Bluetooth connection, but macOS did not refuse it while we tried the build.

| Headphones | Status | From your Mac |
|---|---|---|
| Sony WH-1000XM5 | ✅ Tested | Noise mode, EQ, Speak-to-Chat, devices, buttons, battery |
| 18 other Sony models, such as WH-1000XM4, WH-1000XM6, WF-1000XM5 and LinkBuds | 🧪 Experimental | The settings the headphones answer to |
| Bose (QuietComfort, QC Ultra, 700, QC35), Sennheiser MOMENTUM 4, JBL LIVE 770NC / Tune 770NC / Tune 670NC, CMF Buds Pro 2, REDMI Buds 8 Pro, QCY MeloBuds Pro, realme Buds Air7 Pro | 🧪 Experimental, off by default | Noise mode and, on some models, EQ and battery |
| Technics EAH-AZ100, older Samsung Galaxy Buds | 🧪 Experimental, off by default | Read only |
| Any other Bluetooth headphones | 🧪 Experimental | Connect, move sound to the Mac, volume, and battery if macOS reports it |

The [full list](docs/multibrand/support-list.md) covers 430 models from 55 brands (in Turkish).

**Tried it on another model?** [Tell us how it went](https://github.com/kulaklikkontrol/kulaklikkontrol.github.io/issues/new?template=model-report.yml). Your report shows us what works and what to fix next.

## Get it

- **Mac App Store:** [download it for free](https://apps.apple.com/app/id6833635897). Needs macOS 14 or later.
- **TestFlight:** [join the beta](https://testflight.apple.com/join/e7S1TqA1) to try new versions early.

If the app is useful to you, a rating on the App Store or a ⭐ here helps other people find it.

## Build it yourself

You need a Mac with macOS 14 or later and the Xcode Command Line Tools.

```bash
git clone https://github.com/kulaklikkontrol/headphone-dial.git
cd headphone-dial
./build.sh
open "build/Headphone Dial.app"
```

This makes a sandboxed app without the widgets. For widgets, open `HeadphoneControl.xcodeproj` in Xcode and choose your own developer team. The Xcode project is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen).

| Folder | What is in it |
|---|---|
| `Sources` | The app: Bluetooth connection, one adapter per brand, SwiftUI views |
| `Widgets`, `Shared` | Desktop widgets, Control Center controls and the state they share with the app |
| `Tests` | Unit tests. They use recorded and hand-written packets, so no headphones are needed |
| `docs/protocols` | Protocol notes for each brand, with sources (in Turkish) |
| `tools` | Scripts that build the model catalog and the translations |

## Privacy

Headphone Dial collects nothing. There is no account, no analytics and no tracking. Battery and listening history stay on your Mac. Bluetooth is used only to talk to your headphones.

## Contributing

Bug reports, translations and tests on real headphones all help. [CONTRIBUTING.md](CONTRIBUTING.md) says what to include. Code that goes into the App Store version needs a short extra permission from its author, which is explained there.

## Credits and license

The code is under the [GNU General Public License v3.0](LICENSE). You can use, study, change and share it. If you distribute a changed version, its source code has to be open under the same license.

The name Headphone Dial, the app icon and the store pictures are not covered by it, so a changed version needs its own name and icon. [NOTICE.md](NOTICE.md) has the details.

The Sony support builds on protocol facts from [SonyHeadphonesClient](https://github.com/mos9527/SonyHeadphonesClient) and on recordings of our own WH-1000XM5. The other adapters rely on the work of other open source authors. All of them are listed in [ThirdPartyNotices.txt](Resources/ThirdPartyNotices.txt).

Headphone Dial is an independent project. It is not affiliated with, endorsed by or supported by Sony, Bose or any other headphone maker. Product names belong to their owners and are used only to say which devices the app talks to.
