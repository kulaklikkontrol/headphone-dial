# Contributing

Bug reports, translations and tests on real headphones all help.

- **Tried the app on your headphones?** [Tell us how it went](https://github.com/kulaklikkontrol/kulaklikkontrol.github.io/issues/new?template=model-report.yml). Your model, its firmware and what worked are enough.
- **Found a bug?** Open an issue. A report from Settings → Diagnostics masks names and Bluetooth addresses, but please read it before you post it.
- **Changing code?** Run the tests (`HeadphoneControl` scheme in Xcode). They need no headphones.

## Protocol information

For a new brand or model, write where the information comes from and its license. Your own recordings are best.

Please don't send code or tables copied from other GPL projects or from manufacturers' apps. The app is also on the App Store, and we can't give the permissions that would need on someone else's behalf.

## License of your contribution

The code is under [GPL-3.0](LICENSE). Apple's App Store terms don't fit the GPL, so the App Store version needs a separate permission from everyone whose code is in it. Please put this sentence in your pull request:

> I wrote this contribution myself. I license it under GPL-3.0, and I also allow the owner of Headphone Dial (gbpusddom6ci) to distribute it as part of the app on Apple's App Store and TestFlight under Apple's terms.

You keep the copyright. Without this sentence we can't merge the change, because it could not go into the App Store version.
