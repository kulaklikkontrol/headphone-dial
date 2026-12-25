# Marka kataloğunun kaynakları

Katalogdaki model bilgileri (pil süresi, kodek, tuşlar) üreticilerin resmî sayfalarından alınır. Kontrol protokollerinin kaynakları [docs/protocols](../protocols) altındadır.

<!-- BEGIN brand-catalog (tools/build_brands.py) -->

## Marka kataloğu — kaynaklar

Üretici: `tools/build_brands.py` → `Sources/BrandData.generated.swift`. Ham araştırma: `docs/multibrand/brands-data/*.json`. Yalnız resmî ürün sayfası, kılavuz, uygulama mağazası ve Bluetooth SIG şirket listesi (sınıf A). Türkçe terim resmî Türkçe kaynakta yoksa "çeviri" olarak işaretli. Kendi gözlemimiz: `_overrides.json`.

### Sony

Kimlik: BT şirket 0x012D · USB 0x054C · ad işaretleri `sony`, `wh 1000xm`, `wf 1000xm`, `linkbuds`, `wh ch720n`, `ult wear` · resmî TR terim: 3 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://helpguide.sony.net/mdr/hpc/v1/en/print.pdf
- https://helpguide.sony.net/mdr/wh1000xm5/v1/en/print.pdf
- https://helpguide.sony.net/mdr/wh1000xm5/v1/tr/print.pdf
- https://developers.google.com/nearby/fast-pair
- https://support.google.com/android/answer/9417604
- **Sony WH-1000XM2**: https://helpguide.sony.net/mdr/wh1000xm2/v1/en/index.html · https://helpguide.sony.net/mdr/wh1000xm2/v1/en/contents/TP0001513209.html
- **Sony WH-1000XM3**: https://helpguide.sony.net/mdr/wh1000xm3/v1/en/print.pdf
- **WH-1000XM4**: https://helpguide.sony.net/mdr/wh1000xm4/v1/en/print.pdf · https://helpguide.sony.net/mdr/wh1000xm4/v1/en/index.html
- **WH-1000XM5**: https://helpguide.sony.net/mdr/wh1000xm5/v1/en/print.pdf · https://helpguide.sony.net/mdr/wh1000xm5/v1/en/index.html · https://helpguide.sony.net/mdr/wh1000xm5/v1/tr/print.pdf
- **WH-1000XM6**: https://helpguide.sony.net/mdr/2984/v1/en/print.pdf · https://helpguide.sony.net/mdr/2984/v1/en/index.html · https://support.google.com/android/answer/9417604
- **Sony WF-1000XM3**: https://helpguide.sony.net/mdr/wf1000xm3/v1/en/print.pdf
- **WF-1000XM4**: https://helpguide.sony.net/mdr/wf1000xm4/v1/en/print.pdf · https://helpguide.sony.net/mdr/wf1000xm4/v1/en/index.html
- **WF-1000XM5**: https://helpguide.sony.net/mdr/2963/v1/en/print.pdf · https://helpguide.sony.net/mdr/2963/v1/en/index.html · https://helpguide.sony.net/mdr/2963/v1/tr/print.pdf · https://support.google.com/android/answer/9417604
- **WF-1000XM6**: https://helpguide.sony.net/mdr/2985/v1/en/print.pdf · https://helpguide.sony.net/mdr/2985/v1/en/index.html · https://support.google.com/android/answer/9417604
- **LinkBuds S**: https://helpguide.sony.net/mdr/linkbudss/v1/en/print.pdf · https://helpguide.sony.net/mdr/linkbudss/v1/en/index.html · https://helpguide.sony.net/mdr/linkbudss/v1/tr/print.pdf · https://support.google.com/android/answer/9417604
- **LinkBuds Fit**: https://helpguide.sony.net/mdr/2975/v1/en/print.pdf · https://helpguide.sony.net/mdr/2975/v1/en/index.html · https://support.google.com/android/answer/9417604
- **LinkBuds Open**: https://helpguide.sony.net/mdr/2964/v1/en/print.pdf · https://helpguide.sony.net/mdr/2964/v1/en/index.html · https://support.google.com/android/answer/9417604
- **Sony LinkBuds Clip**: https://helpguide.sony.net/mdr/2999/v1/en/print.pdf · https://www.sony.co.uk/headphones/gallery
- **WH-CH720N**: https://helpguide.sony.net/mdr/2966/v1/en/print.pdf · https://helpguide.sony.net/mdr/2966/v1/en/index.html · https://helpguide.sony.net/mdr/2966/v1/tr/print.pdf
- **Sony WH-XB910N**: https://helpguide.sony.net/mdr/whxb910n/v1/en/print.pdf
- **Sony WF-C510**: https://helpguide.sony.net/mdr/2982/v1/en/print.pdf
- **Sony WF-C700N**: https://helpguide.sony.net/mdr/2968/v1/en/print.pdf · https://helpguide.sony.net/mdr/2968/v1/tr/contents/TP1000784540.html · https://helpguide.sony.net/mdr/2968/v1/tr/contents/TP1000785223.html · https://helpguide.sony.net/mdr/2968/v1/tr/contents/TP1001273509.html · https://www.sony.co.uk/headphones/products/wf-c700n/spec
- **Sony WF-C710N**: https://helpguide.sony.net/mdr/2986/v1/en/print.pdf · https://www.sony.co.uk/headphones/products/wf-c710n/spec · https://www.sony.co.uk/headphones/products/wf-c710n?sku=wfc710np.ce7
- **ULT WEAR**: https://helpguide.sony.net/mdr/2981/v1/en/print.pdf · https://helpguide.sony.net/mdr/2981/v1/en/index.html

### Apple

Kimlik: BT şirket 0x004C · USB — · ad işaretleri `airpods` · resmî TR terim: 3 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://support.apple.com/en-us/guide/airpods/dev9812f5cc3/web
- https://support.apple.com/tr-tr/guide/airpods/dev9812f5cc3/web
- https://support.apple.com/en-us/108786
- https://support.apple.com/tr-tr/108786
- https://support.apple.com/en-us/104983
- https://support.apple.com/tr-tr/104983
- https://support.apple.com/en-us/104988
- https://support.apple.com/tr-tr/104988
- https://support.apple.com/en-us/guide/airpods/dev57e5b7e58/web
- https://support.apple.com/en-us/guide/airpods/dev3e3e8821d/web
- https://support.apple.com/en-us/guide/airpods/dev9f2bcc0ad/web
- https://support.apple.com/en-us/109525
- https://www.apple.com/airpods/compare/
- **AirPods 4**: https://support.apple.com/en-us/121203 · https://support.apple.com/en-us/109525 · https://support.apple.com/en-us/108786 · https://support.apple.com/tr-tr/108786 · https://support.apple.com/en-us/guide/airpods/dev57e5b7e58/web
- **AirPods 4 with Active Noise Cancellation**: https://support.apple.com/en-us/121204 · https://support.apple.com/en-us/109525 · https://support.apple.com/en-us/guide/airpods/dev9812f5cc3/web · https://support.apple.com/tr-tr/guide/airpods/dev9812f5cc3/web · https://support.apple.com/en-us/108786 · https://support.apple.com/tr-tr/108786 · https://support.apple.com/en-us/guide/airpods/dev57e5b7e58/web
- **AirPods 5**: https://www.apple.com/airpods-5/specs/ · https://www.apple.com/newsroom/2026/09/apple-introduces-airpods-5-with-best-in-class-open-ear-active-noise-cancellation/ · https://support.apple.com/en-us/109525 · https://support.apple.com/en-us/guide/airpods/dev9812f5cc3/web · https://support.apple.com/tr-tr/guide/airpods/dev9812f5cc3/web · https://support.apple.com/en-us/108786 · https://support.apple.com/tr-tr/108786 · https://support.apple.com/en-us/guide/airpods/dev57e5b7e58/web
- **AirPods 5 with Wireless Charging Case**: https://www.apple.com/airpods-5/specs/ · https://support.apple.com/en-us/109525 · https://support.apple.com/en-us/guide/airpods/dev9812f5cc3/web · https://support.apple.com/tr-tr/guide/airpods/dev9812f5cc3/web · https://support.apple.com/en-us/108786 · https://support.apple.com/tr-tr/108786 · https://support.apple.com/en-us/guide/airpods/dev57e5b7e58/web
- **AirPods Pro 2 (Lightning or USB-C MagSafe Charging Case)**: https://support.apple.com/en-us/111851 · https://support.apple.com/en-us/111834 · https://support.apple.com/en-us/109525 · https://support.apple.com/en-us/guide/airpods/dev9812f5cc3/web · https://support.apple.com/tr-tr/guide/airpods/dev9812f5cc3/web · https://support.apple.com/en-us/guide/airpods/dev9f2bcc0ad/web · https://support.apple.com/en-us/108786 · https://support.apple.com/tr-tr/108786 · https://support.apple.com/en-us/guide/airpods/dev57e5b7e58/web
- **AirPods Pro 3**: https://support.apple.com/en-us/125135 · https://www.apple.com/airpods-pro/specs/ · https://support.apple.com/en-us/109525 · https://support.apple.com/en-us/guide/airpods/dev9812f5cc3/web · https://support.apple.com/tr-tr/guide/airpods/dev9812f5cc3/web · https://support.apple.com/en-us/guide/airpods/dev9f2bcc0ad/web · https://support.apple.com/en-us/108786 · https://support.apple.com/tr-tr/108786 · https://support.apple.com/en-us/guide/airpods/dev57e5b7e58/web
- **AirPods Max (Lightning 2020 / USB-C 2024)**: https://support.apple.com/en-us/121205 · https://support.apple.com/en-us/109525 · https://support.apple.com/en-us/guide/airpods/dev9812f5cc3/web · https://support.apple.com/tr-tr/guide/airpods/dev9812f5cc3/web · https://support.apple.com/en-us/104983 · https://support.apple.com/tr-tr/104983 · https://support.apple.com/en-us/guide/airpods/dev3e3e8821d/web
- **AirPods Max 2**: https://www.apple.com/airpods-max/specs/ · https://www.apple.com/newsroom/2026/03/apple-introduces-airpods-max-2-powered-by-h2/ · https://support.apple.com/en-us/109525 · https://support.apple.com/en-us/guide/airpods/dev9812f5cc3/web · https://support.apple.com/tr-tr/guide/airpods/dev9812f5cc3/web · https://support.apple.com/en-us/104983 · https://support.apple.com/tr-tr/104983 · https://support.apple.com/en-us/guide/airpods/dev3e3e8821d/web
- **AirPods 2**: https://support.apple.com/en-us/111856
- **AirPods 3**: https://support.apple.com/en-us/111863
- **AirPods Pro (1st generation)**: https://support.apple.com/en-us/111861

### Beats

Kimlik: BT şirket 0x00CC, 0x004C · USB — · ad işaretleri `beats`, `powerbeats` · resmî TR terim: 2 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://support.apple.com/guide/beats/dev1695611e8/web
- https://support.apple.com/guide/beats/switch-between-listening-modes-dev273c5ef5f/26/web/26
- https://support.apple.com/tr-tr/guide/beats/switch-between-listening-modes-dev273c5ef5f/26/web/26
- https://support.apple.com/guide/beats/pair-beats-dev46c519179/26/web/26
- https://support.apple.com/tr-tr/guide/beats/pair-beats-dev46c519179/26/web/26
- https://support.apple.com/guide/beats/aside/dev77a53661e/26/web/26
- https://support.apple.com/guide/beats/aside/dev48cd72543/26/web/26
- https://support.apple.com/tr-tr/guide/beats/turn-automatic-ear-detection-on-or-off-dev82c456e13/26/web/26
- https://beatsbydre.com/mobile-apps
- https://developers.google.com/nearby/fast-pair
- https://support.apple.com/guide/beats/switch-beats-between-apple-devices-devee8a2c156/web
- **Beats Studio Pro**: https://www.beatsbydre.com/headphones/studio-pro-wireless · https://support.apple.com/guide/beats/use-beatsstudiopro-dev9148780ba/26/web/26 · https://support.apple.com/tr-tr/guide/beats/use-beatsstudiopro-dev9148780ba/26/web/26 · https://support.apple.com/guide/beats/devc8a939c17/web · https://support.apple.com/guide/beats/aside/dev77a53661e/26/web/26 · https://support.apple.com/guide/beats/aside/dev48cd72543/26/web/26 · https://support.apple.com/guide/beats/dev1695611e8/web
- **Beats Solo 4**: https://www.beatsbydre.com/headphones/solo4-wireless · https://support.apple.com/guide/beats/use-beatssolo4-dev484e78f99/26/web/26 · https://support.apple.com/guide/beats/pair-beats-dev46c519179/26/web/26 · https://support.apple.com/guide/beats/devc8a939c17/web · https://support.apple.com/guide/beats/aside/dev77a53661e/26/web/26
- **Beats Solo Buds**: https://www.beatsbydre.com/earbuds/solo-buds · https://support.apple.com/guide/beats/use-beatssolobuds-dev9529a95f9/26/web/26 · https://support.apple.com/guide/beats/pair-beats-dev46c519179/26/web/26 · https://support.apple.com/tr-tr/guide/beats/pair-beats-dev46c519179/26/web/26 · https://support.apple.com/guide/beats/devc8a939c17/web · https://support.apple.com/guide/beats/aside/dev77a53661e/26/web/26
- **Beats Studio Buds +**: https://www.beatsbydre.com/earbuds/studio-buds-plus-wireless-noise-cancelling · https://support.apple.com/guide/beats/use-beats-studiobuds-dev9b90b5e73/26/web/26 · https://support.apple.com/guide/beats/pair-beats-dev46c519179/26/web/26 · https://support.apple.com/guide/beats/devc8a939c17/web · https://support.apple.com/guide/beats/aside/dev77a53661e/26/web/26 · https://support.apple.com/guide/beats/aside/dev48cd72543/26/web/26
- **Powerbeats Pro 2**: https://www.beatsbydre.com/earbuds/powerbeats-pro-2 · https://support.apple.com/guide/beats/use-powerbeatspro2-dev1b2a821db/26/web/26 · https://support.apple.com/tr-tr/guide/beats/use-powerbeatspro2-dev1b2a821db/26/web/26 · https://support.apple.com/guide/beats/pair-beats-dev46c519179/26/web/26 · https://support.apple.com/guide/beats/devc8a939c17/web · https://support.apple.com/guide/beats/aside/dev48cd72543/26/web/26 · https://support.apple.com/guide/beats/aside/dev77a53661e/26/web/26
- **Beats Fit Pro**: https://www.beatsbydre.com/earbuds/beats-fit-pro · https://support.apple.com/guide/beats/use-beatsfitpro-or-powerbeatsfit-dev6f7b5266d/26/web/26 · https://support.apple.com/guide/beats/pair-beats-dev46c519179/26/web/26 · https://support.apple.com/guide/beats/devc8a939c17/web · https://support.apple.com/guide/beats/aside/dev48cd72543/26/web/26 · https://support.apple.com/guide/beats/aside/dev77a53661e/26/web/26
- **Powerbeats Fit**: https://www.beatsbydre.com/earbuds/powerbeats-fit · https://support.apple.com/guide/beats/use-beatsfitpro-or-powerbeatsfit-dev6f7b5266d/web · https://support.apple.com/guide/beats/about-charging-and-playback-time-devc8a939c17/web · https://support.apple.com/guide/beats/switch-beats-between-apple-devices-devee8a2c156/web · https://support.apple.com/guide/beats/pair-beats-dev46c519179/web
- **Beats 360**: https://support.apple.com/guide/beats/use-beats-360-ew8rpn8weury/web · https://support.apple.com/guide/beats/about-charging-and-playback-time-devc8a939c17/web · https://support.apple.com/guide/beats/switch-beats-between-apple-devices-devee8a2c156/web · https://support.apple.com/guide/beats/pair-beats-dev46c519179/web
- **Beats Studio3 Wireless**: https://www.beatsbydre.com/support/headphones/studio-wireless · https://www.beatsbydre.com/content/dam/beats-support/apac/studio3-wireless-quick-start-guide-apac.pdf · https://www.beatsbydre.com/headphones/studio3-wireless
- **Beats Solo3 Wireless**: https://support.apple.com/en-us/102326
- **Beats Solo Pro**: https://www.beatsbydre.com/support/headphones/solo-pro · https://www.apple.com/ie/shop/product/MRJ82ZM/A/beats-solo-pro-wireless-noise-cancelling-headphones-grey
- **Beats Studio Buds**: https://www.beatsbydre.com/support/earbuds/studio-buds
- **Powerbeats Pro**: https://www.beatsbydre.com/support/earbuds/powerbeats-pro · https://support.apple.com/en-ca/102258
- **Beats Flex**: https://www.beatsbydre.com/au/earbuds/beats-flex · https://support.apple.com/guide/beats/which-beats-do-i-have-dev1695611e8/web

### Bose

Kimlik: BT şirket 0x009E · USB — · ad işaretleri `bose`, `quietcomfort`, `qc ultra`, `qcii earbuds` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.bose.com/pressroom/bose-announces-new-quietcomfort-ultra-headphones-and-earbuds
- https://assets.bosecreative.com/m/25e14a61f0feef02/original/897194_OG_QCUH2-HEADPHONEARN_EN.pdf
- https://developers.google.com/nearby/fast-pair
- **QuietComfort Ultra Headphones (2nd Gen)**: https://www.bose.com/p/headphones/bose-quietcomfort-ultra-headphones-2nd-gen/QCUH2-HEADPHONEARN.html · https://assets.bosecreative.com/m/25e14a61f0feef02/original/897194_OG_QCUH2-HEADPHONEARN_EN.pdf · https://www.bose.com/pressroom/bose-unveils-the-next-generation-of-the-quietcomfort-ultra-headphones
- **QuietComfort Ultra Headphones**: https://www.bose.com/p/headphones/bose-quietcomfort-ultra-headphones/QCUH-HEADPHONEARN.html · https://assets.bosecreative.com/m/8f024ac3c0159c1/original/884885_OG_QCUH-HEADPHONEARN_en.pdf · https://www.bose.com/pressroom/bose-announces-new-quietcomfort-ultra-headphones-and-earbuds
- **QuietComfort Ultra Earbuds (2nd Gen)**: https://www.bose.com/p/earbuds/bose-quietcomfort-ultra-earbuds-2nd-gen/QCUE2-HEADPHONEIN.html · https://assets.bosecreative.com/m/36b7ddda21b6edfd/original/898447_OG_QCUE2-HEADPHONEIN_EN.pdf · https://www.bose.com/pressroom/bose-announces-the-quietcomfort-ultra-earbuds-2nd-gen
- **QuietComfort Ultra Earbuds**: https://www.bose.co.uk/p/earbuds/bose-quietcomfort-ultra-earbuds/QCUE-HEADPHONEIN.html · https://assets.bosecreative.com/m/51931c9822b3f4f4/original/885502_OG_QCUE-HEADPHONEIN_ml.pdf · https://www.bose.com/pressroom/bose-announces-new-quietcomfort-ultra-headphones-and-earbuds
- **QuietComfort Headphones**: https://www.bose.com/p/headphones/quietcomfort-acoustic-noise-cancelling-headphones/QC-HEADPHONEARN.html · https://assets.bosecreative.com/m/4579082941b4e207/original/885443_OG_QC-HEADPHONEARN_en.pdf · https://www.bose.com/pressroom/bose-announces-new-quietcomfort-ultra-headphones-and-earbuds
- **QuietComfort 45**: https://www.bose.com/p/headphones/bose-quietcomfort-45-headphones/QC45-HEADPHONEARN.html · https://assets.bosecreative.com/m/59a9456630858ca6/original/869288_og_quietcomfort-45_ml.pdf · https://www.bose.com/pressroom/bose-introduces-quietcomfort-45
- **Bose Noise Cancelling Headphones 700**: https://assets.bosecreative.com/m/49261efac1f18f33/original/827452_OG_NC700-HEADPHONEARN_enUS.pdf
- **QuietComfort Earbuds II**: https://assets.bosecreative.com/m/745107c24879581d/original/875097_og_bose-quietcomfort-earbuds-ii_ml.pdf · https://www.bose.com/pressroom/quietcomfort-earbuds-ii
- **QuietComfort 35 II**: https://support.bose.com/article/quietcomfort-35-ii-specifications
- **QuietComfort 35 (I)**: https://support.bose.com/article/qc35-headphonearn-charging-your-headphones---ka08c000001bujtaaa
- **QuietComfort 35 (I)**: https://support.bose.com/article/qc35-headphonearn-charging-your-headphones---ka08c000001bujtaaa
- **QuietComfort Earbuds (2020)**: https://www.bose.com/pressroom/bose-introduces-quietcomfort-earbuds-and-sport-earbuds
- **Sport Earbuds**: https://www.bose.com/pressroom/bose-introduces-quietcomfort-earbuds-and-sport-earbuds
- **Ultra Open Earbuds**: https://www.bose.com/p/earbuds/bose-ultra-open-earbuds/ULT-HEADPHONEOPN.html
- **Ultra Open Earbuds (2nd Gen)**: https://www.bose.com/p/earbuds/bose-ultra-open-earbuds-2nd-gen/ULT2-HEADPHONEOPN.html
- **QuietComfort SC Headphones**: https://www.bose.com/p/headphones/bose-quietcomfort-sc-headphones/QCSC-HEADPHONEARN.html

### Samsung

Kimlik: BT şirket 0x0075 · USB — · ad işaretleri `galaxy buds`, `samsung` · resmî TR terim: 3 · açık kontrol spesifikasyonu: yok

- https://www.bluetooth.com/specifications/assigned-numbers/ (company_identifiers.yaml: Samsung Electronics Co. Ltd. = 0x0075)
- https://www.samsung.com/us/support/answer/ANS10001319/
- https://www.samsung.com/us/support/answer/ANS10001315/
- https://www.samsung.com/us/support/answer/ANS10001322/
- https://www.samsung.com/us/support/answer/ANS10003617
- https://apps.apple.com/us/app/id1491433898
- https://downloadcenter.samsung.com/content/UM/202507/20250715141035883/SM-R530_R630_UG_MEA_Tur_Rev.1.4_250709.pdf
- **Galaxy Buds3 Pro**: https://www.samsung.com/uk/audio-sound/galaxy-buds/galaxy-buds3-pro-silver-sm-r630nzaaeua/ · https://downloadcenter.samsung.com/content/UM/202410/20241031153230962/R530_R630_UG_CA_ENG_D4.pdf · https://downloadcenter.samsung.com/content/UM/202507/20250715141035883/SM-R530_R630_UG_EU_Eng_Rev.1.4_250625.pdf · https://downloadcenter.samsung.com/content/UM/202507/20250715141035883/SM-R530_R630_UG_MEA_Tur_Rev.1.4_250709.pdf · https://www.samsung.com/tr/support/model/SM-R630NZAATUR/ · https://www.samsung.com/us/support/answer/ANS10003394/
- **Galaxy Buds3**: https://www.samsung.com/uk/audio-sound/galaxy-buds/galaxy-buds3-silver-sm-r530nzaaeua/ · https://downloadcenter.samsung.com/content/UM/202410/20241031153230962/R530_R630_UG_CA_ENG_D4.pdf · https://downloadcenter.samsung.com/content/UM/202507/20250715141035883/SM-R530_R630_UG_MEA_Tur_Rev.1.4_250709.pdf
- **Galaxy Buds3 FE**: https://www.samsung.com/uk/audio-sound/galaxy-buds/galaxy-buds3-fe-grey-sm-r420nzaaeua/ · https://news.samsung.com/global/samsung-introduces-galaxy-buds3-fe-with-iconic-design-enhanced-sound-and-galaxy-ai-integration · https://www.samsung.com/us/support/answer/ANS10003393/
- **Galaxy Buds FE**: https://www.samsung.com/ca/audio-sound/galaxy-buds/galaxy-buds-fe-graphite-sm-r400nzaaxac/ · https://downloadcenter.samsung.com/content/UM/202505/20250508153518260/SM-R400N_UM_EU_Eng_Rev.1.1_250428.pdf · https://downloadcenter.samsung.com/content/UM/202505/20250508153518260/SM-R400N_UM_MEA_Tur_Rev.1.1_250508.pdf · https://www.samsung.com/tr/support/model/SM-R400NZAATUR/ · https://news.samsung.com/global/samsung-galaxy-s23-fe-galaxy-tab-s9-fe-and-galaxy-buds-fe-bring-standout-features-to-even-more-users
- **Galaxy Buds2 Pro**: https://www.samsung.com/uk/business/audio-sound/galaxy-buds/galaxy-buds2-pro-graphite-sm-r510nzaaeua/ · https://downloadcenter.samsung.com/content/UM/202209/20220915160109332/SM-R510_UM_EU_Eng_Rev.1.0_220915.pdf · https://downloadcenter.samsung.com/content/UM/202210/20221017161540574/SM-R510_UM_MEA_Tur_Rev.1.0_220929.pdf · https://www.samsung.com/tr/support/model/SM-R510NZAATUR/ · https://www.samsung.com/at/support/mobile-devices/galaxy-buds2-pro-vs-buds2-vs-buds-pro/ · https://news.samsung.com/global/editorial-galaxy-buds2-pro-three-key-features-of-samsungs-top-of-the-line-earbuds-you-dont-want-to-miss
- **Galaxy Buds2**: https://www.samsung.com/in/audio-sound/galaxy-buds/galaxy-buds2-graphite-sm-r177nzkainu/ · https://downloadcenter.samsung.com/content/UM/202108/20210813101112196/SM-R177_UM_EU_Eng_Rev.1.0_210809.pdf · https://downloadcenter.samsung.com/content/UM/202108/20210818161700081/SM-R177_UM_MEA_Tur_Rev.1.0_210813.pdf · https://www.samsung.com/tr/support/model/SM-R177NZKATUR/ · https://www.samsung.com/at/support/mobile-devices/galaxy-buds2-pro-vs-buds2-vs-buds-pro/ · https://news.samsung.com/global/galaxy-history-%E2%91%A1-evolution-of-the-galaxy-buds-series-listening-innovation-that-eliminated-wires
- **Samsung Galaxy Buds Pro (SM-R190)**: https://org.downloadcenter.samsung.com/downloadfile/ContentsFile.aspx?CDSite=UNI_UK&OriginYN=N&ModelType=N&ModelName=SM-R190&CttFileID=8170363&CDCttType=UM&VPath=UM%2F202106%2F20210603110459508%2FSM-R190_UM_EU_Eng_Rev.1.1_210603.pdf · https://news.samsung.com/global/meet-galaxy-buds-pro-epic-sound-for-every-moment · https://www.samsung.com/uk/business/audio-sound/galaxy-buds/galaxy-buds-pro-r190-sm-r190nzkaeua/
- **Samsung Galaxy Buds Live (SM-R180)**: https://org.downloadcenter.samsung.com/downloadfile/ContentsFile.aspx?CDSite=UNI_UK&OriginYN=N&ModelType=N&ModelName=SM-R180&CttFileID=7789655&CDCttType=UM&VPath=UM%2F202008%2F20200814102929569%2FSM-R180_UM_EU_Eng_Rev.1.1_200814.pdf · https://news.samsung.com/global/galaxy-watch3-and-galaxy-buds-live-now-available · https://www.samsung.com/ie/business/audio-sound/galaxy-buds/galaxy-buds-live-r180-sm-r180nznaeua/
- **Samsung Galaxy Buds+ (SM-R175)**: https://org.downloadcenter.samsung.com/downloadfile/ContentsFile.aspx?CDSite=UNI_UK&OriginYN=N&ModelType=N&ModelName=SM-R175&CttFileID=7758877&CDCttType=UM&VPath=UM%2F202007%2F20200716144946114%2FSM-R175_UM_EU_Eng_Rev.1.2_200714.pdf · https://news.samsung.com/us/galaxy-buds-plus-unpacked2020-experience-sound-new-way/ · https://www.samsung.com/es/business/audio-sound/galaxy-buds/galaxy-buds-plus-r175-sm-r175nzwaeu2/ · https://www.samsung.com/ca/support/mobile-devices/galaxy-buds-differences/
- **Samsung Galaxy Buds (SM-R170)**: https://org.downloadcenter.samsung.com/downloadfile/ContentsFile.aspx?CDSite=UNI_PH&OriginYN=N&ModelType=N&ModelName=SM-R170&CttFileID=7703699&CDCttType=UM&VPath=UM%2F202005%2F20200512111754813%2FSM-R170_UM_EU_Eng_Rev.1.2_200508.pdf · https://news.samsung.com/global/samsung-introduces-three-new-wearables-for-balanced-and-connected-living · https://www.samsung.com/ca/support/mobile-devices/galaxy-buds-differences/
- **Galaxy Buds4 Pro**: https://www.samsung.com/us/audio-sound/galaxy-buds4-pro/ · https://www.samsung.com/in/audio-sound/galaxy-buds/galaxy-buds4-pro-black-sm-r640nzkainu/
- **Galaxy Buds4**: https://www.samsung.com/us/audio-sound/galaxy-buds4/ · https://www.samsung.com/in/audio-sound/galaxy-buds/galaxy-buds4-black-sm-r540nzkainu/
- **Galaxy Buds Core**: https://www.samsung.com/in/audio-sound/galaxy-buds/galaxy-buds-core-black-sm-r410nzkainu/

### Sennheiser

Kimlik: BT şirket 0x0494, 0x0BA3 · USB — · ad işaretleri `sennheiser`, `momentum`, `accentum`, `cx plus`, `mtw` · resmî TR terim: 3 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.usb.org/sites/default/files/vendor_ids032322.pdf_1.pdf
- https://us.sennheiser-hearing.com/products/accentum-plus
- https://cdn.shopify.com/s/files/1/0322/8962/0101/files/ACCENTUM_Plus_Manual_TR.pdf
- https://support.sennheiser-hearing.com/hc/en-us/articles/34973152956061-Will-the-ANC-Transparent-Hearing-feature-be-affected-by-windy-conditions
- https://support.sennheiser-hearing.com/hc/en-us/articles/34975159152925-Sensor-used-for-Smart-Pause
- https://us.sennheiser-hearing.com/pages/mtw4-faq
- https://support.sennheiser-hearing.com/api/v2/help_center/articles/search.json?locale=en-us&query=Fast%20Pair
- **MOMENTUM 4 Wireless**: https://support.sennheiser-hearing.com/hc/en-us/articles/37791406604189-MOMENTUM-4-Wireless-Specifications · https://support.sennheiser-hearing.com/hc/en-us/articles/34973152956061-Will-the-ANC-Transparent-Hearing-feature-be-affected-by-windy-conditions
- **MOMENTUM True Wireless 4**: https://support.sennheiser-hearing.com/hc/en-us/articles/37818069144221-MOMENTUM-True-Wireless-4-Specifications · https://us.sennheiser-hearing.com/pages/mtw4-faq
- **ACCENTUM Wireless**: https://support.sennheiser-hearing.com/hc/en-us/articles/37817763029789-ACCENTUM-Wireless-Specifications
- **ACCENTUM Plus Wireless**: https://support.sennheiser-hearing.com/hc/en-us/articles/37817890197021-ACCENTUM-Plus-Wireless-Specifications · https://us.sennheiser-hearing.com/products/accentum-plus · https://cdn.shopify.com/s/files/1/0322/8962/0101/files/ACCENTUM_Plus_Manual_TR.pdf
- **ACCENTUM Open**: https://support.sennheiser-hearing.com/hc/en-us/articles/37845317107997-ACCENTUM-Open-Specifications
- **CX Plus True Wireless**: https://newsroom.sennheiser.com/cx-plus-true-wireless-superior-sound-no-compromise-oq5uhc
- **MOMENTUM 3 Wireless**: https://newsroom.sennheiser.com/a-third-generation-of-superior-sound-258396
- **MOMENTUM True Wireless 2**: https://newsroom.sennheiser.com/earbuds-that-put-sound-first-298607 · https://sg.sennheiser-hearing.com/blogs/stories/sennheiser-momentum-true-wireless-2-improved-listening-experience
- **MOMENTUM True Wireless 3**: https://global.sennheiser-hearing.com/products/momentum-true-wireless-3 · https://cdn.sennheiser-hearing.com/product-documents/product-downloads/momentum-true-wireless-3/instruction_manual/Instruction_Manual_MOMENTUM_True_Wireless_3.pdf
- **MOMENTUM True Wireless 5**: https://us.sennheiser-hearing.com/products/momentum-true-wireless-5
- **MOMENTUM 5 Wireless**: https://us.sennheiser-hearing.com/products/momentum-5-wireless · https://cdn.sennheiser-hearing.com/product-documents/product-downloads/momentum-5-wireless/1779187603497-MOMENTUM-5_Manual_EN.pdf
- **MOMENTUM Sport**: https://eu.sennheiser-hearing.com/en-at/products/momentum-sport · https://mx.sennheiser-hearing.com/products/momentum-sport-refurbished
- **HDB 630**: https://us.sennheiser-hearing.com/products/hdb-630
- **ACCENTUM True Wireless**: https://ae.sennheiser-hearing.com/products/accentum-true-wireless
- **HD 450BT**: https://global.sennheiser-hearing.com/products/hd-450bt · https://cdn.sennheiser-hearing.com/product-documents/product-downloads/hd-450bt/Instruction%20manual%20HD%20450BT/Instruction_manual_HD_450BT.pdf
- **HD 350BT**: https://global.sennheiser-hearing.com/products/hd-350bt
- **PXC 550-II Wireless**: https://cdn.sennheiser-hearing.com/product-documents/product-downloads/pxc-550-ii-wireless/instruction_manual/Instruction_manual_PXC_550_II.pdf · https://global.sennheiser-hearing.com/products/pxc-550-ii-wireless
- **CX True Wireless**: https://global.sennheiser-hearing.com/collections/over-ear-headphones/products/cx-true-wireless

### Jabra

Kimlik: BT şirket 0x0067 · USB 0x0B0E · ad işaretleri `jabra` · resmî TR terim: 2 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://developer.jabra.com/
- https://developer.jabra.com/sdks-and-tools
- https://developer.jabra.com/legal/license-agreement
- https://developer.jabra.com/sdks-and-tools/javascript/transport-mode
- https://www.jabra.com/supportpages/jabra-elite-10-gen-2
- https://www.jabra.com/en-sg/supportpages/jabra-elite-8-active-gen-2
- https://www.jabra.com/en-gb/supportpages/jabra-elite-5
- https://www.jabra.com/supportpages/jabra-elite-4
- https://www.jabra.com/supportpages/jabra-evolve2-65
- https://www.jabra.com/supportpages/jabra-evolve2-85
- https://apps.apple.com/us/app/jabra-sound/id1320805565
- https://play.google.com/store/apps/details?id=com.jabra.moments
- https://apps.apple.com/us/app/id6464466113
- https://play.google.com/store/apps/details?id=com.jabra.plus
- https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-5/User-Manuals/RevA/Jabra-Elite-5-User-Manual_EN_English_RevB_TCO.pdf
- https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-5/User-Manuals/RevA/Jabra-Elite-5-User-Manual_TR_Turkish_RevA.pdf
- https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-10-Gen2/Technical-specifications/RevA/TR-Jabra-Elite-10-G2-Tech-Specs-A4-WEB-240524.pdf
- https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-65/User-Manuals/RevF/Jabra-Evolve2-65_User-Manual_EN_English_RevF.pdf
- https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-65/Technical-specifications/RevE/EN-Jabra-Evolve2-65-Techsheet-A4-020424-WEB.pdf
- **Jabra Elite 10 Gen 2**: https://www.jabra.com/supportpages/jabra-elite-10-gen-2 · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-10-Gen2/User-Manuals/RevD/Jabra-Elite10-Gen2-User-Manual_EN_English_RevD.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-10-Gen2/User-Manuals/RevD/Jabra-Elite10-Gen2-User-Manual_TR_Turkish_RevD.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-10-Gen2/Technical-specifications/RevA/EN-Jabra-Elite-10-G2-Tech-Specs-A4-WEB-240524.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-10-Gen2/Technical-specifications/RevA/TR-Jabra-Elite-10-G2-Tech-Specs-A4-WEB-240524.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-10-Gen2/Datasheets/RevB/EN-Jabra-Elite-10-Gen-2-Data-sheet-A4-180225_WEB.pdf
- **Jabra Elite 8 Active Gen 2**: https://www.jabra.com/en-sg/supportpages/jabra-elite-8-active-gen-2 · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-8-Active-Gen2/User-Manuals/RevD/Jabra-Elite8-Active-Gen2-User-Manual_EN_English_RevD.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-8-Active-Gen2/User-Manuals/RevD/Jabra-Elite8-Active-Gen2-User-Manual_TR_Turkish_RevD.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-8-Active-Gen2/Technical-specifications/RevA/EN-Jabra-Elite-8-Active-G2-Tech-Specs-A4-WEB-240524.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-8-Active-Gen2/Datasheets/RevB/EN-Jabra-Elite-8-Active-Gen-2-Data-sheet-A4-180225_WEB.pdf
- **Jabra Elite 5**: https://www.jabra.com/en-gb/supportpages/jabra-elite-5 · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-5/User-Manuals/RevA/Jabra-Elite-5-User-Manual_EN_English_RevB_TCO.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-5/User-Manuals/RevA/Jabra-Elite-5-User-Manual_TR_Turkish_RevA.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-5/Technical-specifications/RevA/EN-Jabra-Elite-5-Tech-sheet-A4-Web-200622.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-5/Datasheets/RevA/EN-Jabra-Elite-5-Data-sheet-A4-WEB-150822.pdf
- **Jabra Elite 4**: https://www.jabra.com/supportpages/jabra-elite-4 · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-4/User-Manuals/RevC/Jabra-Elite-4-User-Manual_EN_English_RevC.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-4/User-Manuals/RevC/Jabra-Elite-4-User-Manual_TR_Turkish_RevC.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-4/Technical-specifications/RevA/EN-Jabra-Elite-4-tech-sheets-070323-Web.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-4/Datasheets/RevB/EN-Jabra-Elite-4-Data-Sheet-A4-231123-WEB.pdf
- **Jabra Evolve2 85**: https://www.jabra.com/supportpages/jabra-evolve2-85 · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-85/User-Manuals/RevI/Jabra-Evolve2-85-User-manual_EN_English_RevI.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-85/User-Manuals/RevI/Jabra-Evolve2-85-User-manual_TR_Turkish_RevI.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-85/Technical-specifications/RevE/EN-Jabra-Evolve2-85-Techsheet-A4-WEB-270624.pdf
- **Jabra Elite 85h**: https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-85h/Technical-specifications/RevE/Jabra-Elite-85h-Techsheet-A4-WEB.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-documentation/Jabra-elite-85H/User-Manuals/RevC/Jabra-Elite-85h-User-Manual_EN_English_revC.pdf
- **Jabra Elite 85t**: https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-85t/Standard/Technical-specifications/RevD/Jabra-Elite-85t-Tech-sheet-A4-EN-Web-310321.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-85t/User-Manuals/RevC/Jabra-Elite-85t-User-Manual_EN_English_RevC.pdf
- **Jabra Elite 75t**: https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-75t/Standard/Technical-specifications/RevB/Jabra-Elite-75t-Techsheet-A4-130520.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-75t/User-Manuals/RevB/Jabra-Elite-75t-WLC-User-Manual_ANC_EN_English_RevB.pdf
- **Jabra Elite Active 75t**: https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-Active-75t/Standard/Technical-specifications/RevC/Jabra-Elite-Active-75t-Techspec-A4-MySound-Screen-270220.pdf
- **Jabra Elite 7 Pro**: https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-7-Pro/User-Manuals/RevA/Jabra-Elite7-Pro-User-Manual_EN_English_RevA.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-7-Pro/Standard/Technical-specifications/RevC/EN-Jabra-Elite-7-Pro-Tech-sheet-A4-Web-070222.pdf
- **Jabra Elite 7 Active**: https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-7-Active/Standard/Technical-specifications/RevB/Elite-7-Active-Tech-sheet-A4-Print-231121.pdf
- **Jabra Elite 3**: https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-3/Technical-specifications/RevB/EN-Jabra-Elite-3-Tech-Specs-A4-Web-090222.pdf · https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-3/Datasheets/RevB/EN-Jabra-Elite-3-Data-Sheet-A4-Web-041121.pdf
- **Jabra Elite 4 Active**: https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-4-Active/Technical-specifications/RevA/tech_specs,-d-,jabra_elite_4_active,-d-,en-us,-d-,20211112.pdf
- **Jabra Elite 10**: https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-10/Datasheets/RevA/EN-Jabra-Elite-10-Data-sheet-A4-WEB-090823.pdf
- **Jabra Elite 8 Active**: https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-8-Active/Technical-specifications/RevA/EN-Jabra-Elite-8-Active-Tech-Sheet-A4-Web-160823.pdf
- **Jabra Evolve2 75**: https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-75/Technical-specifications/RevD/Jabra-Evolve2-75-Tech-Spechs-230924.pdf
- **Jabra Evolve2 65**: https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-65/Technical-specifications/RevD/EN-Jabra-Evolve2-65-Techsheet-A4-291021_WEB.pdf
- **Jabra Evolve2 65 Flex**: https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-65-Flex/User-Manuals/RevD/Jabra-Evolve2-65-Flex_User-Manual_EN_English_RevD.pdf
- **Jabra Evolve2 55**: https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-55/Technical-specifications/RevC/Jabra-Evolve2-55-Tech-Spechs-230924.pdf
- **Jabra Evolve2 Buds**: https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-Buds/User-Manuals/RevC/Jabra-Evolve2-Buds-User-Manual_EN_English_RevD_TCO.pdf

### Google Pixel Buds

Kimlik: BT şirket 0x00E0, 0x018E · USB — · ad işaretleri `pixel buds` · resmî TR terim: 0 · açık kontrol spesifikasyonu: var

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://developers.google.com/nearby/fast-pair
- https://developers.google.com/nearby/fast-pair/specifications/introduction
- https://developers.google.com/nearby/fast-pair/specifications/extensions/hearablecontrols
- https://support.google.com/googlepixelbuds/answer/12312672?hl=en
- https://support.google.com/googlepixelbuds/answer/12319417?hl=en
- https://support.google.com/googlepixelbuds/answer/7558528?hl=en
- https://support.google.com/googlepixelbuds/answer/9642984?hl=en
- https://support.google.com/googlepixelbuds/answer/7544332?hl=en
- https://support.google.com/googlepixelbuds/answer/10595435?hl=en
- https://play.google.com/store/apps/details?id=com.google.android.apps.wearables.maestro.companion
- **Pixel Buds Pro**: https://support.google.com/googlepixelbuds/answer/7544332?hl=en · https://support.google.com/googlepixelbuds/answer/12312672?hl=en · https://support.google.com/googlepixelbuds/answer/12319417?hl=en · https://support.google.com/googlepixelbuds/answer/7558528?hl=en · https://support.google.com/googlepixelbuds/answer/9642984?hl=en · https://blog.google/products-and-platforms/devices/pixel/pixel-buds-pro-io-2022/
- **Pixel Buds Pro 2**: https://support.google.com/googlepixelbuds/answer/7544332?hl=en · https://support.google.com/googlepixelbuds/answer/10595435?hl=en · https://support.google.com/googlepixelbuds/answer/12312672?hl=en · https://support.google.com/googlepixelbuds/answer/12319417?hl=en · https://support.google.com/googlepixelbuds/answer/7558528?hl=en · https://support.google.com/googlepixelbuds/answer/9642984?hl=en · https://blog.google/products-and-platforms/devices/pixel/google-pixel-buds-pro-2/ · https://blog.google/products-and-platforms/devices/pixel/google-pixel-buds-mbg-2026/
- **Pixel Buds A-Series**: https://support.google.com/googlepixelbuds/answer/7544332?hl=en · https://support.google.com/googlepixelbuds/answer/12319417?hl=en · https://support.google.com/googlepixelbuds/answer/7558528?hl=en · https://support.google.com/googlepixelbuds/answer/9642984?hl=en · https://blog.google/products/pixel-buds/introducing-a-series/
- **Pixel Buds 2a**: https://support.google.com/googlepixelbuds/answer/7544332?hl=en · https://support.google.com/googlepixelbuds/answer/10595435?hl=en · https://support.google.com/googlepixelbuds/answer/12312672?hl=en · https://support.google.com/googlepixelbuds/answer/12319417?hl=en · https://support.google.com/googlepixelbuds/answer/7558528?hl=en · https://support.google.com/googlepixelbuds/answer/9642984?hl=en · https://blog.google/products-and-platforms/devices/pixel/google-pixel-buds-2a/
- **Pixel Buds (2nd gen, 2020)**: https://support.google.com/googlepixelbuds/answer/7544332?hl=en

### soundcore

Kimlik: BT şirket 0x0CC2 · USB — · ad işaretleri `soundcore` · resmî TR terim: 3 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://service.soundcore.com/product-description/a085g0000050T0bAAE
- https://service.soundcore.com/article-description/A3947-Liberty-4-NC-User-Manual
- https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000012513/en_US/000012513.pdf
- https://service.soundcore.com/article-description/A3035-Space-One-User-Manual
- https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000014218/en_US/000014218.pdf
- https://service.soundcore.com/article-description/User-Manual-for-Space-Q45
- https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000009263/en_US/000009263.pdf
- https://us.soundcore.com/
- **Liberty 4 Pro**: https://service.soundcore.com/article-description/soundcore-Liberty-4-Pro-User-Guide-A3954 · https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000021411/en_US/000021411.pdf · https://service.soundcore.com/product-description/a08J1000000YCVxIAO
- **Liberty 4 NC**: https://service.soundcore.com/eu/product-description/a085g0000050HmJAAU · https://service.soundcore.com/article-description/A3947-Liberty-4-NC-User-Manual · https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000012513/en_US/000012513.pdf · https://service.soundcore.com/article-description/Liberty-4-NC · https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000012512/en_US/000012512.pdf
- **Space One**: https://service.soundcore.com/product-description/a085g0000050T0bAAE · https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000014218/en_US/000014218.pdf · https://service.soundcore.com/article-description/A3035-Space-One-User-Manual · https://service.soundcore.com/article-description/How-to-Enable-Multipoint-Connection-Feature-of-Space-One · https://service.soundcore.com/article-description/How-to-Switch-Ambient-Sound-Modes
- **Space Q45**: https://service.soundcore.com/product-description/a085g000004xixSAAQ · https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000009263/en_US/000009263.pdf · https://service.soundcore.com/article-description/User-Manual-for-Space-Q45 · https://service.soundcore.com/eu/article-description/soundcore-Space-Q45-Headphones-FAQ
- **Life Q30**: https://service.soundcore.com/product-description/a085g000000NlxKAAS · https://service.soundcore.com/article-description/A3930-Life-Q30 · https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000004670/en_US/000004670.pdf
- **Space A40**: https://service.soundcore.com/product-description/a085g000004xit5AAA · https://service.soundcore.com/article-description/User-manual-for-A3936 · https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000009262/en_US/000009262.pdf
- **AeroFit Pro**: https://service.soundcore.com/product-description/a085g00000BdDZOAA3 · https://service.soundcore.com/article-description/A3871-soundcore-AeroFit-Pro-Multilingual-User-Manual · https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000014657/en_US/000014657.pdf
- **Liberty 5**: https://www.soundcore.com/products/a3957-liberty-5-tws-earbuds · https://service.soundcore.com/article-description/soundcore-Liberty-5-User-Guide-A3957 · https://service.soundcore.com/article-description/soundcore-Liberty-5-Earbuds-FAQ
- **Liberty 4**: https://www.soundcore.com/products/liberty-4-a3953z11
- **Space One Pro**: https://www.soundcore.com/products/a3062-noise-cancelling-headphones · https://service.soundcore.com/article-description/soundcore-Space-One-Pro-User-Guide-A3062
- **Life Q20**: https://www.soundcore.com/eu/products/a3025
- **Q20i**: https://www.soundcore.com/products/q20i-a3004z31
- **Life Q35**: https://www.soundcore.com/eu/products/a3027g11
- **Q31i**: https://www.soundcore.com/products/d1404-q31i-active-noise-cancelling-headphones
- **P40i**: https://www.soundcore.com/products/p40i-a3955011
- **P30i**: https://www.soundcore.com/products/soundcore-p30i
- **R50i NC**: https://service.soundcore.com/product-description/a085g00000GjIPnAAN/p30ir50i · https://service.soundcore.com/article-description/How-to-Power-the-soundcore-P30i-R50i-NC-Earbuds-On-and-Off
- **P20i**: https://www.soundcore.com/products/p20i
- **AeroFit 2**: https://www.soundcore.com/products/a3874-aerofit-2-open-earbuds

### JBL

Kimlik: BT şirket 0x0057, 0x075A · USB — · ad işaretleri `jbl` · resmî TR terim: 2 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://ch.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw9ad3c8fe/pdfs/JBL%20Tour%20One%20M2_Specsheet_EN.pdf
- https://ch.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw2ce42900/pdfs/JBL_TOUR%20One%20M2_QSG%20Multilingual.pdf
- https://support.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw7afc2a39/pdfs/LS_JBL_Tour%20Pro%203_QSG_Multilingual.pdf
- https://support.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwf139e58c/pdfs/JBL_Tour_Pro_3_Specsheet_ES.pdf
- https://ch.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw419e59d3/pdfs/JBL_Tour_Pro_3_Specsheet_DE.pdf
- https://ca.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw793d5eb0/pdfs/JBL%20LIVE%20770NC_Specsheet_EN.pdf
- https://ca.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwa4d89688/pdfs/JBL_LIVE%20770NC_QSG_Multilingual.pdf
- https://ch.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw2dee256e/pdfs/JBL_Live_Beam_3_Specsheet_DE.pdf
- https://id.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw975ff667/pdfs/JBL_Live%20Beam%203_QSG.pdf
- https://uy.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwd14d26a3/pdfs/JBL%20Tune%20770NC_Specsheet_EN.pdf
- https://be.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwfb159592/pdfs/JBL_TUNE%20770NC_QSG_Multilingual.pdf
- https://id.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw227482cb/pdfs/JBL%20Tune%20BEAM%20(Ghost)_%20Specsheet_EN.pdf
- https://id.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw0f20188e/pdfs/JBL_TUNE%20BEAM_QSG_Multlingual.pdf
- https://support.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwd2ac5870/pdfs/JBL%20Tune%20BEAM_%20Specsheet_PL.pdf
- **JBL Tour One M2**: https://ch.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw9ad3c8fe/pdfs/JBL%20Tour%20One%20M2_Specsheet_EN.pdf · https://ch.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw2ce42900/pdfs/JBL_TOUR%20One%20M2_QSG%20Multilingual.pdf
- **JBL Tour Pro 3**: https://support.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw7afc2a39/pdfs/LS_JBL_Tour%20Pro%203_QSG_Multilingual.pdf · https://support.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwf139e58c/pdfs/JBL_Tour_Pro_3_Specsheet_ES.pdf · https://ch.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw419e59d3/pdfs/JBL_Tour_Pro_3_Specsheet_DE.pdf
- **JBL Live 770NC**: https://ca.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw793d5eb0/pdfs/JBL%20LIVE%20770NC_Specsheet_EN.pdf · https://ca.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwa4d89688/pdfs/JBL_LIVE%20770NC_QSG_Multilingual.pdf
- **JBL Live Beam 3**: https://ch.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw2dee256e/pdfs/JBL_Live_Beam_3_Specsheet_DE.pdf · https://id.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw975ff667/pdfs/JBL_Live%20Beam%203_QSG.pdf
- **JBL Tune 770NC**: https://uy.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwd14d26a3/pdfs/JBL%20Tune%20770NC_Specsheet_EN.pdf · https://be.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwfb159592/pdfs/JBL_TUNE%20770NC_QSG_Multilingual.pdf
- **JBL Tune Beam**: https://id.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw227482cb/pdfs/JBL%20Tune%20BEAM%20(Ghost)_%20Specsheet_EN.pdf · https://id.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw0f20188e/pdfs/JBL_TUNE%20BEAM_QSG_Multlingual.pdf · https://support.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwd2ac5870/pdfs/JBL%20Tune%20BEAM_%20Specsheet_PL.pdf
- **JBL Tour One M3**: https://uk.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw5278815e/pdfs/JBL_Tour_One_M3_Specsheet_EN.pdf
- **JBL Live Buds 3**: https://www.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwecea734c/pdfs/JBL_LIVE_BUDS_3_Specsheet_EN.pdf
- **JBL Live Flex 3**: https://uk.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw79fd5e9c/pdfs/JBL_LIVE_FLEX_3_Specsheet_EN.pdf
- **JBL Live 660NC**: https://www.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw910f4343/pdfs/JBL_Live_660NC_SpecSheet_English.pdf
- **JBL Live 670NC**: https://www.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw00624e08/pdfs/JBL%20LIVE%20670NC_Specsheet_EN.pdf
- **JBL Tune 720BT**: https://ca.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw881de004/pdfs/JBL%20Tune%20720BT_%20Specsheet_EN.pdf
- **JBL Tune 670NC**: https://mm.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwc22f2a13/pdfs/JBL%20Tune%20670NC_Specsheet_EN.pdf
- **JBL Wave Buds 2**: https://www.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw9750d752/pdfs/JBL_Wave_Buds_2_Specsheet_EN.pdf
- **JBL Wave Beam 2**: https://mm.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw1463c3a1/pdfs/JBL_Wave_Beam_2_Specsheet_EN.pdf

### Nothing

Kimlik: BT şirket 0x0CCB · USB — · ad işaretleri `nothing ear`, `nothing headphone`, `cmf buds`, `cmf headphone` · resmî TR terim: 3 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://nothing.tech/products/ear-3
- https://support.nothing.tech/api/v2/help_center/en-us/articles.json
- https://support.nothing.tech/api/v2/help_center/tr/articles.json
- https://support.nothing.tech/hc/tr/articles/50928317031185
- https://support.nothing.tech/hc/tr/articles/49934810508305
- https://support.nothing.tech/hc/tr/articles/50928302236433
- https://support.nothing.tech/hc/tr/articles/48012755231633
- **Ear (3)**: https://nothing.tech/products/ear-3 · https://support.nothing.tech/hc/en-us/articles/38937919648273 · https://support.nothing.tech/hc/en-us/articles/38937862654225 · https://support.nothing.tech/hc/en-us/articles/38937876073105 · https://support.nothing.tech/hc/en-us/articles/38937923083537 · https://support.nothing.tech/hc/en-us/articles/38937879139729
- **Headphone (1)**: https://nothing.tech/products/headphone-1 · https://us.nothing.tech/products/headphone-1 · https://support.nothing.tech/hc/en-us/articles/36671773535121 · https://support.nothing.tech/hc/en-us/articles/36671773481489 · https://support.nothing.tech/hc/en-us/articles/36671773402769 · https://support.nothing.tech/hc/en-us/articles/36671758904593 · https://support.nothing.tech/hc/en-us/articles/36671744482449 · https://support.nothing.tech/hc/en-us/articles/36671759848977 · https://support.nothing.tech/hc/tr/articles/50928317031185
- **Ear**: https://us.nothing.tech/products/ear · https://support.nothing.tech/hc/en-us/articles/23726224064145 · https://support.nothing.tech/hc/en-us/articles/23726191204113 · https://support.nothing.tech/hc/en-us/articles/23726186502673 · https://support.nothing.tech/hc/en-us/articles/23726281408785 · https://support.nothing.tech/hc/en-us/articles/23726267801361
- **Ear (a)**: https://nothing.tech/products/ear-a · https://us.nothing.tech/products/ear-a · https://support.nothing.tech/hc/en-us/articles/23726153804177 · https://support.nothing.tech/hc/en-us/articles/23726142854161 · https://support.nothing.tech/hc/en-us/articles/23726182764305 · https://support.nothing.tech/hc/en-us/articles/23726233292561
- **Ear (2)**: https://in.nothing.tech/products/ear-2 · https://support.nothing.tech/hc/en-us/articles/13597627483409 · https://support.nothing.tech/hc/en-us/articles/13597608399377 · https://support.nothing.tech/hc/en-us/articles/13597609838737 · https://support.nothing.tech/hc/en-us/articles/13597629068817 · https://support.nothing.tech/hc/en-us/articles/13597612865553 · https://support.nothing.tech/hc/en-us/articles/13597589628049 · https://support.nothing.tech/hc/en-us/articles/13599374007441 · https://support.nothing.tech/hc/en-us/articles/13599360125841
- **Ear (1)**: https://support.nothing.tech/hc/en-us/articles/7455085360657 · https://support.nothing.tech/hc/en-us/articles/7455045977489 · https://support.nothing.tech/hc/en-us/articles/7455061644689 · https://support.nothing.tech/hc/en-us/articles/7455069176593 · https://support.nothing.tech/hc/en-us/articles/7455060278545 · https://support.nothing.tech/hc/en-us/articles/7455052416145
- **CMF Buds Pro 2 (CMF by Nothing)**: https://nothing.tech/products/cmf-buds-pro-2 · https://support.nothing.tech/hc/en-us/articles/26468721287697 · https://support.nothing.tech/hc/en-us/articles/26468738026385 · https://support.nothing.tech/hc/en-us/articles/26468706091409 · https://support.nothing.tech/hc/en-us/articles/26468726226833 · https://support.nothing.tech/hc/tr/articles/49934748473105
- **CMF Buds**: https://us.nothing.tech/products/cmf-buds · https://nothing.tech/products/cmf-buds
- **CMF Buds 2**: https://us.nothing.tech/products/cmf-buds-2
- **CMF Buds 2 Plus**: https://us.nothing.tech/products/cmf-buds-2-plus
- **CMF Buds 2a**: https://us.nothing.tech/products/cmf-buds-2a
- **CMF Buds Pro**: https://nothing.tech/products/cmf-buds-pro
- **CMF Headphone Pro**: https://us.nothing.tech/products/cmf-headphone-pro
- **CMF Clip Pro**: https://us.nothing.tech/products/cmf-clip-pro
- **CMF Neckband Pro**: https://nothing.tech/products/cmf-neckband-pro
- **Ear (3a)**: https://us.nothing.tech/products/ear-3a
- **Ear (open)**: https://us.nothing.tech/products/ear-open
- **Ear (stick)**: https://us.nothing.tech/products/ear-stick
- **Headphone (a)**: https://us.nothing.tech/products/headphone-a
- **Headphone (1) Pro**: https://us.nothing.tech/products/headphone-1-pro

### Marshall

Kimlik: BT şirket 0x065A · USB — · ad işaretleri `marshall`, `major v`, `major iv`, `monitor iii a n c`, `motif ii a n c`, `minor iv` · resmî TR terim: 2 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.marshall.com/us/en/
- https://apps.apple.com/app/marshall-bluetooth/id1351654161
- https://play.google.com/store/apps/details?id=com.zoundindustries.marshallbt
- https://www.marshall.com/us/en/product/monitor-iii-anc?pid=1006861
- https://downloads.ctfassets.net/javen7msabdh/Y4lwjaW2ma8v33Kx2ZXCz/d55009139a27c6786e45675a034af6e2/Marshall-Monitor-III-ANC-All-Languages.pdf
- https://www.marshall.com/us/en/support/headphones/support-for-monitor-iii-anc
- **Monitor III A.N.C.**: https://www.marshall.com/us/en/product/monitor-iii-anc?pid=1009163 · https://www.marshall.com/us/en/product/monitor-iii-anc?pid=1006861 · https://downloads.ctfassets.net/javen7msabdh/Y4lwjaW2ma8v33Kx2ZXCz/d55009139a27c6786e45675a034af6e2/Marshall-Monitor-III-ANC-All-Languages.pdf · https://www.marshall.com/us/en/support/headphones/support-for-monitor-iii-anc/noise-cancelling · https://www.marshall.com/support/headphones/support-for-monitor-iii-anc/firmware-update · https://group.marshall.com/2024/11/13/marshall-group-reports-strong-profitable-growth-in-the-third-quarter/
- **Major V**: https://www.marshall.com/us/en/product/major-v?pid=1006832 · https://assets.ctfassets.net/javen7msabdh/6zeyYlfKH9wC7wboNAZP6F/169da7cf801bc192c0d53d0a89762ce2/Marshall_Major_V_OLM_R1_0__en.pdf · https://www.marshall.com/support/headphones/support-for-major-v/firmware-update · https://group.marshall.com/2024/09/09/marshall-reports-another-strong-quarter-of-growth/
- **Motif II A.N.C.**: https://www.marshall.com/us/en/product/motif-ii-anc · https://www.marshall.com/us/en/product/motif-ii-anc?pid=1006450 · https://assets.ctfassets.net/javen7msabdh/3rOHr1Fv7SopETXNQXmGsP/4daea979f1af7ee5c384badecace8bf3/Marshall-Motif-II-ANC-User-Manual_EN.pdf · https://group.marshall.com/2024/02/15/a-record-breaking-2023-and-a-new-era-for-marshall/
- **Minor IV**: https://www.marshall.com/us/en/product/minor-iv · https://www.marshall.com/us/en/product/minor-iv?pid=1006653 · https://assets.ctfassets.net/javen7msabdh/fUCttxti3JXutMGHcqfAW/75ecc0655ac73c5f4dc384002ce35121/Marshall_Minor_IV_OLM_R1_2__en.pdf · https://group.marshall.com/2024/09/09/marshall-reports-another-strong-quarter-of-growth/
- **Major IV**: https://www.marshall.com/us/en/product/major-iv · https://www.marshall.com/us/en/product/major-iv?pid=1005773 · https://assets.ctfassets.net/javen7msabdh/vzQ3XbFS8MEIRU6gF5j7T/b8664637be2ff28ff88ae319dd3651ae/Marshall-Major-IV-User-Manual.pdf
- **Monitor II A.N.C.**: https://www.marshall.com/us/en/support/headphones/support-for-monitor-ii-anc · https://www.marshall.com/tr/en/product/monitor-ii-anc
- **Mid A.N.C.**: https://www.marshall.com/us/en/support/headphones/support-for-mid-anc
- **Milton A.N.C.**: https://www.marshall.com/us/en/support/headphones/support-for-milton-anc
- **Major III Bluetooth**: https://www.marshall.com/us/en/support/headphones/support-for-major-iii-bluetooth
- **Motif A.N.C.**: https://www.marshall.com/us/en/support/headphones/support-for-motif-anc
- **Minor III**: https://www.marshall.com/us/en/support/headphones/support-for-minor-iii

### Bang & Olufsen

Kimlik: BT şirket 0x0103 · USB — · ad işaretleri `beoplay`, `bang olufsen`, `b o` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://apps.apple.com/us/app/bang-olufsen/id1203736217
- https://play.google.com/store/apps/details?id=com.bang_olufsen.OneApp
- https://www.bang-olufsen.com/en/int/earphones
- https://www.bang-olufsen.com/en/int/story/years-of-magic
- https://support.bang-olufsen.com/hc/en-us/articles/7387329963665-Multipoint
- https://support.bang-olufsen.com/hc/en-us/articles/360048553751-Beoplay-H95-Bluetooth-connection
- https://support.bang-olufsen.com/hc/en-us/articles/4538179140881-How-do-I-pair-Beoplay-EX-to-Bluetooth
- https://support.bang-olufsen.com/hc/en-us/articles/28032302377361-Beoplay-H100
- https://bangolufsenrmaskillgohel.blob.core.windows.net/zendesk-guide/User%20Guide%20Files/Headphones/Beoplay%20H100/beoplay_h100_user_guide_multilanguage_sept_5.pdf
- **Beoplay H95**: https://www.bang-olufsen.com/en/us/headphones/beoplay-h95 · https://www.bang-olufsen.com/en/int/story/years-of-magic · https://support.bang-olufsen.com/hc/en-us/articles/360048146712-Beoplay-H95 · https://bangolufsenrmaskillgohel.blob.core.windows.net/zendesk-guide/User%20Guide%20Files/Headphones/Beoplay%20H95/beoplay_h95_user_guide_multilanguage_nov22.pdf · https://bangolufsenrmaskillgohel.blob.core.windows.net/zendesk-guide/User%20Guide%20Files/Headphones/Beoplay%20H95/Product-sheet_H95_EN.pdf · https://support.bang-olufsen.com/hc/en-us/articles/360048062312-Beoplay-H95-Active-Noise-Cancellation · https://support.bang-olufsen.com/hc/en-us/articles/360048062632-Beoplay-H95-transparency-mode · https://support.bang-olufsen.com/hc/en-us/articles/360048553751-Beoplay-H95-Bluetooth-connection · https://support.bang-olufsen.com/hc/en-us/articles/360048556531-Can-I-use-Beoplay-H95-with-multiple-devices-concurrently
- **Beoplay HX**: https://www.bang-olufsen.com/en/us/headphones/beoplay-hx · https://support.bang-olufsen.com/hc/en-us/articles/360018938697-Beoplay-HX · https://bangolufsenassistentgohe.blob.core.windows.net/manuals/HEADPHONES/BEOPLAY_HX/beoplay_hx_user_guide_multilanguage.pdf · https://bangolufsenrmaskillgohel.blob.core.windows.net/zendesk-guide/User%20Guide%20Files/Headphones/Beoplay%20HX/Beoplay%20HX%20Product%20Sheet%20%20EN%20Nov2022.pdf · https://support.bang-olufsen.com/hc/en-us/articles/360018594997-Beoplay-HX-Active-Noise-Cancellation · https://support.bang-olufsen.com/hc/en-us/articles/360018595057-Beoplay-HX-Transparency-mode · https://support.bang-olufsen.com/hc/en-us/articles/360018598937-Beoplay-HX-Bluetooth-connection · https://support.bang-olufsen.com/hc/en-us/articles/360018605657-Can-I-use-Beoplay-HX-with-multiple-devices-concurrently · https://support.bang-olufsen.com/hc/en-us/articles/360018603837-Why-doesn-t-the-automatic-play-pause-function-work-properly-on-my-Beoplay-HX
- **Beoplay EX**: https://www.bang-olufsen.com/en/us/earphones/beoplay-ex · https://www.bang-olufsen.com/en/int/story/years-of-magic · https://support.bang-olufsen.com/hc/en-us/articles/4416120734993-Beoplay-EX · https://bangolufsenassistentgohe.blob.core.windows.net/manuals/HEADPHONES/BEOPLAY_EX/beoplay_ex_user_guide_multilanguage.pdf · https://bangolufsenrmaskillgohel.blob.core.windows.net/zendesk-guide/User%20Guide%20Files/Headphones/Beoplay%20EX/Beoplay%20EX%20Product%20Sheet%20EN%20Dec2022.pdf · https://support.bang-olufsen.com/hc/en-us/articles/4549628295569-Beoplay-EX-Transparency-Mode · https://support.bang-olufsen.com/hc/en-us/articles/4537836837521-Beoplay-EX-music-controls · https://support.bang-olufsen.com/hc/en-us/articles/4538179140881-How-do-I-pair-Beoplay-EX-to-Bluetooth · https://support.bang-olufsen.com/hc/en-us/articles/4538123161105-How-many-Bluetooth-devices-can-I-pair-to-my-Beoplay-EX · https://support.bang-olufsen.com/hc/en-us/articles/4537690781713-What-is-the-battery-life-of-Beoplay-EX · https://support.bang-olufsen.com/hc/en-us/articles/4550268754321-Beoplay-EX-Own-Voice
- **Beoplay H100**: https://www.bang-olufsen.com/en/us/headphones/beoplay-h100 · https://www.bang-olufsen.com/en/int/story/years-of-magic · https://support.bang-olufsen.com/hc/en-us/articles/28032302377361-Beoplay-H100 · https://bangolufsenrmaskillgohel.blob.core.windows.net/zendesk-guide/User%20Guide%20Files/Headphones/Beoplay%20H100/beoplay_h100_user_guide_multilanguage_sept_5.pdf · https://bangolufsenrmaskillgohel.blob.core.windows.net/zendesk-guide/User%20Guide%20Files/Headphones/Beoplay%20H100/Beoplay%20H100%20Product%20Sheet%20EN%20Oct2025.pdf · https://support.bang-olufsen.com/hc/en-us/articles/26904547395601-Beoplay-H100-controls · https://support.bang-olufsen.com/hc/en-us/articles/26904569275665-Beoplay-H100-Active-Noise-Cancellation-and-TrueTransparency · https://support.bang-olufsen.com/hc/en-us/articles/26904609042961-Can-I-use-Beoplay-H100-with-multiple-devices-concurrently · https://support.bang-olufsen.com/hc/en-us/articles/27495057758609-Do-Beoplay-H100-switch-on-and-off-automatically · https://support.bang-olufsen.com/hc/en-us/articles/27524342487313-Can-I-disable-Active-Noise-Cancellation-on-my-Beoplay-H100 · https://support.bang-olufsen.com/hc/en-us/articles/26904496141841-Beoplay-H100-first-time-setup
- **Beoplay Eleven**: https://www.bang-olufsen.com/en/us/earphones/beoplay-eleven
- **Beoplay H9 3rd Gen**: https://www.bang-olufsen.com/en/int/comparison/products/headphones/beoplay-h8i/beoplay-h4/beoplay-h9
- **Beoplay H8i**: https://www.bang-olufsen.com/en/int/comparison/products/headphones/beoplay-h8i/beoplay-h4/beoplay-h9
- **Beoplay H4 2nd Gen**: https://www.bang-olufsen.com/en/int/comparison/products/headphones/beoplay-h8i/beoplay-h4/beoplay-h9

### beyerdynamic

Kimlik: BT şirket 0x0D81 · USB — · ad işaretleri `beyerdynamic`, `aventho`, `amiron`, `free byrd` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://europe.beyerdynamic.com/
- https://apps.apple.com/us/app/beyerdynamic/id6477286323
- https://play.google.com/store/apps/details?id=com.beyerdynamic.app
- https://apps.apple.com/us/app/miy/id1288555674
- https://play.google.com/store/apps/details?id=com.beyerdynamic.android
- https://api.beyerdynamic.de/amfile/file/download/file/1780/
- https://support.beyerdynamic.com/hc/en-us/articles/360023724993-How-can-I-update-the-software-of-my-product-with-the-update-hub
- **AVENTHO 300**: https://north-america.beyerdynamic.com/p/aventho-300 · https://europe.beyerdynamic.com/p/aventho-300 · https://api.beyerdynamic.de/amfile/file/download/file/1780/ · https://api.beyerdynamic.de/amfile/file/download/file/1791/ · https://support.beyerdynamic.com/hc/en-us/articles/16457380739356-How-does-the-Transparency-mode-and-ANC-mode-work-on-the-AVENTHO-300 · https://support.beyerdynamic.com/hc/en-us/articles/16458264314780-What-is-special-about-the-adaptive-ANC-of-the-AVENTHO-300
- **AMIRON 300**: https://europe.beyerdynamic.com/p/amiron-300 · https://north-america.beyerdynamic.com/p/amiron-300 · https://api.beyerdynamic.de/amfile/file/download/file/1774/ · https://api.beyerdynamic.de/amfile/file/download/file/1794/ · https://support.beyerdynamic.com/hc/en-us/articles/16320029008668-How-does-the-transparency-mode-and-ANC-mode-work-on-the-AMIRON-300
- **Free BYRD**: https://north-america.beyerdynamic.com/p/free-byrd-black · https://api.beyerdynamic.de/amfile/file/download/file/1599/ · https://api.beyerdynamic.de/amfile/file/download/file/1602/ · https://support.beyerdynamic.com/hc/de/articles/8145524006556-Welche-MIY-Features-sind-f%C3%BCr-Free-BYRD-verf%C3%BCgbar · https://apps.apple.com/us/app/miy/id1288555674 · https://play.google.com/store/apps/details?id=com.beyerdynamic.android
- **AMIRON 100**: https://global.beyerdynamic.com/p/amiron-100
- **AMIRON 200**: https://global.beyerdynamic.com/p/amiron-200
- **AVENTHO 100**: https://global.beyerdynamic.com/p/aventho-100
- **AVENTHO 200**: https://global.beyerdynamic.com/p/aventho-200
- **MMX 150 wireless**: https://global.beyerdynamic.com/p/mmx-150-wireless
- **MMX 230 wireless**: https://global.beyerdynamic.com/p/mmx-230-wireless
- **Amiron wireless copper**: https://global.beyerdynamic.com/p/amiron-wireless-copper

### Audio-Technica

Kimlik: BT şirket 0x0618 · USB — · ad işaretleri `ath`, `audio technica` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://apps.apple.com/us/app/audio-technica-connect/id1410663056
- https://play.google.com/store/apps/details?id=jp.co.audiotechnica.connect
- https://www.audio-technica.com/en-gb/support/using-google-fast-pair
- https://docs.audio-technica.com/all/ATH-M50xBT2-UM-EN.pdf
- https://docs.audio-technica.com/all/ATH-TWX9-UM-EN.pdf
- https://docs.audio-technica.com/all/ATH-S300BT-UM-EN.pdf
- https://docs.audio-technica.com/all/ATH-M20xBT-UM-EN.pdf
- https://docs.audio-technica.com/all/ATH-SQ1TW2-UM-EN.pdf
- **ATH-M50xBT2**: https://docs.audio-technica.com/all/ATH-M50xBT2-UM-EN.pdf · https://www.audio-technica.com/en-us/ath-m50xbt2 · https://www.audio-technica.com/en-us/press/audio-technica-updates-flagship-wireless-ath-m50x-model-with-ath-m50xbt2-wireless-over-ear-headphones
- **ATH-M20xBT**: https://docs.audio-technica.com/all/ATH-M20xBT-UM-EN.pdf · https://www.audio-technica.com/en-us/press/audio-technica-releases-new-ath-m20xbt-wireless-headphones-to-critically-acclaimed-m-series-line
- **ATH-TWX9**: https://docs.audio-technica.com/all/ATH-TWX9-UM-EN.pdf · https://www.audio-technica.com/en-us/ath-twx9 · https://www.audio-technica.com/en-us/press/audio-technica-launches-ath-twx9-truly-wireless-headphones-with-digital-hybrid-noise-cancelling-technology
- **ATH-S300BT**: https://docs.audio-technica.com/all/ATH-S300BT-UM-EN.pdf · https://www.audio-technica.com/en-us/ath-s300bt · https://www.audio-technica.com/en-us/press/audio-technica-launches-ath-s300bt-wireless-headphones · https://www.audio-technica.com/en-gb/support/using-google-fast-pair
- **ATH-SQ1TW2**: https://docs.audio-technica.com/all/ATH-SQ1TW2-UM-EN.pdf · https://www.audio-technica.com/en-eu/ath-sq1tw2 · https://docs.audio-technica.com/eu/ATH-SQ1TW2_DoC.pdf

### AKG

Kimlik: BT şirket 0x0057 · USB — · ad işaretleri `akg` · resmî TR terim: 2 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://apps.apple.com/us/app/akg-headphones/id1190188297
- https://play.google.com/store/apps/details?id=com.harman.akgn20lt
- https://support.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw73427795/pdfs/AKG_N9_Hybrid_QSG_Multilingual.pdf
- https://www.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw780c6b41/pdfs/AKG-N9-HYBRID_%20Specsheet_EN.pdf
- https://www.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw1a1a77fc/pdfs/AKG_N5-HYBRID_%20Specsheet_EN.pdf
- https://www.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw641ee84a/pdfs/AKG_N400%20TWS_Quick%20Start%20Guide_.pdf
- https://support.akg.com/us/en/howto/akg-headphones-app-software-update-release-notes-us/000044681.html
- **N9 Hybrid**: https://support.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw73427795/pdfs/AKG_N9_Hybrid_QSG_Multilingual.pdf · https://www.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw780c6b41/pdfs/AKG-N9-HYBRID_%20Specsheet_EN.pdf · https://www.akg.com/headphones/over-ear-and-on-ear/AKG-N9-HYBRID.html
- **N5 Hybrid**: https://www.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw21a5fa6e/pdfs/AKG%20N5%20Hybrid_QSG_Multilingual.pdf · https://www.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw1a1a77fc/pdfs/AKG_N5-HYBRID_%20Specsheet_EN.pdf · https://www.akg.com/headphones/earbuds/AKG-N5-HYBRID.html
- **N700NC M2 Wireless**: https://jp.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw54870e45/pdfs/AKG_N700NC%20M2_WIRELESS_QSG_Multilingual.pdf · https://au.akg.com/wireless-headphones/N700NCM2+Wireless.html · https://www.akg.com/grads-sale/grads-sale-5/N700NCM2+Wireless.html
- **N400NC TWS**: https://www.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw641ee84a/pdfs/AKG_N400%20TWS_Quick%20Start%20Guide_.pdf · https://support.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw4c977695/pdfs/AKG_N400NC_TWS_Spec_Sheet_English.pdf · https://www.akg.com/Headphones/Earbuds/AKGN400BLK.html
- **Y600NC Wireless**: https://support.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw679b070d/pdfs/AKG_Y600NC_Wireless_Spec_Sheet_English.pdf

### Shure

Kimlik: BT şirket 0x04AD · USB — · ad işaretleri `shure`, `aonic` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.shure.com/en-US/products/software/shure_plus_play
- https://apps.apple.com/us/app/shure-play/id1326288926
- https://play.google.com/store/apps/details?id=com.shure.listening
- https://pubs.shure.com/view/guide/SBH50G2/en-US.pdf
- https://pubs.shure.com/view/guide/SBH2240/en-US.pdf
- https://pubs.shure.com/view/guide/TW2/en-US.pdf
- https://www.shure.com/en-US
- **AONIC 50 Gen 2**: https://pubs.shure.com/view/guide/SBH50G2/en-US.pdf · https://www.shure.com/en-US/products/headphones/aonic50 · https://www.shure.com/en-US/about-us/press/shure-unveils-second-generation-aonic-50-wireless-noise-cancelling-headphones-now-featuring-spatial-audio-and-advanced-hybrid-active-noise-cancellation
- **AONIC 40**: https://pubs.shure.com/view/guide/SBH2240/en-US.pdf · https://www.shure.com/en-US/products/headphones/aonic40 · https://www.shure.com/en-US/newsroom/shure-expands-consumer-audio-line-with-aonic-40-wireless-noise-cancelling-headphones-studio-quality-sound-in-a-rugged-portable-design
- **AONIC 50**: https://pubs.shure.com/view/guide/SBH2350/en-US.pdf · https://www.shure.com/en-US/newsroom/shure-launches-new-aonic-wireless-noise-cancelling-headphones-and-true-wireless-earphones-with-adam-levine
- **AONIC 215 Gen 2**: https://pubs.shure.com/view/guide/TW2/en-US.pdf · https://www.shure.com/en-US/products/earphones/aonic215 · https://www.shure.com/en-US/newsroom/shure-announces-a-second-generation-upgrade-to-its-aonic-215-true-wireless-sound-isolating-tm-earphones
- **AONIC FREE**: https://pubs.shure.com/view/guide/ITW1/en-US.pdf · https://www.shure.com/en-US/newsroom/introducing-aonic-free-shure-s-first-true-wireless-earphones

### Skullcandy

Kimlik: BT şirket 0x07C9 · USB — · ad işaretleri `skullcandy`, `crusher`, `hesh`, `rail anc`, `method 360`, `sesh`, `indy` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.skullcandy.com/blogs/product-help/skullcandy-app
- https://www.skullcandy.com/pages/qsg-app-download
- https://www.skullcandy.com/blogs/product-help/all-about-multipoint-pairing
- https://www.skullcandy.com/blogs/product-help/rail-anc
- https://apps.apple.com/us/app/skullcandy/id1466689851
- https://play.google.com/store/apps/details?id=app.skullcandy
- https://www.skullcandy.com
- **Crusher ANC 2**: https://www.skullcandy.com/products/crusher-anc-2-sensory-bass-headphones-with-active-noise-canceling · https://www.skullcandy.com/blogs/product-help/crusher-anc-2 · https://www.skullcandy.com/blogs/product-help/all-about-multipoint-pairing
- **Hesh ANC**: https://www.skullcandy.com/blogs/product-help/hesh-anc · https://www.skullcandy.com/blogs/product-help/skullcandy-app
- **Rail ANC**: https://www.skullcandy.com/blogs/product-help/rail-anc · https://www.skullcandy.com/blogs/product-help/all-about-multipoint-pairing
- **Dime 3**: https://www.skullcandy.com/products/dime-3-true-wireless-earbuds · https://www.skullcandy.com/blogs/product-help/dime-3
- **Method 360 ANC**: https://www.skullcandy.com/products/method-360-anc-noise-canceling-earbuds · https://www.skullcandy.com/blogs/product-help/method-360-anc · https://www.skullcandy.com/blogs/the-feed/skullcandy-just-dropped-the-method-360-anc-featuring-sound-by-bose
- **Crusher 1080 ANC**: https://www.skullcandy.com/products/crusher-1080-anc-headphones
- **Crusher 720**: https://www.skullcandy.com/products/crusher-720-headphones
- **Crusher Evo**: https://www.skullcandy.com/products/crusher-evo-sensory-bass-headphones-with-personal-sound
- **Crusher 540 Active**: https://www.skullcandy.com/products/crusher-540-active
- **Hesh 540 ANC**: https://www.skullcandy.com/products/hesh-540-anc-noise-canceling-headphones
- **Hesh 360**: https://www.skullcandy.com/products/hesh-360-wireless-headphones
- **Aviator 900 ANC**: https://www.skullcandy.com/products/aviator-900-anc-headphones
- **Icon ANC**: https://www.skullcandy.com/products/icon-anc
- **Riff Wireless 2**: https://www.skullcandy.com/products/riff-wireless-2-on-ear-headphones
- **Method 540 ANC**: https://www.skullcandy.com/products/method-540-anc-noise-canceling-earbuds
- **Smokin' Buds 360**: https://www.skullcandy.com/products/smokin-buds-360
- **Dime 360**: https://www.skullcandy.com/products/dime-360
- **Dime Evo**: https://www.skullcandy.com/products/dime-evo
- **Sesh ANC Active**: https://www.skullcandy.com/products/sesh-anc-active
- **Push ANC Active**: https://www.skullcandy.com/products/push-anc-active
- **Push Play Active**: https://www.skullcandy.com/products/push-play-active
- **Push 540 Open**: https://www.skullcandy.com/products/push-540-open-earbuds
- **Push 720 Open**: https://www.skullcandy.com/products/push-720-open-earbuds

### HUAWEI

Kimlik: BT şirket 0x027D · USB — · ad işaretleri `huawei`, `freebuds`, `freeclip` · resmî TR terim: 3 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://consumer.huawei.com/en/support/content/en-us15868501/
- https://consumer.huawei.com/tr/support/content/tr-tr15868501/
- https://consumer.huawei.com/tr/support/content/tr-tr00759656/
- https://consumer.huawei.com/en/support/content/en-us00759656/
- https://consumer.huawei.com/en/support/content/en-us15761730/
- https://consumer.huawei.com/tr/support/content/tr-tr15761730/
- https://consumer.huawei.com/nz/support/content/en-us15761730/
- https://consumer.huawei.com/en/support/content/en-us15907440/
- https://consumer.huawei.com/en/support/content/en-us15675525/
- https://consumer.huawei.com/tr/support/content/tr-tr15675525/
- https://consumer.huawei.com/en/support/content/en-us00759671/
- https://consumer.huawei.com/en/support/content/en-us16037781/
- https://apps.apple.com/us/app/huawei-audio-connect/id6738859278
- https://appgallery.huawei.com/app/detail?id=com.huawei.hmos.smartaudio
- **HUAWEI FreeBuds Pro 5**: https://consumer.huawei.com/en/headphones/freebuds-pro-5/specs/ · https://consumer.huawei.com/en/support/content/en-us00759656/ · https://consumer.huawei.com/en/support/content/en-us15761730/ · https://consumer.huawei.com/en/support/content/en-us15907440/
- **HUAWEI FreeBuds Pro 4**: https://consumer.huawei.com/uk/headphones/freebuds-pro-4/specs/ · https://consumer.huawei.com/tr/headphones/freebuds-pro-4/specs/ · https://consumer.huawei.com/en/support/content/en-us00759656/ · https://consumer.huawei.com/tr/support/content/tr-tr00759656/ · https://consumer.huawei.com/en/support/content/en-us15868501/ · https://consumer.huawei.com/tr/support/content/tr-tr15868501/ · https://consumer.huawei.com/en/support/content/en-us15907440/ · https://consumer.huawei.com/en/support/content/en-us15675525/ · https://consumer.huawei.com/en/support/content/en-us00759671/
- **HUAWEI FreeBuds Pro 3**: https://consumer.huawei.com/tr/headphones/freebuds-pro-3/specs/ · https://consumer.huawei.com/en/support/content/en-us00759656/ · https://consumer.huawei.com/tr/support/content/tr-tr00759656/ · https://consumer.huawei.com/en/support/content/en-us15868501/ · https://consumer.huawei.com/tr/support/content/tr-tr15868501/ · https://consumer.huawei.com/en/support/content/en-us15907440/ · https://consumer.huawei.com/en/support/content/en-us15675525/ · https://consumer.huawei.com/en/support/content/en-us00759671/
- **HUAWEI FreeBuds 6i**: https://consumer.huawei.com/en/headphones/freebuds6i/specs/ · https://consumer.huawei.com/tr/headphones/freebuds6i/specs/ · https://consumer.huawei.com/en/headphones/freebuds6i/ · https://consumer.huawei.com/en/support/content/en-us00759656/ · https://consumer.huawei.com/tr/support/content/tr-tr00759656/ · https://consumer.huawei.com/en/support/content/en-us15868501/ · https://consumer.huawei.com/tr/support/content/tr-tr15868501/ · https://consumer.huawei.com/en/support/content/en-us15907440/ · https://consumer.huawei.com/en/support/content/en-us15675525/ · https://consumer.huawei.com/en/support/content/en-us00759671/
- **HUAWEI FreeBuds 5**: https://consumer.huawei.com/levant/headphones/freebuds5/specs/ · https://consumer.huawei.com/en/support/content/en-us00759656/ · https://consumer.huawei.com/tr/support/content/tr-tr00759656/ · https://consumer.huawei.com/en/support/content/en-us15868501/ · https://consumer.huawei.com/tr/support/content/tr-tr15868501/ · https://consumer.huawei.com/en/support/content/en-us15907440/ · https://consumer.huawei.com/en/support/content/en-us15675525/ · https://consumer.huawei.com/tr/support/content/tr-tr15675525/ · https://consumer.huawei.com/en/support/content/en-us00759671/
- **HUAWEI FreeClip**: https://consumer.huawei.com/en/headphones/freeclip/specs/ · https://consumer.huawei.com/tr/headphones/freeclip/specs/ · https://consumer.huawei.com/en/headphones/freeclip/ · https://consumer.huawei.com/en/support/content/en-us15868501/ · https://consumer.huawei.com/tr/support/content/tr-tr15868501/ · https://consumer.huawei.com/en/support/content/en-us15907440/ · https://consumer.huawei.com/en/support/content/en-us00759671/
- **HUAWEI FreeBuds Studio**: https://consumer.huawei.com/nz/support/content/en-us15768840/ · https://consumer.huawei.com/en/support/content/en-us15868501/ · https://consumer.huawei.com/tr/support/content/tr-tr15868501/ · https://consumer.huawei.com/en/support/content/en-us15761730/ · https://consumer.huawei.com/en/support/content/en-us15675525/ · https://consumer.huawei.com/en/support/content/en-us00759671/
- **HUAWEI FreeBuds SE 2**: https://consumer.huawei.com/en/headphones/freebuds-se-2/
- **HUAWEI FreeBuds SE 3**: https://consumer.huawei.com/en/headphones/freebuds-se-3/
- **HUAWEI FreeBuds SE 4 ANC**: https://consumer.huawei.com/en/headphones/freebuds-se-4-anc/
- **HUAWEI FreeBuds SE 5 MAX**: https://consumer.huawei.com/en/headphones/freebuds-se-5-max/
- **HUAWEI FreeBuds 6**: https://consumer.huawei.com/en/headphones/freebuds6/
- **HUAWEI FreeBuds 7**: https://consumer.huawei.com/en/headphones/freebuds7/
- **HUAWEI FreeBuds 7i**: https://consumer.huawei.com/en/headphones/freebuds7i/
- **HUAWEI FreeClip 2**: https://consumer.huawei.com/en/headphones/freeclip2/
- **HUAWEI FreeArc**: https://consumer.huawei.com/en/headphones/freearc/
- **HUAWEI FreeLace Pro 2**: https://consumer.huawei.com/en/headphones/freelace-pro-2/
- **HUAWEI FreeBuds Pro 2**: https://consumer.huawei.com/ae-en/headphones/freebuds-pro-2/specs/

### Technics

Kimlik: BT şirket 0x003A · USB — · ad işaretleri `technics`, `eah az` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://help.na.panasonic.com/answers/features-specifications-technics-headphones-earbuds-model-eah-az100-k-eah-az100-s/
- https://help.na.panasonic.com/wp-content/uploads/2025/02/EAH-AZ100_AZ80_AZ60M2_AZ40M2_Owners_Manual.pdf
- **Technics EAH-AZ100**: https://help.na.panasonic.com/answers/features-specifications-technics-headphones-earbuds-model-eah-az100-k-eah-az100-s/ · https://help.na.panasonic.com/wp-content/uploads/2025/02/EAH-AZ100_AZ80_AZ60M2_AZ40M2_Owners_Manual.pdf
- **Technics EAH-AZ80**: https://us.technics.com/products/hi-fi-true-wireless-earbuds-with-noise-cancelling-eah-az80
- **Technics EAH-AZ60M2**: https://us.technics.com/products/true-wireless-earbuds-with-noise-cancelling-eah-az60m2
- **Technics EAH-AZ40M2**: https://us.technics.com/products/true-wireless-earbuds-ii-eah-az40m2
- **Technics EAH-AZ40**: https://us.technics.com/products/true-wireless-earbuds-with-noise-canceling-eah-az40
- **Technics EAH-A800**: https://us.technics.com/products/technics-noise-cancelling-over-ear-headphones-eah-a800

### Xiaomi

Kimlik: BT şirket 0x038F · USB — · ad işaretleri `xiaomi buds`, `redmi buds`, `xiaomi`, `redmi` · resmî TR terim: 1 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.mi.com/global/support/faq/details/KA-537423/
- https://www.mi.com/global/support/faq/details/KA-516443/
- https://www.mi.com/global/support/faq/details/KA-231243/
- https://www.mi.com/tr/product/redmi-buds-6-pro/
- https://www.mi.com/tr/product/xiaomi-buds-5/
- https://www.mi.com/tr/product/xiaomi-buds-5-pro/
- https://apps.apple.com/us/app/xiaomi-earbuds/id1644855869
- https://play.google.com/store/apps/details?id=com.mi.earphone
- **Redmi Buds 6 Pro**: https://www.mi.com/global/product/redmi-buds-6-pro/ · https://www.mi.com/global/product/redmi-buds-6-pro/specs/ · https://www.mi.com/tr/product/redmi-buds-6-pro/ · https://www.mi.com/global/support/faq/details/KA-516443/ · https://www.mi.com/global/support/faq/details/KA-517230/ · https://www.mi.com/global/support/faq/details/KA-517234/
- **Xiaomi Buds 5 Pro**: https://www.mi.com/global/product/xiaomi-buds-5-pro/ · https://www.mi.com/global/product/xiaomi-buds-5-pro/specs/ · https://www.mi.com/tr/product/xiaomi-buds-5-pro/ · https://www.mi.com/global/support/faq/details/KA-537423/
- **Xiaomi Buds 5**: https://www.mi.com/global/product/xiaomi-buds-5/ · https://www.mi.com/global/product/xiaomi-buds-5/specs/ · https://www.mi.com/tr/product/xiaomi-buds-5/ · https://www.mi.com/global/support/faq/details/KA-231243/
- **Redmi Buds 6 Active**: https://www.mi.com/global/product/redmi-buds-6-active/ · https://www.mi.com/global/product/redmi-buds-6-active/specs/ · https://www.mi.com/tr/product/redmi-buds-6-active/ · https://www.mi.com/global/support/faq/details/KA-484824/ · https://www.mi.com/global/support/faq/details/KA-484842/
- **Redmi Buds 4**: https://www.mi.com/global/product/redmi-buds-4/
- **Redmi Buds 4 Pro**: https://www.mi.com/global/product/redmi-buds-4-pro/
- **Redmi Buds 5**: https://www.mi.com/global/product/redmi-buds-5/
- **Redmi Buds 5 Pro**: https://www.mi.com/global/product/redmi-buds-5-pro/
- **Redmi Buds 6**: https://www.mi.com/global/product/redmi-buds-6/
- **Redmi Buds 6 Lite**: https://www.mi.com/global/product/redmi-buds-6-lite/
- **Redmi Buds 6 Play**: https://www.mi.com/global/product/redmi-buds-6-play/
- **REDMI Buds 8**: https://www.mi.com/global/product/redmi-buds-8/
- **REDMI Buds 8 Pro**: https://www.mi.com/global/product/redmi-buds-8-pro/
- **Xiaomi Buds 3**: https://www.mi.com/global/product/xiaomi-buds-3/
- **Xiaomi Buds 3T Pro**: https://www.mi.com/global/product/xiaomi-buds-3t-pro/
- **Xiaomi Buds 4 Pro**: https://www.mi.com/global/product/xiaomi-buds-4-pro/
- **Xiaomi OpenWear Stereo**: https://www.mi.com/global/product/xiaomi-openwear-stereo/
- **Xiaomi OpenWear Stereo Pro**: https://www.mi.com/global/product/xiaomi-openwear-stereo-pro/

### OnePlus

Kimlik: BT şirket 0x072F, 0x079A · USB — · ad işaretleri `oneplus` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://service.oneplus.com/global/user-manual
- https://service.oneplus.com/content/dam/support/user-manuals/common/User_Guide_OnePlus_Nord_Buds_3_Pro_UK_Europe.pdf
- https://www.oneplus.com/global/oneplus-nord-buds-4-pro
- https://play.google.com/store/apps/details?id=com.heytap.headset
- https://apps.apple.com/gb/app/heymelody/id1564626893
- https://www.oneplus.com/tr
- **OnePlus Buds Pro 3**: https://www.oneplus.com/global/oneplus-buds-pro-3 · https://www.oneplus.com/global/oneplus-buds-pro-3/specs · https://s3.ap-southeast-1.amazonaws.com/sgp-sow-cms-oppo-com/cms/userManual/manual/b1d341c5-1dc2-462e-a848-1fa0088be3b0/OnePlus%20Buds%20Pro%203_User%20Guide.pdf
- **OnePlus Buds 3**: https://www.oneplus.com/global/oneplus-buds-3 · https://www.oneplus.com/global/oneplus-buds-3/specs · https://www.oneplus.com/us/buds-3 · https://s3.ap-southeast-1.amazonaws.com/sgp-sow-cms-oppo-com/cms/userManual/manual/019236a6-7c91-40f8-8f89-3a11851de17c/OnePlus%20Buds%203_Quick%20Guide_US.pdf
- **OnePlus Nord Buds 3 Pro**: https://www.oneplus.com/uk/oneplus-nord-buds-3-pro · https://www.oneplus.com/uk/oneplus-nord-buds-3-pro/specs · https://service.oneplus.com/content/dam/support/user-manuals/common/User_Guide_OnePlus_Nord_Buds_3_Pro_UK_Europe.pdf
- **OnePlus Buds Pro 2**: https://www.oneplus.com/global/oneplus-buds-pro-2 · https://www.oneplus.com/ie/oneplus-buds-pro-2 · https://service.oneplus.com/content/dam/support/user-manuals/en/OnePlus_Buds_Pro_2_Product_Manual_Warranty_Card_EU.pdf
- **OnePlus Buds 4**: https://www.oneplus.com/global/oneplus-buds-4
- **OnePlus Nord Buds 4**: https://www.oneplus.com/global/oneplus-nord-buds-4
- **OnePlus Nord Buds 3**: https://www.oneplus.com/global/oneplus-nord-buds-3/specs
- **OnePlus Buds Pro**: https://www.oneplus.com/global/oneplus-buds-pro
- **OnePlus Buds Z2**: https://www.oneplus.com/tn_en/oneplus-buds-z2

### 1MORE

Kimlik: BT şirket — · USB — · ad işaretleri `1more` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://usa.1more.com/products/1more-clip-s20-ultra
- https://usa.1more.com/products/1more-hq31-wireless-headphones
- https://usa.1more.com/products/1more-open-fit-s10s
- https://usa.1more.com/products/1more-sonoflow-max-hq60
- https://usa.1more.com/products/1more-true-wireless-headphones-q10
- **1MORE SonoFlow HQ60**: https://usa.1more.com/products/1more-sonoflow-max-hq60
- **1MORE SonoFlow HQ31**: https://usa.1more.com/products/1more-hq31-wireless-headphones
- **1MORE Open-Fit S10s**: https://usa.1more.com/products/1more-open-fit-s10s
- **1MORE Clip S20 Ultra**: https://usa.1more.com/products/1more-clip-s20-ultra
- **1MORE Wireless Buds Q10**: https://usa.1more.com/products/1more-true-wireless-headphones-q10

### Amazfit (Zepp)

Kimlik: BT şirket 0x0157 · USB — · ad işaretleri `amazfit` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://us.amazfit.com/products/amazfit-up
- **Amazfit Up**: https://us.amazfit.com/products/amazfit-up

### Amazon (Echo Buds)

Kimlik: BT şirket 0x0171 · USB — · ad işaretleri `echo buds` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://press.aboutamazon.com/2021/4/amazon-introduces-all-new-echo-buds-smaller-lighter-even-better-sound-just-119-99
- https://press.aboutamazon.com/2023/5/amazon-introduces-four-all-new-echo-devices-sales-of-alexa-enabled-devices-surpass-half-a-billion
- **Echo Buds (2023)**: https://press.aboutamazon.com/2023/5/amazon-introduces-four-all-new-echo-devices-sales-of-alexa-enabled-devices-surpass-half-a-billion

### Baseus

Kimlik: BT şirket 0x0E66 · USB — · ad işaretleri `baseus` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.baseus.com/products/bass-bh1-nc-wireless-noise-cancelling-headphones
- https://www.baseus.com/products/bass-bp1-pro-in-ear-tws-earbuds
- https://www.baseus.com/products/bowie-30-max-noise-cancelling-headphone
- https://www.baseus.com/products/bowie-mc2-open-ear-true-wireless-earbuds
- https://www.baseus.com/products/inspire-xh1-wireless-noise-cancelling-headphones
- https://www.baseus.com/products/inspire-xp1-true-wireless-earbuds
- **Baseus Inspire XH1**: https://www.baseus.com/products/inspire-xh1-wireless-noise-cancelling-headphones
- **Baseus Inspire XP1**: https://www.baseus.com/products/inspire-xp1-true-wireless-earbuds
- **Baseus Bass BH1 NC**: https://www.baseus.com/products/bass-bh1-nc-wireless-noise-cancelling-headphones
- **Baseus Bass BP1 Pro**: https://www.baseus.com/products/bass-bp1-pro-in-ear-tws-earbuds
- **Baseus Bowie MC2**: https://www.baseus.com/products/bowie-mc2-open-ear-true-wireless-earbuds
- **Baseus Bowie 30 Max**: https://www.baseus.com/products/bowie-30-max-noise-cancelling-headphone

### boAt

Kimlik: BT şirket 0x0CD1 · USB — · ad işaretleri `airdopes`, `rockerz`, `boat nirvana` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.boat-lifestyle.com/products/boat-airdopes-423-anc
- https://www.boat-lifestyle.com/products/boat-airdopes-clip
- https://www.boat-lifestyle.com/products/boat-airdopes-plus-421-anc
- https://www.boat-lifestyle.com/products/boat-airdopes-prime-702-anc
- https://www.boat-lifestyle.com/products/boat-rockerz-plus-450-anc
- https://www.boat-lifestyle.com/products/nirvana-eutopia-2-anc
- **boAt Airdopes Prime 702 ANC**: https://www.boat-lifestyle.com/products/boat-airdopes-prime-702-anc
- **boAt Airdopes 423 ANC**: https://www.boat-lifestyle.com/products/boat-airdopes-423-anc
- **boAt Airdopes Plus 421 ANC**: https://www.boat-lifestyle.com/products/boat-airdopes-plus-421-anc
- **boAt Airdopes Clip**: https://www.boat-lifestyle.com/products/boat-airdopes-clip
- **boAt Rockerz Plus 450 ANC**: https://www.boat-lifestyle.com/products/boat-rockerz-plus-450-anc
- **boAt Nirvana Eutopia 2 ANC**: https://www.boat-lifestyle.com/products/nirvana-eutopia-2-anc

### Bowers & Wilkins

Kimlik: BT şirket 0x014F · USB — · ad işaretleri `bowers`, `px7`, `px8` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.bowerswilkins.com/en-us/product/over-ear-headphones/px7-s2e/300866.html
- https://www.bowerswilkins.com/en-us/product/over-ear-headphones/px7-s3/301020.html
- https://www.bowerswilkins.com/en-us/product/over-ear-headphones/px8-s2/301021.html
- https://www.bowerswilkins.com/en-us/product/wireless-earbuds/pi7-s2/300650.html
- https://www.bowerswilkins.com/en-us/product/wireless-earbuds/pi8-mclaren/301045.html
- **Px7 S3**: https://www.bowerswilkins.com/en-us/product/over-ear-headphones/px7-s3/301020.html
- **Px8 S2**: https://www.bowerswilkins.com/en-us/product/over-ear-headphones/px8-s2/301021.html
- **Px7 S2e**: https://www.bowerswilkins.com/en-us/product/over-ear-headphones/px7-s2e/300866.html
- **Pi8**: https://www.bowerswilkins.com/en-us/product/wireless-earbuds/pi8-mclaren/301045.html
- **Pi7 S2**: https://www.bowerswilkins.com/en-us/product/wireless-earbuds/pi7-s2/300650.html

### Denon

Kimlik: BT şirket 0x0531 · USB — · ad işaretleri `denon` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.denon.com/category/shop-all-headphones/
- https://www.denon.com/en-us/product/archive-noise-canceling/ah-gc25w/137260.html
- https://www.denon.com/en-us/product/archive-noise-canceling/ah-gc30/137258.html
- https://www.denon.com/product/wireless-earbuds/perl-pro/AHC15PL.html
- https://www.denon.com/product/wireless-earbuds/perl/AHC10PL.html
- **Denon PerL Pro**: https://www.denon.com/product/wireless-earbuds/perl-pro/AHC15PL.html
- **Denon PerL**: https://www.denon.com/product/wireless-earbuds/perl/AHC10PL.html
- **Denon AH-GC30**: https://www.denon.com/en-us/product/archive-noise-canceling/ah-gc30/137258.html
- **Denon AH-GC25W**: https://www.denon.com/en-us/product/archive-noise-canceling/ah-gc25w/137260.html

### EarFun

Kimlik: BT şirket 0x0D72 · USB — · ad işaretleri `earfun` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.myearfun.com/headphones/earfun-air-pro-3-le-audio-anc-true-wireless-earbuds-black
- https://www.myearfun.com/headphones/earfun-air-pro-4-adaptive-anc-true-wireless-earbuds-glossy-white
- https://www.myearfun.com/headphones/earfun-air-pro-4-plus-hi-res-adaptive-anc-true-wireless-earbuds-black
- https://www.myearfun.com/headphones/earfun-free-pro-3-hi-res-anc-true-wireless-earbuds-white
- https://www.myearfun.com/headphones/earfun-tune-pro-hi-res-wireless-headphone-black
- https://www.myearfun.com/headphones/earfun-wave-life-hybrid-anc-wireless-headphones-black
- **EarFun Air Pro 4**: https://www.myearfun.com/headphones/earfun-air-pro-4-adaptive-anc-true-wireless-earbuds-glossy-white
- **EarFun Air Pro 4+**: https://www.myearfun.com/headphones/earfun-air-pro-4-plus-hi-res-adaptive-anc-true-wireless-earbuds-black
- **EarFun Air Pro 3**: https://www.myearfun.com/headphones/earfun-air-pro-3-le-audio-anc-true-wireless-earbuds-black
- **EarFun Free Pro 3**: https://www.myearfun.com/headphones/earfun-free-pro-3-hi-res-anc-true-wireless-earbuds-white
- **EarFun Tune Pro**: https://www.myearfun.com/headphones/earfun-tune-pro-hi-res-wireless-headphone-black
- **EarFun Wave Life**: https://www.myearfun.com/headphones/earfun-wave-life-hybrid-anc-wireless-headphones-black

### Edifier

Kimlik: BT şirket 0x07E0 · USB — · ad işaretleri `edifier`, `stax spirit` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://edifier-online.com/products/es850nb-active-noise-cancelling-headphones
- https://edifier-online.com/products/stax-spirit-s5-wireless-planar-magnetic-headphones
- https://edifier-online.com/products/w820nb-plus-gen-2-wireless-over-ear-noise-cancelling-headphones
- https://edifier-online.com/products/w830nb-wireless-over-ear-headphones-with-active-noise-cancellation
- https://edifier-online.com/products/wh700nb-pro-wireless-active-noise-cancellation-over-ear-headphones
- https://edifier-online.com/products/wh950nb-gen2-noise-cancellation-headphones
- **Edifier W830NB**: https://edifier-online.com/products/w830nb-wireless-over-ear-headphones-with-active-noise-cancellation
- **Edifier W820NB Plus Gen 2**: https://edifier-online.com/products/w820nb-plus-gen-2-wireless-over-ear-noise-cancelling-headphones
- **Edifier WH950NB Gen2**: https://edifier-online.com/products/wh950nb-gen2-noise-cancellation-headphones
- **Edifier WH700NB Pro**: https://edifier-online.com/products/wh700nb-pro-wireless-active-noise-cancellation-over-ear-headphones
- **Edifier ES850NB**: https://edifier-online.com/products/es850nb-active-noise-cancelling-headphones
- **Edifier Stax Spirit S5**: https://edifier-online.com/products/stax-spirit-s5-wireless-planar-magnetic-headphones

### final

Kimlik: BT şirket — · USB — · ad işaretleri `final ze`, `final ux`, `ze8000`, `ze3000` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://final-inc.com/products/ux3000-jp
- https://final-inc.com/products/ux5000-jp
- https://final-inc.com/products/ze3000-sv-jp
- https://final-inc.com/products/ze8000-jp
- https://final-inc.com/products/ze8000mk2-jp
- https://snext-final.com/en/products/detail/ZE3000
- **final ZE8000 MK2**: https://final-inc.com/products/ze8000mk2-jp
- **final ZE8000**: https://final-inc.com/products/ze8000-jp
- **final ZE3000**: https://snext-final.com/en/products/detail/ZE3000
- **final ZE3000 SV**: https://final-inc.com/products/ze3000-sv-jp
- **final UX3000**: https://final-inc.com/products/ux3000-jp
- **final UX5000**: https://final-inc.com/products/ux5000-jp

### Focal

Kimlik: BT şirket — · USB — · ad işaretleri `focal bathys`, `bathys` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://www.focal.com/products/bathys
- https://www.focal.com/products/bathys-mg
- **Focal Bathys**: https://www.focal.com/products/bathys
- **Focal Bathys MG**: https://www.focal.com/products/bathys-mg

### Grado

Kimlik: BT şirket — · USB — · ad işaretleri `grado` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://gradolabs.com/products/gw200
- **Grado GW200**: https://gradolabs.com/products/gw200

### Haylou

Kimlik: BT şirket — · USB — · ad işaretleri `haylou` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://www.haylou.com/products/haylou-flowbuds-n50
- https://www.haylou.com/products/haylou-flowbuds-n55
- https://www.haylou.com/products/haylou-s30-anc-headphones
- https://www.haylou.com/products/haylou-s35-anc
- https://www.haylou.com/products/haylou-s40
- https://www.haylou.com/products/haylou-w1-anc-tws-earbuds
- **HAYLOU S40**: https://www.haylou.com/products/haylou-s40
- **HAYLOU S35 ANC**: https://www.haylou.com/products/haylou-s35-anc
- **HAYLOU S30**: https://www.haylou.com/products/haylou-s30-anc-headphones
- **HAYLOU Flowbuds N55**: https://www.haylou.com/products/haylou-flowbuds-n55
- **HAYLOU Flowbuds N50**: https://www.haylou.com/products/haylou-flowbuds-n50
- **HAYLOU W1 ANC**: https://www.haylou.com/products/haylou-w1-anc-tws-earbuds

### HONOR

Kimlik: BT şirket 0x09C6 · USB — · ad işaretleri `honor earbuds`, `honor choice` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.honor.com/global/audio/honor-earbuds-3-pro/spec/
- https://www.honor.com/global/audio/honor-earbuds-4/spec/
- https://www.honor.com/global/audio/honor-earbuds-clip/spec/
- https://www.honor.com/global/audio/honor-earbuds-open/spec/
- https://www.honor.com/global/audio/honor-earbuds-x10-pro/spec/
- **HONOR Earbuds 4**: https://www.honor.com/global/audio/honor-earbuds-4/spec/
- **HONOR Earbuds 3 Pro**: https://www.honor.com/global/audio/honor-earbuds-3-pro/spec/
- **HONOR Earbuds X10 Pro**: https://www.honor.com/global/audio/honor-earbuds-x10-pro/spec/
- **HONOR Earbuds Clip**: https://www.honor.com/global/audio/honor-earbuds-clip/spec/
- **HONOR Earbuds Open**: https://www.honor.com/global/audio/honor-earbuds-open/spec/

### HyperX

Kimlik: BT şirket — · USB — · ad işaretleri `hyperx`, `cirro buds` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://hyperx.com/products/hyperx-cloud-alpha-2-wireless-gaming-headset
- https://hyperx.com/products/hyperx-cloud-flight-2-wireless-gaming-headset
- https://hyperx.com/products/hyperx-cloud-iii-s-wireless-gaming-headset
- https://row.hyperx.com/products/hyperx-cirro-buds-pro-true-wireless-earbuds
- **HyperX Cloud III S Wireless**: https://hyperx.com/products/hyperx-cloud-iii-s-wireless-gaming-headset
- **HyperX Cloud Alpha 2 Wireless**: https://hyperx.com/products/hyperx-cloud-alpha-2-wireless-gaming-headset
- **HyperX Cloud Flight 2 Wireless**: https://hyperx.com/products/hyperx-cloud-flight-2-wireless-gaming-headset
- **HyperX Cirro Buds Pro**: https://row.hyperx.com/products/hyperx-cirro-buds-pro-true-wireless-earbuds

### JLab

Kimlik: BT şirket 0x0CE9 · USB — · ad işaretleri `jlab`, `jbuds`, `epic pods`, `epic lux`, `epic sport` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.jlab.com/products/epic-lux-lab-edition-anc-over-ear-headphones-black
- https://www.jlab.com/products/epic-pods-anc-true-wireless-earbuds-black
- https://www.jlab.com/products/epic-sport-anc-3-true-wireless-earbuds-black
- https://www.jlab.com/products/jbuds-lux-anc-headphones-navy
- https://www.jlab.com/products/jbuds-mini-anc-true-wireless-earbuds-blue
- https://www.jlab.com/products/jbuds-pods-anc-true-wireless-earbuds-black
- **JLab JBuds Lux ANC**: https://www.jlab.com/products/jbuds-lux-anc-headphones-navy
- **JLab JBuds Mini ANC**: https://www.jlab.com/products/jbuds-mini-anc-true-wireless-earbuds-blue
- **JLab JBuds Pods ANC**: https://www.jlab.com/products/jbuds-pods-anc-true-wireless-earbuds-black
- **JLab Epic Pods ANC**: https://www.jlab.com/products/epic-pods-anc-true-wireless-earbuds-black
- **JLab Epic Sport ANC 3**: https://www.jlab.com/products/epic-sport-anc-3-true-wireless-earbuds-black
- **JLab Epic Lux Lab Edition ANC**: https://www.jlab.com/products/epic-lux-lab-edition-anc-over-ear-headphones-black

### LG

Kimlik: BT şirket 0x00C4 · USB — · ad işaretleri `tone free`, `lg tone` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.lg.com/au/wireless-earbuds/tone-free/tone-t90s-black/
- https://www.lg.com/us/wireless-headphones/lg-t90S-black-tone-free-earbuds
- https://www.lg.com/us/wireless-headphones/lg-t90q-black-tone-free-earbuds
- https://www.lg.com/us/wireless-headphones/lg-tone-fp9-black-tone-free-earbuds
- **LG TONE Free T90S**: https://www.lg.com/au/wireless-earbuds/tone-free/tone-t90s-black/

### Logitech

Kimlik: BT şirket 0x01DA · USB — · ad işaretleri `logitech`, `logi zone`, `zone vibe` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.logitech.com/assets/66237/logitech-zone-vibe-100-setup-guide.pdf
- https://www.logitech.com/en-us/business/shop/p/zone-vibe-wireless
- https://www.logitech.com/en-us/shop/p/zone-300-wireless-headset
- https://www.logitech.com/en-us/shop/p/zone-vibe-100-refurbished
- https://www.logitechg.com/en-us/shop/p/g735-wireless-bluetooth-headset
- **Logitech Zone Vibe Wireless**: https://www.logitech.com/en-us/business/shop/p/zone-vibe-wireless
- **Logitech Zone Vibe 100**: https://www.logitech.com/en-us/shop/p/zone-vibe-100-refurbished · https://www.logitech.com/assets/66237/logitech-zone-vibe-100-setup-guide.pdf
- **Logitech Zone 300**: https://www.logitech.com/en-us/shop/p/zone-300-wireless-headset
- **Logitech G735**: https://www.logitechg.com/en-us/shop/p/g735-wireless-bluetooth-headset

### Master & Dynamic

Kimlik: BT şirket 0x099A · USB — · ad işaretleri `master dynamic` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.masterdynamic.com/products/mg20-wireless-gaming-headphones
- https://www.masterdynamic.com/products/mh40-wireless-over-ear-headphones-v2
- https://www.masterdynamic.com/products/mw08-sport-active-noise-cancelling-true-wireless-earphones
- https://www.masterdynamic.com/products/mw09
- https://www.masterdynamic.com/products/mw50-wireless-on-and-over-ear-headphones
- https://www.masterdynamic.com/products/mw75-active-noise-cancelling-wireless-headphones
- **MW75**: https://www.masterdynamic.com/products/mw75-active-noise-cancelling-wireless-headphones
- **MW09**: https://www.masterdynamic.com/products/mw09
- **MW08 Sport**: https://www.masterdynamic.com/products/mw08-sport-active-noise-cancelling-true-wireless-earphones
- **MH40 Wireless**: https://www.masterdynamic.com/products/mh40-wireless-over-ear-headphones-v2
- **MG20**: https://www.masterdynamic.com/products/mg20-wireless-gaming-headphones
- **MW50+**: https://www.masterdynamic.com/products/mw50-wireless-on-and-over-ear-headphones

### Microsoft Surface

Kimlik: BT şirket 0x0006 · USB — · ad işaretleri `surface headphones`, `surface earbuds` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://learn.microsoft.com/en-us/surface/surface-headphones
- https://www.microsoft.com/en-us/d/product/8sv14cf5hpmj
- https://www.microsoft.com/en-us/p/surface-headphones-2/8wq0bsx7g523
- **Surface Headphones 2**: https://www.microsoft.com/en-us/p/surface-headphones-2/8wq0bsx7g523
- **Surface Headphones 2+**: https://learn.microsoft.com/en-us/surface/surface-headphones
- **Surface Earbuds**: https://www.microsoft.com/en-us/d/product/8sv14cf5hpmj

### Moondrop

Kimlik: BT şirket — · USB — · ad işaretleri `moondrop` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://moondroplab.com/cn/products/edge
- https://moondroplab.com/cn/products/space-travel
- https://moondroplab.com/en/products/golden-ages
- https://moondroplab.com/en/products/golden-ages-2
- **Moondrop Golden Ages**: https://moondroplab.com/en/products/golden-ages
- **Moondrop Golden Ages 2**: https://moondroplab.com/en/products/golden-ages-2
- **Moondrop Space Travel**: https://moondroplab.com/cn/products/space-travel
- **Moondrop EDGE**: https://moondroplab.com/cn/products/edge

### Motorola

Kimlik: BT şirket — · USB — · ad işaretleri `moto buds`, `motorola` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://www.motorola.com/us/en/p/motoaccessories/moto-buds-loop/pg38c07168
- **moto buds loop**: https://www.motorola.com/us/en/p/motoaccessories/moto-buds-loop/pg38c07168

### Noise

Kimlik: BT şirket — · USB — · ad işaretleri `noise master`, `noise airwave`, `noise buds`, `noise air buds` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://www.gonoise.com/products/noise-air-buds-pro-6-earbuds
- https://www.gonoise.com/products/noise-airwave-max-5-headphone
- https://www.gonoise.com/products/noise-airwave-max-6-headphone
- https://www.gonoise.com/products/noise-master-buds-2-truly-wireless-bluetooth-earbuds
- https://www.gonoise.com/products/noise-master-buds-max-wireless-headphone
- https://www.gonoise.com/products/noise-master-buds-truly-wireless-earbuds
- **Noise Master Buds**: https://www.gonoise.com/products/noise-master-buds-truly-wireless-earbuds
- **Noise Master Buds 2**: https://www.gonoise.com/products/noise-master-buds-2-truly-wireless-bluetooth-earbuds
- **Noise Master Buds Max**: https://www.gonoise.com/products/noise-master-buds-max-wireless-headphone
- **Noise Airwave Max 5**: https://www.gonoise.com/products/noise-airwave-max-5-headphone
- **Noise Airwave Max 6**: https://www.gonoise.com/products/noise-airwave-max-6-headphone
- **Noise Air Buds Pro 6**: https://www.gonoise.com/products/noise-air-buds-pro-6-earbuds

### OPPO

Kimlik: BT şirket 0x079A · USB — · ad işaretleri `oppo` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.oppo.com/en/accessories/enco-air4-pro/specs/
- https://www.oppo.com/en/accessories/enco-x3i/specs/
- https://www.oppo.com/en/newsroom/press/oppo-enco-x3s-earbuds/
- https://www.oppo.com/en/newsroom/press/oppo-launches-enco-air5/
- https://www.oppo.com/en/newsroom/press/oppo-launches-enco-clip2/
- https://www.oppo.com/en/newsroom/press/oppo-launches-enco-x4-with-dynaudio-co-tuned-acoustic-system/
- **OPPO Enco X4**: https://www.oppo.com/en/newsroom/press/oppo-launches-enco-x4-with-dynaudio-co-tuned-acoustic-system/
- **OPPO Enco X3s**: https://www.oppo.com/en/newsroom/press/oppo-enco-x3s-earbuds/
- **OPPO Enco X3i**: https://www.oppo.com/en/accessories/enco-x3i/specs/
- **OPPO Enco Air5**: https://www.oppo.com/en/newsroom/press/oppo-launches-enco-air5/
- **OPPO Enco Air4 Pro**: https://www.oppo.com/en/accessories/enco-air4-pro/specs/
- **OPPO Enco Clip2**: https://www.oppo.com/en/newsroom/press/oppo-launches-enco-clip2/

### Philips

Kimlik: BT şirket — · USB — · ad işaretleri `philips` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://www.philips.co.uk/c-p/TAH8506BK_00/wireless-headphones
- https://www.usa.philips.com/c-p/TAH9505BK_00/over-ear-wireless-headphones
- https://www.usa.philips.com/c-p/TAT8506BK_00/true-wireless-headphones
- **Philips TAH9505**: https://www.usa.philips.com/c-p/TAH9505BK_00/over-ear-wireless-headphones
- **Philips TAH8506**: https://www.philips.co.uk/c-p/TAH8506BK_00/wireless-headphones
- **Philips TAT8506**: https://www.usa.philips.com/c-p/TAT8506BK_00/true-wireless-headphones

### Poly (Plantronics)

Kimlik: BT şirket 0x0055 · USB — · ad işaretleri `poly voyager`, `plantronics`, `voyager` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.hp.com/emea_middle_east-en/poly/headsets/bluetooth-headsets-and-earbuds/voyager-surround-series.html
- https://www.hp.com/us-en/poly/headsets/bluetooth-headsets-and-earbuds/voyager-focus-2.html
- https://www.hp.com/us-en/poly/headsets/bluetooth-headsets-and-earbuds/voyager-free-60.html
- **Poly Voyager Free 60**: https://www.hp.com/us-en/poly/headsets/bluetooth-headsets-and-earbuds/voyager-free-60.html
- **Poly Voyager Surround 80**: https://www.hp.com/emea_middle_east-en/poly/headsets/bluetooth-headsets-and-earbuds/voyager-surround-series.html
- **Poly Voyager Focus 2**: https://www.hp.com/us-en/poly/headsets/bluetooth-headsets-and-earbuds/voyager-focus-2.html

### QCY

Kimlik: BT şirket — · USB — · ad işaretleri `melobuds` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://www.qcy.com/products/melobuds-a30
- https://www.qcy.com/products/melobuds-n65
- https://www.qcy.com/products/qcy-melobuds-n50
- https://www.qcy.com/products/qcy-melobuds-n60
- https://www.qcy.com/products/qcy-melobuds-n70
- https://www.qcy.com/products/qcy-melobuds-pro
- **QCY MeloBuds N70**: https://www.qcy.com/products/qcy-melobuds-n70
- **QCY MeloBuds N65**: https://www.qcy.com/products/melobuds-n65
- **QCY MeloBuds N60**: https://www.qcy.com/products/qcy-melobuds-n60
- **QCY MeloBuds N50**: https://www.qcy.com/products/qcy-melobuds-n50
- **QCY MeloBuds A30**: https://www.qcy.com/products/melobuds-a30
- **QCY MeloBuds Pro**: https://www.qcy.com/products/qcy-melobuds-pro

### Razer

Kimlik: BT şirket 0x068E · USB — · ad işaretleri `razer`, `blackshark`, `barracuda` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.razer.com/gaming-headsets/razer-barracuda
- https://www.razer.com/gaming-headsets/razer-barracuda-pro
- https://www.razer.com/gaming-headsets/razer-barracuda-x-chroma
- https://www.razer.com/gaming-headsets/razer-blackshark-v3-pro
- https://www.razer.com/gaming-headsets/razer-kraken-v4-pro
- **Razer BlackShark V3 Pro**: https://www.razer.com/gaming-headsets/razer-blackshark-v3-pro
- **Razer Kraken V4 Pro**: https://www.razer.com/gaming-headsets/razer-kraken-v4-pro
- **Razer Barracuda**: https://www.razer.com/gaming-headsets/razer-barracuda
- **Razer Barracuda X Chroma**: https://www.razer.com/gaming-headsets/razer-barracuda-x-chroma
- **Razer Barracuda Pro**: https://www.razer.com/gaming-headsets/razer-barracuda-pro

### realme

Kimlik: BT şirket 0x08A4 · USB — · ad işaretleri `realme` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://www.realme.com/global/more-products/realme-buds-air-6-pro
- https://www.realme.com/global/realme-buds-air-pro
- https://www.realme.com/in/realme-buds-air-5
- https://www.realme.com/in/realme-buds-air-5-pro
- https://www.realme.com/in/realme-buds-air-6
- https://www.realme.com/in/realme-buds-t300
- **realme Buds Air7 Pro**: https://www.realme.com/global/more-products/realme-buds-air-7-pro
- **realme Buds Air 6 Pro**: https://www.realme.com/global/more-products/realme-buds-air-6-pro
- **realme Buds Air 6**: https://www.realme.com/in/realme-buds-air-6
- **realme Buds Air 5 Pro**: https://www.realme.com/in/realme-buds-air-5-pro
- **realme Buds Air 5**: https://www.realme.com/in/realme-buds-air-5
- **realme Buds T300**: https://www.realme.com/in/realme-buds-t300
- **realme Buds Air Pro**: https://www.realme.com/global/realme-buds-air-pro

### Shokz

Kimlik: BT şirket 0x0CAC · USB — · ad işaretleri `shokz`, `openrun`, `openfit`, `opendots`, `opencomm`, `openswim` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://shokz.com/products/opencomm2-2025-upgrade
- https://shokz.com/products/opendots-2
- https://shokz.com/products/openfit-pro
- https://shokz.com/products/openfit2
- https://shokz.com/products/openfit2plus
- https://shokz.com/products/openrunpro2
- **OpenFit Pro**: https://shokz.com/products/openfit-pro
- **OpenFit 2+**: https://shokz.com/products/openfit2plus
- **OpenFit 2**: https://shokz.com/products/openfit2
- **OpenDots 2**: https://shokz.com/products/opendots-2
- **OpenRun Pro 2**: https://shokz.com/products/openrunpro2
- **OpenComm2 (2025)**: https://shokz.com/products/opencomm2-2025-upgrade

### SoundPEATS

Kimlik: BT şirket — · USB — · ad işaretleri `soundpeats` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://soundpeats.com/products/air5-pro-plus-tws-earbuds-xmems-10mm-drivers-hi-res-audio-ldac-aptx-lossless
- https://soundpeats.com/products/air6-hs-semi-in-ear-earbuds
- https://soundpeats.com/products/cc3-pro
- https://soundpeats.com/products/clip1
- https://soundpeats.com/products/cove-pro-over-ear-headphones-56db-adaptive-anc-headphones-with-95h-playtime-7-mic-ai-enc
- https://soundpeats.com/products/uu2-clip-on-earbuds
- **SoundPEATS Air5 Pro+**: https://soundpeats.com/products/air5-pro-plus-tws-earbuds-xmems-10mm-drivers-hi-res-audio-ldac-aptx-lossless
- **SoundPEATS CC3 Pro**: https://soundpeats.com/products/cc3-pro
- **SoundPEATS UU2**: https://soundpeats.com/products/uu2-clip-on-earbuds
- **SoundPEATS Clip1**: https://soundpeats.com/products/clip1
- **SoundPEATS Cove Pro**: https://soundpeats.com/products/cove-pro-over-ear-headphones-56db-adaptive-anc-headphones-with-95h-playtime-7-mic-ai-enc
- **SoundPEATS Air6 HS**: https://soundpeats.com/products/air6-hs-semi-in-ear-earbuds

### TOZO

Kimlik: BT şirket — · USB — · ad işaretleri `tozo` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://www.tozostore.com/products/golden-x1
- https://www.tozostore.com/products/openorb
- https://www.tozostore.com/products/openreal
- https://www.tozostore.com/products/openwear
- **TOZO Golden X1**: https://www.tozostore.com/products/golden-x1
- **TOZO OpenWear**: https://www.tozostore.com/products/openwear
- **TOZO OpenOrb**: https://www.tozostore.com/products/openorb
- **TOZO OpenReal**: https://www.tozostore.com/products/openreal

### UGREEN

Kimlik: BT şirket 0x0FA6 · USB — · ad işaretleri `ugreen`, `hitune`, `clipbuds` · resmî TR terim: 0 · açık kontrol spesifikasyonu: yok

- https://bitbucket.org/bluetooth-SIG/public/raw/main/assigned_numbers/company_identifiers/company_identifiers.yaml
- https://us.ugreen.com/products/hitune-max-5c-bluetooth-headphones-over-ear-noise-canceling-hi-res
- https://us.ugreen.com/products/ugreen-clipbuds-pro2-open-ear-earbuds
- https://www.ugreen.com/products/au-45785
- **UGREEN HiTune Max5c**: https://us.ugreen.com/products/hitune-max-5c-bluetooth-headphones-over-ear-noise-canceling-hi-res
- **UGREEN ClipBuds Pro 2**: https://us.ugreen.com/products/ugreen-clipbuds-pro2-open-ear-earbuds

<!-- END brand-catalog -->
