extends Node
## Teks dalam dua bahasa. Bahasa HP Indonesia -> Indonesia, selain itu Inggris.

var bahasa := "en"

const K := {
	# menu
	"latihan": ["TRAINING", "LATIHAN"],
	"latihan_ket": ["Shoot down drones, solo", "Tembak jatuh drone, sendirian"],
	"main": ["PLAY", "MAIN BERSAMA"],
	"main_ket": ["1v1 up to 4v4, same Wi-Fi", "1 lawan 1 sampai 4 lawan 4, satu Wi-Fi"],
	"gudang": ["ARMORY", "GUDANG SENJATA"],
	"gudang_ket": ["Choose your weapons", "Pilih senjatamu"],
	"setelan": ["SETTINGS", "SETELAN"],
	"kredit": ["CREDITS", "KREDIT"],
	"semboyan": ["AUGMENTED REALITY COMBAT", "PERTEMPURAN DI DUNIA NYATA"],
	"mempersembahkan": ["PRESENTS", "MEMPERSEMBAHKAN"],
	"oleh": ["Made by Amaury Studio's", "Dibuat oleh Amaury Studio's"],
	"kembali": ["Back", "Kembali"],
	"lanjut": ["Continue", "Lanjut"],
	"keluar": ["Leave", "Keluar"],
	"tutup": ["Close", "Tutup"],
	# gudang
	"senapan": ["Rifles", "Senapan"], "smg": ["SMG", "SMG"], "shotgun": ["Shotgun", "Shotgun"], "jitu": ["Snipers", "Jitu"], "pistol": ["Pistols", "Pistol"],
	"pakai": ["EQUIP", "PAKAI"], "terpakai": ["EQUIPPED", "TERPAKAI"],
	"kerusakan": ["Damage", "Kerusakan"], "laju": ["Fire rate", "Laju tembak"], "tepat": ["Accuracy", "Ketepatan"], "jangkau": ["Range", "Jangkauan"], "kendali": ["Control", "Kendali"],
	"utama": ["Primary", "Utama"], "kedua": ["Sidearm", "Pistol"], "lempar": ["Grenades", "Granat"],
	# setelan
	"nama": ["Player name", "Nama pemain"], "bahasa": ["Language", "Bahasa"], "suara": ["Sound", "Suara"], "musik": ["Music", "Musik"], "getar": ["Vibration", "Getar"],
	"mutu": ["Graphics", "Grafis"], "otomatis": ["Auto", "Otomatis"], "hitung_fps": ["Show FPS", "Tampilkan FPS"], "rendah": ["Low", "Rendah"], "sedang": ["Medium", "Sedang"], "tinggi": ["High", "Tinggi"],
	"kilat_pelan": ["Reduce flashes", "Kurangi kilatan"], "senter": ["Phone flash when firing", "Flash HP saat menembak"],
	"senter_awas": ["Never aim at eyes. Flashing light can trigger seizures in some people.", "Jangan arahkan ke mata. Kedipan bisa memicu kejang pada orang tertentu."],
	"kidal": ["Left-handed", "Kidal"], "nyala": ["On", "Nyala"], "mati_": ["Off", "Mati"],
	# tata letak tombol
	"tata": ["Button layout", "Tata letak tombol"], "atur": ["CUSTOMIZE", "ATUR"], "tata_judul": ["BUTTON LAYOUT", "TATA LETAK TOMBOL"],
	"tata_isi": ["Drag a button to move it. Tap it to change its size.", "Geser tombol untuk memindah. Sentuh untuk ubah ukuran."],
	"ukuran": ["Size", "Ukuran"], "semua": ["All buttons", "Semua tombol"], "pekat": ["Opacity", "Kepekatan"], "tembak_kiri": ["Left fire button", "Tombol tembak kiri"],
	"dua_jari": ["2 THUMBS", "2 JEMPOL"], "empat_jari": ["4 FINGERS", "4 JARI"], "batal": ["Cancel", "Batal"], "simpan": ["SAVE", "SIMPAN"], "tindih": ["Red buttons overlap. Move them apart.", "Tombol merah bertumpuk. Jauhkan."],
	"tb_tembak": ["Fire", "Tembak"], "tb_tembak2": ["Left fire", "Tembak kiri"], "tb_bidik": ["Aim", "Bidik"], "tb_isi": ["Reload", "Isi ulang"], "tb_granat": ["Grenade", "Granat"], "tb_kilat": ["Flashbang", "Granat kilat"], "tb_asap": ["Smoke", "Granat asap"], "tb_obat": ["Medkit", "Obat"], "tb_ganti": ["Weapons and health", "Senjata dan darah"], "tb_jeda": ["Pause", "Jeda"],
	# aman
	"aman_judul": ["PLAY SAFELY", "MAIN DENGAN AMAN"],
	"aman1": ["Play in a private, open space. Never on roads or near stairs.", "Main di tempat pribadi yang lapang. Jangan di jalan atau dekat tangga."],
	"aman2": ["Stay in one spot and turn. Don't run while looking at the screen.", "Tetap di satu tempat dan berputar. Jangan berlari sambil melihat layar."],
	"aman3": ["Only aim at people who agreed to play.", "Arahkan hanya ke orang yang setuju ikut bermain."],
	"aman4": ["Flashes and loud sounds. Stop if you feel dizzy or unwell.", "Ada kilatan dan suara keras. Berhenti kalau pusing."],
	"aman5": ["The camera picture stays on this phone.", "Gambar kamera tetap di HP ini."],
	"mengerti": ["I UNDERSTAND", "SAYA MENGERTI"],
	"izin_judul": ["CAMERA NEEDED", "PERLU KAMERA"],
	"izin_isi": ["The battlefield is the real place around you. Allow the camera to play.", "Medan perangnya adalah tempat nyata di sekitarmu. Izinkan kamera untuk bermain."],
	"izinkan": ["ALLOW CAMERA", "IZINKAN KAMERA"],
	"izin_tolak_ios": ["Camera is off. Tap the button, then turn on Camera in Settings.", "Kamera mati. Ketuk tombolnya, lalu nyalakan Kamera di Pengaturan."],
"wifi_iphone": ["On iPhone, also allow Local Network when asked, or later in Settings > Laskar AR.", "Di iPhone, izinkan juga Jaringan Lokal saat ditanya, atau nanti di Pengaturan > Laskar AR."],
"izin_tolak": ["Camera is blocked. Open phone Settings > Apps > Laskar AR > Permissions.", "Kamera ditolak. Buka Setelan HP > Aplikasi > Laskar AR > Izin."],
	# latihan
	"gelombang": ["WAVE %d", "GELOMBANG %d"], "bos": ["GUNSHIP INCOMING", "DRONE TEMPUR DATANG"], "bersih": ["WAVE CLEARED", "GELOMBANG SELESAI"],
	"hasil": ["RESULTS", "HASIL"], "skor": ["Score", "Skor"], "jatuh": ["Drones down", "Drone jatuh"], "akurasi": ["Accuracy", "Akurasi"], "terbaik": ["Best", "Terbaik"], "rekor": ["NEW RECORD", "REKOR BARU"],
	"ulang": ["PLAY AGAIN", "MAIN LAGI"], "ke_menu": ["MAIN MENU", "MENU UTAMA"], "gugur": ["YOU WERE SHOT DOWN", "KAMU GUGUR"],
	"cari_drone": ["Turn around: drones circle you", "Putar badan: drone mengitarimu"],
	"miring": ["Tilt the phone to lean and dodge", "Miringkan HP untuk menghindar"],
	"jeda": ["PAUSED", "JEDA"],
	# lobi
	"buat": ["CREATE ROOM", "BUAT RUANG"], "gabung": ["JOIN ROOM", "GABUNG RUANG"], "kode": ["Room code", "Kode ruang"], "masukkan_kode": ["Enter code", "Masukkan kode"],
	"cari_ruang": ["Looking for rooms on this Wi-Fi…", "Mencari ruang di Wi-Fi ini…"], "wifi_sama": ["All phones must use the same Wi-Fi or one phone's hotspot. No internet needed.", "Semua HP harus di Wi-Fi yang sama atau hotspot salah satu HP. Tidak perlu internet."],
	"tim": ["TEAM", "TIM"], "bebas": ["FREE FOR ALL", "BEBAS"], "eliminasi": ["ELIMINATION", "ELIMINASI"],
	"tim_ket": ["Up to 4v4. First to 25 wins.", "Sampai 4 lawan 4. 25 poin menang."], "bebas_ket": ["Everyone for themselves. First to 15.", "Semua saling lawan. 15 poin menang."], "eliminasi_ket": ["One life per round. First to 4 rounds.", "Satu nyawa tiap ronde. 4 ronde menang."],
	"merah": ["RED", "MERAH"], "biru": ["BLUE", "BIRU"], "siap": ["READY", "SIAP"], "belum": ["Not ready", "Belum siap"], "mulai": ["START MATCH", "MULAI"], "tunggu_tuan": ["Waiting for the host…", "Menunggu tuan rumah…"], "tunggu_siap": ["Waiting for everyone to be ready", "Menunggu semua siap"], "perlu_dua": ["Need at least 2 players", "Perlu paling sedikit 2 pemain"], "tim_kosong": ["Both teams need a player", "Kedua tim harus ada pemainnya"],
	"tuan": ["HOST", "TUAN"], "pindah": ["Change team", "Pindah tim"], "ruang_penuh": ["The room is full", "Ruang sudah penuh"], "beda_versi": ["Different game version", "Versi permainan berbeda"], "tak_ketemu": ["Room not found. Check the code and Wi-Fi.", "Ruang tidak ketemu. Periksa kode dan Wi-Fi."], "putus": ["Connection lost", "Sambungan terputus"], "sedang_main": ["A match is running", "Pertandingan sedang berjalan"], "menyambung": ["Connecting…", "Menyambung…"], "tak_wifi": ["Connect to Wi-Fi or turn on a hotspot first", "Sambungkan Wi-Fi atau nyalakan hotspot dulu"],
	# kunci pemain
	"kunci_judul": ["LOCK PLAYERS", "KUNCI PEMAIN"], "kunci_isi": ["Stand in your spots. Aim at %s and press fire.", "Berdiri di tempatmu. Arahkan ke %s lalu tekan tembak."], "kunci_lawan": ["ENEMY", "LAWAN"], "kunci_kawan": ["TEAMMATE", "KAWAN"], "kunci_tunggu": ["Waiting for other players (%d/%d)", "Menunggu pemain lain (%d/%d)"], "kunci_tak_ada": ["No person found there", "Tidak ada orang di situ"], "kunci_ulang": ["RE-LOCK", "KUNCI ULANG"], "ayo": ["FIGHT!", "SERANG!"],
	# permainan
	"kosong": ["RELOAD", "ISI ULANG"], "habis": ["NO AMMO", "PELURU HABIS"], "kepala": ["HEADSHOT", "KENA KEPALA"], "tumbang": ["%s DOWN", "%s TUMBANG"], "ditembak": ["Shot by %s", "Ditembak %s"], "kembali_dlm": ["Back in %d", "Kembali dalam %d"], "lihat": ["Wait for the next round", "Tunggu ronde berikutnya"], "menang": ["VICTORY", "MENANG"], "kalah": ["DEFEAT", "KALAH"], "seri": ["DRAW", "SERI"], "ronde": ["ROUND %d", "RONDE %d"], "bunuh": ["Kills", "Tumbang"], "mati": ["Deaths", "Gugur"], "kawan_kena": ["Teammate!", "Kawan sendiri!"], "waktu_habis": ["TIME UP", "WAKTU HABIS"], "granat_awas": ["GRENADE!", "GRANAT!"],
	"obat": ["Healing…", "Mengobati…"],
	# kredit
	"kredit_isi": ["Game design, weapons, sound and code:\nAmaury Studio's\n\nHand and soldier model base: Blender Studio Human Base Meshes (CC0)\nGame engine: Godot Engine (MIT)\nPerson detection: Google MediaPipe, EfficientDet-Lite0 (Apache 2.0)\nFont: Inter by Rasmus Andersson (OFL)\n\nAll weapon models, textures, sounds and effects were made for this game.\nWeapon names belong to their owners. This game is not linked to any weapon maker.", "Rancangan, senjata, suara, dan kode:\nAmaury Studio's\n\nDasar model tangan dan prajurit: Blender Studio Human Base Meshes (CC0)\nMesin permainan: Godot Engine (MIT)\nPendeteksi orang: Google MediaPipe, EfficientDet-Lite0 (Apache 2.0)\nHuruf: Inter oleh Rasmus Andersson (OFL)\n\nSemua model senjata, tekstur, suara, dan efek dibuat untuk permainan ini.\nNama senjata milik pemiliknya masing-masing. Permainan ini tidak terkait dengan pembuat senjata mana pun."],
}


func _init() -> void:
	bahasa = "id" if OS.get_locale_language() == "id" else "en"


func k(kunci: String, isi: Variant = null) -> String:
	var p: Array = K.get(kunci, [kunci, kunci])
	var s: String = p[1 if bahasa == "id" else 0]
	return s if isi == null else s % isi
