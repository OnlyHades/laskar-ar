# Laskar AR

Game tembak AR untuk Android dan iPhone. Senjata 3D muncul di atas gambar kamera, dan pemain saling berhadapan di dunia nyata.
Dibuat oleh Amaury Studio's.

- **Main:** 1 lawan 1 sampai 4 lawan 4 lewat Wi-Fi yang sama atau hotspot, tanpa internet; Android dan iPhone bisa bermain bersama
- **Latihan:** menembak drone sendirian
- **Isi:** 16 senjata, granat, flashbang, dan granat asap
- **Syarat:** Android 9 ke atas, atau iPhone XS/XR ke atas dengan iOS 15 ke atas

APK dan IPA uji ada di halaman **Releases**. Cara memasang di iPhone: [ios/PASANG-DI-IPHONE.md](ios/PASANG-DI-IPHONE.md).

## Susunan folder

| Folder | Isi |
|---|---|
| `game` | Permainan (Godot 4.8, GDScript, shader, aset jadi) |
| `aplikasi` | Aplikasi Android (Kotlin): kamera, sensor, pendeteksi orang, lampu flash |
| `ios` | Kode iPhone (Objective-C++): kamera, sensor, pencari orang, lampu flash, dan skrip bangunnya |
| `model` | Skrip Blender pembuat senjata, tangan, dan drone |
| `efek`, `suara`, `merek` | Skrip pembuat efek, suara, logo, dan ikon |
| `alat` | Skrip uji dan pemeriksa APK |

## Membangun

Skrip PowerShell mencari alat di folder `alat`. Alat ini tidak ikut diunggah, jadi unduh dulu:

| Folder | Isi |
|---|---|
| `alat\godot` | Godot 4.8 stable untuk Windows |
| `alat\jdk` | JDK |
| `alat\sdk` | Android SDK, platform 36 |
| `alat\gradle` | Gradle 9.7.1 |

Lalu buat kunci uji sendiri di `aplikasi\kunci-uji\uji.keystore` (alias dan kata sandinya ada di `aplikasi\app\build.gradle.kts`). APK dari kunci lain tidak bisa menimpa APK yang sudah terpasang.

```powershell
.\siapkan.ps1
.\bangun.ps1 testDebugUnitTest assembleRelease -PsemuaCpu
```

Untuk membuat ulang model tangan dan prajurit, taruh Blender Studio Human Base Meshes 1.4.1 di `model\sumber\manusia`.

### iPhone

Tidak perlu Mac. Buka **Actions > iPhone > Run workflow** di GitHub:

- `proyek`: membuat proyek Xcode di Linux
- `ipa`: membangun aplikasi tanpa tanda tangan; isi tag rilis untuk menaruh berkasnya di sana
- `tiruan`: menguji di iPhone tiruan dengan rekaman kamera, lalu bertanding melawan versi bukan iPhone

Menit Mac dibatasi jatah gratis GitHub, jadi alur ini tidak jalan sendiri.

## Karya pihak lain

- Godot Engine dan godot-cpp (MIT)
- Google MediaPipe dan EfficientDet-Lite0 (Apache 2.0)
- Blender Studio Human Base Meshes (CC0), dasar model tangan dan prajurit
- Huruf Inter oleh Rasmus Andersson (SIL OFL 1.1)

Nama senjata adalah milik pemiliknya masing-masing. Game ini tidak terkait dengan pembuat senjata mana pun.
