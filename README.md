<p align="center">
  <img src="docs/images/hero.png" alt="Headphone Dial: a menu bar panel with noise canceling, equalizer, sound source and battery for Sony WH-1000XM5 headphones" width="100%">
</p>

<h1 align="center">The headphone app your Mac was missing</h1>

<p align="center">
  Noise canceling, equalizer, battery and Mac ↔ iPhone switching,<br>
  one click away in the menu bar. Free, native and open source.
</p>

<p align="center">
  <a href="https://apps.apple.com/app/id6833635897"><img src="docs/images/mac-app-store-en.svg" alt="Download on the Mac App Store" height="44"></a><br>
  or <a href="https://github.com/kulaklikkontrol/headphone-dial/releases/latest/download/Headphone-Dial.dmg"><b>download the DMG</b></a>, no Apple account needed
</p>

<p align="center">
  <b>English</b> · <a href="README.tr.md">Türkçe</a> · <a href="https://kulaklikkontrol.github.io/">Website</a> · <a href="https://testflight.apple.com/join/e7S1TqA1">Join the beta</a>
</p>

<p align="center">
  <img src="docs/images/before-after.gif" alt="Before and after: bringing the sound back to the Mac takes about 20 seconds in Bluetooth menus and one click in Headphone Dial. The left side is an illustration." width="800">
</p>

<p align="center">
  ⭐ <b>If Headphone Dial is useful to you, please star this repo. It is how other Mac users find it.</b>
</p>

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

You also get battery history, low battery alerts, light and dark appearance, and eight languages: English, Turkish, German, French, Spanish, Italian, Japanese and Simplified Chinese. No headphones nearby? Demo mode shows you around.

## Made to be trusted

- **Your data stays on your Mac.** The app has no permission to use the internet, so macOS keeps it offline. There is no account, no analytics and no ads.
- **Nothing is hidden.** The full source code is here, and it uses no third-party packages.
- **It is tested before it ships.** Version 1.8 passed 671 automated tests and a trial on a real WH-1000XM5.
- **It feels at home on a Mac.** It is written in SwiftUI and runs in Apple's app sandbox.

## Works with your headphones

Headphone Dial is built around the **Sony WH-1000XM5**, the model we develop and test on. Support for the other models follows published protocol work, and we have not tried those ourselves yet.

| Headphones | What you control from your Mac |
|---|---|
| **Sony WH-1000XM5** | Noise mode, EQ, Speak-to-Chat, devices, buttons and battery |
| **18 more Sony models**<br>WH-1000XM4, WH-1000XM6, WF-1000XM5, LinkBuds and others | The settings your headphones answer to |
| **Bose** QuietComfort, QC Ultra, 700, QC35<br>**Sennheiser** MOMENTUM 4<br>**JBL** LIVE 770NC, Tune 770NC, Tune 670NC<br>**CMF** Buds Pro 2 · **REDMI** Buds 8 Pro<br>**QCY** MeloBuds Pro · **realme** Buds Air7 Pro | Noise mode and, on some models, EQ and battery |
| **Technics** EAH-AZ100<br>**Samsung** Galaxy Buds, Buds+, Buds Live, Buds Pro | Battery at a glance, plus the current noise mode on Technics |
| **Any other Bluetooth headphones** | Connect, move sound to the Mac, volume, and battery if macOS reports it |

Sony support is on from the start. You turn on the other brands in Settings → Brands. The [full list](docs/multibrand/support-list.md) shows what to expect from 430 models (in Turkish).

**Have one of these?** [Tell us how it works](https://github.com/kulaklikkontrol/kulaklikkontrol.github.io/issues/new?template=model-report.yml) and help your model become the next one we can vouch for.

## Get it

- **Mac App Store:** [download it for free](https://apps.apple.com/app/id6833635897). Updates arrive by themselves.
- **DMG:** [download Headphone-Dial.dmg](https://github.com/kulaklikkontrol/headphone-dial/releases/latest/download/Headphone-Dial.dmg), open it and drag the app to Applications. It is signed, notarized by Apple, and runs on Apple silicon and Intel. The app stays offline, so it can't look for updates: new versions are on the [releases page](https://github.com/kulaklikkontrol/headphone-dial/releases), and Watch → Custom → Releases sends you a note.
- **Homebrew:** `brew install --cask kulaklikkontrol/tap/headphone-dial` installs the same signed DMG.
- **TestFlight:** [join the beta](https://testflight.apple.com/join/e7S1TqA1) and get new versions first.

All of them need macOS 14 or later, and you only need one.

Headphone Dial is the new name of **Headphone Control**. The App Store shows the old name and version 1.7 until version 1.8, the code in this repository, arrives there.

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
| `tools` | Scripts that build the model catalog, the translations and the DMG |

## Privacy

Headphone Dial collects nothing. Battery and listening history stay on your Mac, and Bluetooth is used only to talk to your headphones.

## Contributing

Bug reports, translations and tests on real headphones all help. [CONTRIBUTING.md](CONTRIBUTING.md) says what to include. Code that goes into the App Store version needs a short extra permission from its author, which is explained there.

## Credits and license

The code is under the [GNU General Public License v3.0](LICENSE). You can use, study, change and share it. If you distribute a changed version, its source code has to be open under the same license.

The name Headphone Dial, the app icon and the store pictures are not covered by it, so a changed version needs its own name and icon. [NOTICE.md](NOTICE.md) has the details.

The Sony support builds on protocol facts from [SonyHeadphonesClient](https://github.com/mos9527/SonyHeadphonesClient) and on recordings of our own WH-1000XM5. The other adapters rely on the work of other open source authors. All of them are listed in [ThirdPartyNotices.txt](Resources/ThirdPartyNotices.txt).

Headphone Dial is an independent project. It is not affiliated with, endorsed by or supported by Sony, Bose or any other headphone maker. Product names belong to their owners and are used only to say which devices the app talks to.
