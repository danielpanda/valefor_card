# Valefor Card

Aplikasi Flutter untuk membaca dan menyimpan data kartu RFID/NFC ke perangkat HP.

## Fitur

- Scan kartu RFID/NFC menggunakan NFC di HP
- Simpan multiple kartu dengan nama custom
- Lihat detail kartu (UID, tipe, tanggal ditambahkan)
- Set kartu aktif
- Copy UID ke clipboard

## Tipe Kartu yang Didukung

- Mifare Classic
- Mifare Ultralight
- NFC-A / NFC-B / NFC-F / NFC-V
- ISO-DEP
- ISO 15693 / ISO 7816

## Limitasi

**Aplikasi ini TIDAK bisa menggantikan kartu fisik untuk tap ke gerbang/access control.**

Alasannya:
- HP hanya bisa membaca (READ) UID dari kartu
- Untuk "menggantikan" kartu, HP perlu melakukan Host Card Emulation (HCE)
- HCE menggunakan UID HP sendiri, bukan UID kartu yang di-clone
- Kebanyakan sistem access control memvalidasi berdasarkan UID hardware

Aplikasi ini berguna untuk:
- Backup/dokumentasi UID kartu
- Identifikasi kartu mana yang mana
- Membaca informasi dari NFC tags

## Requirements

- Android: Perangkat dengan NFC
- iOS: iPhone 7 atau lebih baru (iOS 13+)

## Setup

```bash
flutter pub get
flutter run
```

## Permissions

### Android
NFC permission sudah dikonfigurasi di `AndroidManifest.xml`

### iOS
NFC usage description sudah ditambahkan di `Info.plist`

Untuk iOS, pastikan menambahkan NFC capability di Xcode:
1. Buka `ios/Runner.xcworkspace` di Xcode
2. Pilih Runner target > Signing & Capabilities
3. Tambahkan "Near Field Communication Tag Reading"
