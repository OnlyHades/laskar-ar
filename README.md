# Laskar AR

Game tembak AR untuk Android. Senjata 3D muncul di atas gambar kamera, dan pemain saling berhadapan di dunia nyata.
Dibuat oleh Amaury Studio's.

- **Main:** 1 lawan 1 sampai 4 lawan 4 lewat Wi-Fi yang sama atau hotspot, tanpa internet
- **Latihan:** menembak drone sendirian
- **Isi:** 16 senjata, granat, flashbang, dan granat asap
- **Syarat:** Android 9 ke atas

APK uji ada di halaman **Releases**.

## Susunan folder

| Folder | Isi |
|---|---|
| `game` | Permainan (Godot 4.8, GDScript, shader, aset jadi) |
| `aplikasi` | Aplikasi Android (Kotlin): kamera, sensor, pendeteksi orang, lampu flash |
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

## Karya pihak lain

- Godot Engine (MIT)
- Google MediaPipe dan EfficientDet-Lite0 (Apache 2.0)
- Blender Studio Human Base Meshes (CC0), dasar model tangan dan prajurit
- Huruf Inter oleh Rasmus Andersson (SIL OFL 1.1)

Nama senjata adalah milik pemiliknya masing-masing. Game ini tidak terkait dengan pembuat senjata mana pun.
