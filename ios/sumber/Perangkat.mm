#include "Perangkat.h"

#include "Hitung.h"
#import "PencariOrang.h"

#import <AVFoundation/AVFoundation.h>
#import <CoreHaptics/CoreHaptics.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreMotion/CoreMotion.h>
#import <CoreVideo/CoreVideo.h>
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#include <TargetConditionals.h>
#include <arpa/inet.h>
#include <ifaddrs.h>
#include <net/if.h>

#include <atomic>
#include <string>

__asm__(".linker_option \"-framework\", \"AVFoundation\"");
__asm__(".linker_option \"-framework\", \"CoreHaptics\"");
__asm__(".linker_option \"-framework\", \"CoreMedia\"");
__asm__(".linker_option \"-framework\", \"CoreMotion\"");
__asm__(".linker_option \"-framework\", \"CoreVideo\"");
__asm__(".linker_option \"-framework\", \"Foundation\"");
__asm__(".linker_option \"-framework\", \"UIKit\"");

using laskar::Arah;

namespace laskar {

constexpr int LEBAR_CARI = 640;
constexpr int TINGGI_CARI = 360;
constexpr double JEDA_CARI = 0.06;
constexpr double JEDA_ZOOM = 0.10; // perbesaran lensa baru terlihat di gambar sesaat setelah diminta
constexpr double PEMBACAAN = 0.016; // perkiraan lama sensor membaca satu gambar dari atas ke bawah

/// Jam yang sama dengan cap waktu kamera dan sensor gerak.
static double sekarang() {
	return CMTimeGetSeconds(CMClockGetTime(CMClockGetHostTimeClock()));
}

struct Bingkai {
	int lebar = 0;
	int tinggi = 0;
	std::vector<uint8_t> y;
	std::vector<uint8_t> uv;
	Arah arah{ 0, 0, 0, 1 };
	int nomor = 0;
	int putar = 0;
	float sudut = 65;
	float zoom = 1;
	float terang = 0;
	float tunda = 0;
};

/// Bagian yang dipakai bersama oleh utas permainan, kamera, sensor, dan pencari orang.
struct Mesin {
	RiwayatArah riwayat;
	std::mutex kunci;
	std::array<float, 3> putaran{};

	std::array<std::shared_ptr<Bingkai>, 4> kolam;
	std::shared_ptr<Bingkai> siap;
	std::shared_ptr<Bingkai> dipinjam;
	int nomor = 0;

	std::atomic<bool> terbalik{ false };
	std::atomic<float> sudut{ 65 };
	std::atomic<double> pencahayaan{ 0.012 };
	std::atomic<float> zoom_diminta{ 1 };
	std::atomic<double> zoom_sejak{ 0 };
	float zoom_berlaku = 1;

	std::atomic<bool> cari_nyala{ false };
	std::atomic<bool> cari_jalan{ false }; // pencarian terakhir berhasil
	std::atomic<bool> sibuk{ false };
	std::atomic<double> cari_lagi{ 0 };
	int giliran = 0;
	int nomor_hasil = 0;
	std::vector<float> hasil;
	CVPixelBufferRef lukisan = nullptr;
	dispatch_queue_t antre_cari = dispatch_queue_create("laskar.cari", dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_DEFAULT, 0));

	~Mesin() {
		dispatch_sync(antre_cari, ^{
		});
		CVPixelBufferRelease(lukisan);
	}

	void catat_gerak(double t, Arah q, const std::array<float, 3> &laju, const std::array<float, 3> &berat);
	void terima(CVPixelBufferRef g, double t);
	void cari(const Bingkai &f);

private:
	bool arah_pasti = false;
	bool arah_dibalik = false;
};

void Mesin::catat_gerak(double t, Arah q, const std::array<float, 3> &laju, const std::array<float, 3> &berat) {
	// Apple tidak menulis apakah angkanya memutar HP ke dunia atau sebaliknya. Yang benar mengubah
	// arah gravitasi menjadi lurus ke bawah, jadi dipastikan sekali begitu HP tidak lagi datar.
	const Arah lawan = { -q[0], -q[1], -q[2], q[3] };
	if (!arah_pasti) {
		const float a = putar(q, berat)[2];
		const float b = putar(lawan, berat)[2];
		if (std::fabs(a - b) > 0.3f) {
			arah_dibalik = b < a;
			arah_pasti = true;
		}
	}
	riwayat.tambah(t, arah_dibalik ? lawan : q);
	std::lock_guard<std::mutex> k(kunci);
	putaran = laju;
}

void Mesin::terima(CVPixelBufferRef g, double t) {
	if (CVPixelBufferGetPlaneCount(g) < 2) {
		return;
	}
	std::shared_ptr<Bingkai> f;
	{
		std::lock_guard<std::mutex> k(kunci);
		for (std::shared_ptr<Bingkai> &b : kolam) {
			if (!b) {
				b = std::make_shared<Bingkai>();
			}
			if (b.use_count() == 1) {
				f = b;
				break;
			}
		}
	}
	if (!f) {
		return;
	}
	CVPixelBufferLockBaseAddress(g, kCVPixelBufferLock_ReadOnly);
	f->lebar = int(CVPixelBufferGetWidth(g)) & ~1;
	f->tinggi = int(CVPixelBufferGetHeight(g)) & ~1;
	salin_bidang(static_cast<const uint8_t *>(CVPixelBufferGetBaseAddressOfPlane(g, 0)), CVPixelBufferGetBytesPerRowOfPlane(g, 0), f->lebar, f->tinggi, f->y);
	salin_bidang(static_cast<const uint8_t *>(CVPixelBufferGetBaseAddressOfPlane(g, 1)), CVPixelBufferGetBytesPerRowOfPlane(g, 1), f->lebar, f->tinggi / 2, f->uv);
	CVPixelBufferUnlockBaseAddress(g, kCVPixelBufferLock_ReadOnly);

	// Cap waktu dihitung dari awal gambar; bagian tengahnya terekam sedikit kemudian.
	const double tengah = t + std::clamp((pencahayaan.load() + PEMBACAAN) / 2, 0.0, 0.04);
	const bool b = terbalik;
	Arah q;
	if (riwayat.pada(tengah, q)) {
		f->arah = b ? setengah_putaran(q) : q;
	}
	const double kini = sekarang();
	if (kini - zoom_sejak.load() > JEDA_ZOOM) {
		zoom_berlaku = zoom_diminta;
	}
	f->putar = b ? 180 : 0;
	f->sudut = sudut;
	f->zoom = zoom_berlaku;
	f->terang = terang_rata(f->y);
	f->tunda = float(std::clamp((kini - t) * 1000.0, 0.0, 999.0));
	{
		std::lock_guard<std::mutex> k(kunci);
		f->nomor = ++nomor;
		siap = f;
	}
	cari(*f);
}

void Mesin::cari(const Bingkai &f) {
	if (!cari_nyala || sekarang() < cari_lagi.load() || sibuk.exchange(true)) {
		return;
	}
	if (lukisan == nullptr) {
		NSDictionary *mau = @{(id)kCVPixelBufferIOSurfacePropertiesKey : @{}};
		if (CVPixelBufferCreate(kCFAllocatorDefault, LEBAR_CARI, TINGGI_CARI, kCVPixelFormatType_32BGRA, (__bridge CFDictionaryRef)mau, &lukisan) != kCVReturnSuccess) {
			lukisan = nullptr;
			sibuk = false;
			return;
		}
	}
	// Bergantian: seluruh gambar, lalu bagian tengah yang diperbesar supaya orang yang jauh tetap terlihat.
	const bool tengah = giliran++ % 2 == 1;
	const int w = tengah ? int(f.lebar * 0.45f) : f.lebar;
	const int h = tengah ? int(f.tinggi * 0.45f) : f.tinggi;
	CVPixelBufferLockBaseAddress(lukisan, 0);
	ke_bgra(f.y, f.uv, f.lebar, f.tinggi, (f.lebar - w) / 2, (f.tinggi - h) / 2, w, h, LEBAR_CARI, TINGGI_CARI,
			static_cast<uint8_t *>(CVPixelBufferGetBaseAddress(lukisan)), CVPixelBufferGetBytesPerRow(lukisan), f.putar == 180);
	CVPixelBufferUnlockBaseAddress(lukisan, 0);
	const Arah arah = f.arah;
	const float s = f.sudut;
	const float z = f.zoom;
	const float lx = float(w) / f.lebar;
	const float ly = float(h) / f.tinggi;
	dispatch_async(antre_cari, ^{
		const double mulai = sekarang();
		std::vector<Orang> orang;
		if (cari_orang(lukisan, orang)) {
			std::vector<float> o = { 0, arah[0], arah[1], arah[2], arah[3], s, z, tengah ? 1.0f : 0.0f, float(orang.size()) };
			for (const Orang &x : orang) {
				o.push_back((1 - lx) / 2 + x.kiri * lx);
				o.push_back((1 - ly) / 2 + x.atas * ly);
				o.push_back((1 - lx) / 2 + x.kanan * lx);
				o.push_back((1 - ly) / 2 + x.bawah * ly);
				o.push_back(x.yakin);
			}
			std::lock_guard<std::mutex> k(kunci);
			o[0] = float(++nomor_hasil);
			hasil = std::move(o);
			cari_jalan = true;
		} else {
			cari_jalan = false;
		}
		// Paling banyak 15 kali per detik, dan selalu istirahat sepertiga waktu supaya HP tidak panas lalu melambat.
		cari_lagi = mulai + std::max(JEDA_CARI, (sekarang() - mulai) * 1.5);
		sibuk = false;
	});
}

} // namespace laskar

// ---------------------------------------------------------------- kamera

@interface LaskarKamera : NSObject <AVCaptureVideoDataOutputSampleBufferDelegate>
- (instancetype)initDengan:(laskar::Mesin *)mesin;
/// nil kalau berhasil, kalau tidak sebab gagalnya.
- (NSString *)mulai;
- (void)henti;
- (void)zoom:(float)besar;
- (void)senter:(BOOL)nyala;
@end

@implementation LaskarKamera {
	laskar::Mesin *_mesin;
	AVCaptureSession *_sesi;
	AVCaptureDevice *_alat;
	dispatch_queue_t _antreGambar;
	BOOL _mauJalan;
}

- (instancetype)initDengan:(laskar::Mesin *)mesin {
	self = [super init];
	if (self) {
		_mesin = mesin;
		_antreGambar = dispatch_queue_create("laskar.gambar", dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_USER_INITIATED, 0));
	}
	return self;
}

- (NSString *)siapkan {
	if (_sesi) {
		return nil;
	}
	AVCaptureDevice *alat = [AVCaptureDevice defaultDeviceWithDeviceType:AVCaptureDeviceTypeBuiltInWideAngleCamera
															   mediaType:AVMediaTypeVideo
																position:AVCaptureDevicePositionBack];
	if (!alat) {
		return @"no back camera";
	}
	NSError *salah = nil;
	AVCaptureDeviceInput *masuk = [AVCaptureDeviceInput deviceInputWithDevice:alat error:&salah];
	if (!masuk) {
		return salah.localizedDescription ?: @"camera input";
	}
	AVCaptureSession *sesi = [[AVCaptureSession alloc] init];
	// Suara permainan diatur Godot; kamera tidak boleh mengubahnya.
	sesi.automaticallyConfiguresApplicationAudioSession = NO;
	[sesi beginConfiguration];
	if ([sesi canSetSessionPreset:AVCaptureSessionPreset1280x720]) {
		sesi.sessionPreset = AVCaptureSessionPreset1280x720;
	}
	AVCaptureVideoDataOutput *keluar = [[AVCaptureVideoDataOutput alloc] init];
	keluar.alwaysDiscardsLateVideoFrames = YES;
	keluar.videoSettings = @{(id)kCVPixelBufferPixelFormatTypeKey : @(kCVPixelFormatType_420YpCbCr8BiPlanarFullRange)};
	[keluar setSampleBufferDelegate:self queue:_antreGambar];
	if (![sesi canAddInput:masuk] || ![sesi canAddOutput:keluar]) {
		[sesi commitConfiguration];
		return @"camera busy";
	}
	[sesi addInput:masuk];
	[sesi addOutput:keluar];
	// Peredam goyang menggeser gambar sendiri dan membuat benda terlihat berenang, jadi dimatikan.
	AVCaptureConnection *jalur = [keluar connectionWithMediaType:AVMediaTypeVideo];
	if (jalur.supportsVideoStabilization) {
		jalur.preferredVideoStabilizationMode = AVCaptureVideoStabilizationModeOff;
	}
	[sesi commitConfiguration];

	if ([alat lockForConfiguration:&salah]) {
		for (AVFrameRateRange *r in alat.activeFormat.videoSupportedFrameRateRanges) {
			if (r.minFrameRate <= 30 && r.maxFrameRate >= 30) {
				alat.activeVideoMinFrameDuration = CMTimeMake(1, 30);
				alat.activeVideoMaxFrameDuration = CMTimeMake(1, 30);
				break;
			}
		}
		if ([alat isFocusModeSupported:AVCaptureFocusModeContinuousAutoFocus]) {
			alat.focusMode = AVCaptureFocusModeContinuousAutoFocus;
		}
		if (alat.smoothAutoFocusSupported) {
			alat.smoothAutoFocusEnabled = YES;
		}
		[alat unlockForConfiguration];
	}
	const float sudut = alat.activeFormat.videoFieldOfView;
	if (sudut > 20 && sudut < 130) {
		_mesin->sudut = sudut;
	}
	_alat = alat;
	_sesi = sesi;
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(galat:) name:AVCaptureSessionRuntimeErrorNotification object:sesi];
	return nil;
}

- (NSString *)mulai {
	_mauJalan = YES;
	NSString *sebab = [self siapkan];
	if (!sebab && !_sesi.running) {
		[_sesi startRunning];
	}
	return sebab;
}

- (void)henti {
	_mauJalan = NO;
	[self senter:NO];
	if (_sesi.running) {
		[_sesi stopRunning];
	}
}

- (void)galat:(NSNotification *)kabar {
	NSError *salah = kabar.userInfo[AVCaptureSessionErrorKey];
	NSLog(@"LaskarAR kamera terhenti: %@", salah);
	if (_mauJalan && salah.code == AVErrorMediaServicesWereReset) {
		[_sesi startRunning];
	}
}

- (void)zoom:(float)besar {
	if ([_alat lockForConfiguration:nil]) {
		const CGFloat batas = MIN(_alat.maxAvailableVideoZoomFactor, _alat.activeFormat.videoMaxZoomFactor);
		_alat.videoZoomFactor = MAX(_alat.minAvailableVideoZoomFactor, MIN(CGFloat(besar), batas));
		[_alat unlockForConfiguration];
	}
}

- (void)senter:(BOOL)nyala {
	if (!_alat.hasTorch || !_alat.torchAvailable || _alat.torchActive == nyala) {
		return;
	}
	if ([_alat lockForConfiguration:nil]) {
		_alat.torchMode = nyala ? AVCaptureTorchModeOn : AVCaptureTorchModeOff;
		[_alat unlockForConfiguration];
	}
}

- (void)captureOutput:(AVCaptureOutput *)output didOutputSampleBuffer:(CMSampleBufferRef)contoh fromConnection:(AVCaptureConnection *)connection {
	CVPixelBufferRef g = CMSampleBufferGetImageBuffer(contoh);
	if (!g) {
		return;
	}
	CMClockRef jam = nullptr;
	if (@available(iOS 15.4, *)) {
		jam = _sesi.synchronizationClock;
	}
	CMTime t = CMSampleBufferGetPresentationTimeStamp(contoh);
	if (jam) {
		t = CMSyncConvertTime(t, jam, CMClockGetHostTimeClock());
	}
	const double lama = CMTimeGetSeconds(_alat.exposureDuration);
	if (lama > 0 && lama < 0.1) {
		_mesin->pencahayaan = lama;
	}
	_mesin->terima(g, CMTimeGetSeconds(t));
}

@end

// ---------------------------------------------------------------- rekaman untuk iPhone tiruan

#if TARGET_OS_SIMULATOR
/// iPhone tiruan tidak punya kamera dan sensor. Rekamannya masuk lewat jalan yang sama dengan yang asli.
struct Tiruan {
	std::vector<Arah> arah;
	std::vector<CVPixelBufferRef> tegak;
	std::vector<CVPixelBufferRef> jungkir;
	std::atomic<int> ke{ 0 };
	std::atomic<bool> terbalik{ false };
	dispatch_source_t gerak = nil;
	dispatch_source_t gambar = nil;

	static CVPixelBufferRef lukis(NSData *y, NSData *uv, bool jungkir) {
		CVPixelBufferRef g = nullptr;
		// Baris sengaja diberi bantalan supaya penyalinannya ikut teruji.
		CVPixelBufferCreate(kCFAllocatorDefault, 1280, 720, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange,
				(__bridge CFDictionaryRef) @{(id)kCVPixelBufferBytesPerRowAlignmentKey : @1024}, &g);
		if (!g) {
			return nullptr;
		}
		CVPixelBufferLockBaseAddress(g, 0);
		for (int bidang = 0; bidang < 2; bidang++) {
			const uint8_t *dari = static_cast<const uint8_t *>((bidang == 0 ? y : uv).bytes);
			uint8_t *ke = static_cast<uint8_t *>(CVPixelBufferGetBaseAddressOfPlane(g, bidang));
			const size_t langkah = CVPixelBufferGetBytesPerRowOfPlane(g, bidang);
			const int tinggi = bidang == 0 ? 720 : 360;
			const int lebar = bidang == 0 ? 1280 : 640;
			const int isi = bidang == 0 ? 1 : 2;
			for (int j = 0; j < tinggi; j++) {
				for (int i = 0; i < lebar; i++) {
					const int a = jungkir ? tinggi - 1 - j : j;
					const int b = jungkir ? lebar - 1 - i : i;
					std::memcpy(ke + j * langkah + i * isi, dari + (a * lebar + b) * isi, isi);
				}
			}
		}
		CVPixelBufferUnlockBaseAddress(g, 0);
		return g;
	}

	bool muat() {
		if (!arah.empty()) {
			return true;
		}
		const char *d = getenv("LASKAR_TIRU");
		if (!d) {
			return false;
		}
		NSString *map = @(d);
		NSData *j = [NSData dataWithContentsOfFile:[map stringByAppendingPathComponent:@"arah.json"]];
		NSArray *daftar = j ? [NSJSONSerialization JSONObjectWithData:j options:0 error:nil] : nil;
		for (NSUInteger i = 0; i < daftar.count; i++) {
			NSData *y = [NSData dataWithContentsOfFile:[map stringByAppendingFormat:@"/%lu_y.raw", (unsigned long)i]];
			NSData *uv = [NSData dataWithContentsOfFile:[map stringByAppendingFormat:@"/%lu_uv.raw", (unsigned long)i]];
			if (y.length != 1280 * 720 || uv.length != 1280 * 360) {
				continue;
			}
			NSArray<NSNumber *> *q = daftar[i][@"q"];
			arah.push_back({ q[0].floatValue, q[1].floatValue, q[2].floatValue, q[3].floatValue });
			tegak.push_back(lukis(y, uv, false));
			jungkir.push_back(lukis(y, uv, true));
		}
		return !arah.empty();
	}

	static dispatch_source_t jam(double jeda, dispatch_block_t kerja) {
		dispatch_queue_t a = dispatch_queue_create("laskar.tiru", DISPATCH_QUEUE_SERIAL);
		dispatch_source_t s = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, a);
		dispatch_source_set_timer(s, DISPATCH_TIME_NOW, uint64_t(jeda * NSEC_PER_SEC), NSEC_PER_MSEC);
		dispatch_source_set_event_handler(s, kerja);
		dispatch_resume(s);
		return s;
	}
};
#endif

// ---------------------------------------------------------------- jembatan

struct LaskarPerangkat::Isi {
	laskar::Mesin mesin;
	LaskarKamera *kamera = nil;
	CMMotionManager *gerak = nil;
	NSOperationQueue *antre_gerak = nil;
	dispatch_queue_t antre_sesi = dispatch_queue_create("laskar.sesi", DISPATCH_QUEUE_SERIAL);
	dispatch_queue_t antre_getar = dispatch_queue_create("laskar.getar", DISPATCH_QUEUE_SERIAL);
	CHHapticEngine *haptik = nil;
	std::atomic<int> kedip_ke{ 0 };
	int hitung = 0;
#if TARGET_OS_SIMULATOR
	Tiruan tiru;
#endif
};

LaskarPerangkat::LaskarPerangkat() {
	isi = std::make_unique<Isi>();
	isi->kamera = [[LaskarKamera alloc] initDengan:&isi->mesin];
	isi->gerak = [[CMMotionManager alloc] init];
	isi->antre_gerak = [[NSOperationQueue alloc] init];
	isi->antre_gerak.maxConcurrentOperationCount = 1;
	isi->antre_gerak.qualityOfService = NSQualityOfServiceUserInteractive;
}

LaskarPerangkat::~LaskarPerangkat() {
	[isi->gerak stopDeviceMotionUpdates];
	[isi->antre_gerak waitUntilAllOperationsAreFinished];
	LaskarKamera *k = isi->kamera;
	dispatch_sync(isi->antre_sesi, ^{
		[k henti];
	});
}

void LaskarPerangkat::_bind_methods() {
	using godot::ClassDB;
	using godot::D_METHOD;
	using godot::MethodInfo;
	using godot::PropertyInfo;
	using godot::Variant;
	ClassDB::bind_method(D_METHOD("punyaIzinKamera"), &LaskarPerangkat::punya_izin_kamera);
	ClassDB::bind_method(D_METHOD("mintaIzinKamera"), &LaskarPerangkat::minta_izin_kamera);
	ClassDB::bind_method(D_METHOD("mulaiSensor"), &LaskarPerangkat::mulai_sensor);
	ClassDB::bind_method(D_METHOD("orientasi"), &LaskarPerangkat::orientasi);
	ClassDB::bind_method(D_METHOD("mulaiKamera"), &LaskarPerangkat::mulai_kamera);
	ClassDB::bind_method(D_METHOD("hentikanKamera"), &LaskarPerangkat::hentikan_kamera);
	ClassDB::bind_method(D_METHOD("ambilBingkai", "nomorLama"), &LaskarPerangkat::ambil_bingkai);
	ClassDB::bind_method(D_METHOD("gambarY"), &LaskarPerangkat::gambar_y);
	ClassDB::bind_method(D_METHOD("gambarUv"), &LaskarPerangkat::gambar_uv);
	ClassDB::bind_method(D_METHOD("aturZoom", "besar"), &LaskarPerangkat::atur_zoom);
	ClassDB::bind_method(D_METHOD("punyaSenter"), &LaskarPerangkat::punya_senter);
	ClassDB::bind_method(D_METHOD("kedipSenter", "ms"), &LaskarPerangkat::kedip_senter);
	ClassDB::bind_method(D_METHOD("aturPendeteksi", "nyala"), &LaskarPerangkat::atur_pendeteksi);
	ClassDB::bind_method(D_METHOD("pendeteksiSiap"), &LaskarPerangkat::pendeteksi_siap);
	ClassDB::bind_method(D_METHOD("orangTerlihat", "nomorLama"), &LaskarPerangkat::orang_terlihat);
	ClassDB::bind_method(D_METHOD("getar", "ms", "kuat"), &LaskarPerangkat::getar);
	ClassDB::bind_method(D_METHOD("jagaLayar", "nyala"), &LaskarPerangkat::jaga_layar);
	ClassDB::bind_method(D_METHOD("dengarSiaran", "nyala"), &LaskarPerangkat::dengar_siaran);
	ClassDB::bind_method(D_METHOD("alamatJaringan"), &LaskarPerangkat::alamat_jaringan);
	ClassDB::bind_method(D_METHOD("tiruPilih", "ke", "terbalik"), &LaskarPerangkat::tiru_pilih);
	ADD_SIGNAL(MethodInfo("izin_kamera", PropertyInfo(Variant::BOOL, "boleh")));
	ADD_SIGNAL(MethodInfo("kamera_gagal", PropertyInfo(Variant::STRING, "sebab")));
}

// ---- izin

bool LaskarPerangkat::punya_izin_kamera() {
#if TARGET_OS_SIMULATOR
	return isi->tiru.muat();
#else
	return [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo] == AVAuthorizationStatusAuthorized;
#endif
}

void LaskarPerangkat::minta_izin_kamera() {
	const AVAuthorizationStatus kini = [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo];
	if (kini == AVAuthorizationStatusDenied) {
		// iOS hanya bertanya sekali. Setelah ditolak, izin hanya bisa diubah di Pengaturan.
		[UIApplication.sharedApplication openURL:[NSURL URLWithString:UIApplicationOpenSettingsURLString] options:@{} completionHandler:nil];
		emit_signal("izin_kamera", false);
		return;
	}
	[AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo
							 completionHandler:^(BOOL boleh) {
								 dispatch_async(dispatch_get_main_queue(), ^{
									 emit_signal("izin_kamera", bool(boleh));
								 });
							 }];
}

// ---- sensor gerak

bool LaskarPerangkat::mulai_sensor() {
	laskar::Mesin *m = &isi->mesin;
#if TARGET_OS_SIMULATOR
	Tiruan *r = &isi->tiru;
	if (!r->muat()) {
		return false;
	}
	if (!r->gerak) {
		r->gerak = Tiruan::jam(0.01, ^{
			const Arah q = r->arah[r->ke];
			const Arah p = r->terbalik ? laskar::setengah_putaran(q) : q;
			const std::array<float, 3> berat = laskar::putar({ -p[0], -p[1], -p[2], p[3] }, { 0, 0, -1 });
			m->catat_gerak(laskar::sekarang(), p, { 0, 0, 0 }, berat);
		});
	}
	return true;
#else
	if (isi->gerak.deviceMotionActive) {
		return true;
	}
	if (!isi->gerak.deviceMotionAvailable) {
		return false;
	}
	isi->gerak.deviceMotionUpdateInterval = 0.01;
	[isi->gerak startDeviceMotionUpdatesUsingReferenceFrame:CMAttitudeReferenceFrameXArbitraryZVertical
													toQueue:isi->antre_gerak
												withHandler:^(CMDeviceMotion *g, NSError *salah) {
													if (!g) {
														return;
													}
													const CMQuaternion q = g.attitude.quaternion;
													m->catat_gerak(g.timestamp, { float(q.x), float(q.y), float(q.z), float(q.w) },
															{ float(g.rotationRate.x), float(g.rotationRate.y), float(g.rotationRate.z) },
															{ float(g.gravity.x), float(g.gravity.y), float(g.gravity.z) });
												}];
	return true;
#endif
}

#if !TARGET_OS_SIMULATOR
static bool layar_terbalik() {
	for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
		if ([s isKindOfClass:[UIWindowScene class]]) {
			return ((UIWindowScene *)s).interfaceOrientation == UIInterfaceOrientationLandscapeLeft;
		}
	}
	return false;
}
#endif

/// [x, y, z, w, putaranX, putaranY, putaranZ] dalam sumbu HP tegak; kosong kalau sensor belum memberi data.
godot::PackedFloat32Array LaskarPerangkat::orientasi() {
	laskar::Mesin &m = isi->mesin;
	if (isi->hitung++ % 30 == 0) {
#if TARGET_OS_SIMULATOR
		m.terbalik = isi->tiru.terbalik.load();
#else
		m.terbalik = layar_terbalik();
#endif
	}
	godot::PackedFloat32Array a;
	Arah q;
	if (!m.riwayat.terakhir(q)) {
		return a;
	}
	const bool b = m.terbalik;
	if (b) {
		q = laskar::setengah_putaran(q);
	}
	std::array<float, 3> p;
	{
		std::lock_guard<std::mutex> k(m.kunci);
		p = m.putaran;
	}
	a.resize(7);
	float *w = a.ptrw();
	std::copy(q.begin(), q.end(), w);
	w[4] = b ? -p[0] : p[0];
	w[5] = b ? -p[1] : p[1];
	w[6] = p[2];
	return a;
}

// ---- kamera

void LaskarPerangkat::mulai_kamera() {
	if (!punya_izin_kamera()) {
		emit_signal("kamera_gagal", "permission");
		return;
	}
#if TARGET_OS_SIMULATOR
	Tiruan *r = &isi->tiru;
	laskar::Mesin *m = &isi->mesin;
	if (!r->gambar) {
		r->gambar = Tiruan::jam(1.0 / 30, ^{
			m->terima((r->terbalik ? r->jungkir : r->tegak)[r->ke], laskar::sekarang() - 0.03);
		});
	}
#else
	LaskarKamera *k = isi->kamera;
	dispatch_async(isi->antre_sesi, ^{
		NSString *sebab = [k mulai];
		if (sebab) {
			dispatch_async(dispatch_get_main_queue(), ^{
				emit_signal("kamera_gagal", godot::String::utf8(sebab.UTF8String));
			});
		}
	});
#endif
}

void LaskarPerangkat::hentikan_kamera() {
	LaskarKamera *k = isi->kamera;
	dispatch_async(isi->antre_sesi, ^{
		[k henti];
	});
#if TARGET_OS_SIMULATOR
	if (isi->tiru.gambar) {
		dispatch_source_cancel(isi->tiru.gambar);
		isi->tiru.gambar = nil;
	}
#endif
	std::lock_guard<std::mutex> kunci(isi->mesin.kunci);
	isi->mesin.siap.reset();
}

/// [nomor, lebar, tinggi, putar, sudutMendatar, zoom, x, y, z, w, terang, tundaMs]; kosong kalau tidak ada gambar baru.
godot::PackedFloat32Array LaskarPerangkat::ambil_bingkai(int nomor_lama) {
	laskar::Mesin &m = isi->mesin;
	godot::PackedFloat32Array a;
	std::lock_guard<std::mutex> k(m.kunci);
	if (!m.siap || m.siap->nomor == nomor_lama) {
		return a;
	}
	m.dipinjam = m.siap;
	const laskar::Bingkai &f = *m.dipinjam;
	const float isi_[12] = { float(f.nomor), float(f.lebar), float(f.tinggi), float(f.putar), f.sudut, f.zoom, f.arah[0], f.arah[1], f.arah[2], f.arah[3], f.terang, f.tunda };
	a.resize(12);
	std::copy(isi_, isi_ + 12, a.ptrw());
	return a;
}

static godot::PackedByteArray salinan(const std::vector<uint8_t> &v) {
	godot::PackedByteArray a;
	a.resize(int64_t(v.size()));
	std::memcpy(a.ptrw(), v.data(), v.size());
	return a;
}

godot::PackedByteArray LaskarPerangkat::gambar_y() {
	return isi->mesin.dipinjam ? salinan(isi->mesin.dipinjam->y) : godot::PackedByteArray();
}

godot::PackedByteArray LaskarPerangkat::gambar_uv() {
	return isi->mesin.dipinjam ? salinan(isi->mesin.dipinjam->uv) : godot::PackedByteArray();
}

void LaskarPerangkat::atur_zoom(double besar) {
#if !TARGET_OS_SIMULATOR
	laskar::Mesin &m = isi->mesin;
	const float z = std::clamp(float(besar), 1.0f, 8.0f);
	if (z == m.zoom_diminta.load()) {
		return;
	}
	m.zoom_sejak = laskar::sekarang();
	m.zoom_diminta = z;
	LaskarKamera *k = isi->kamera;
	dispatch_async(isi->antre_sesi, ^{
		[k zoom:z];
	});
#endif
}

// ---- lampu

bool LaskarPerangkat::punya_senter() {
#if TARGET_OS_SIMULATOR
	return true;
#else
	return [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo].hasTorch;
#endif
}

/// Satu kedipan lampu, padam sendiri. Banyaknya kedipan dibatasi permainan (Alat.kedip_senter).
void LaskarPerangkat::kedip_senter(int ms) {
	LaskarKamera *k = isi->kamera;
	Isi *i = isi.get();
	const int ke = ++i->kedip_ke;
	dispatch_async(i->antre_sesi, ^{
		[k senter:YES];
	});
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, int64_t(std::clamp(ms, 20, 150)) * int64_t(NSEC_PER_MSEC)), i->antre_sesi, ^{
		if (i->kedip_ke.load() == ke) {
			[k senter:NO];
		}
	});
}

// ---- pencari orang

void LaskarPerangkat::atur_pendeteksi(bool nyala) {
	isi->mesin.cari_nyala = nyala;
}

bool LaskarPerangkat::pendeteksi_siap() {
	return isi->mesin.cari_nyala && isi->mesin.cari_jalan;
}

/// [nomor, x, y, z, w, sudut, zoom, hanyaTengah, jumlah, (kiri, atas, kanan, bawah, yakin)...] dengan ukuran 0..1.
godot::PackedFloat32Array LaskarPerangkat::orang_terlihat(int nomor_lama) {
	laskar::Mesin &m = isi->mesin;
	godot::PackedFloat32Array a;
	std::lock_guard<std::mutex> k(m.kunci);
	if (m.hasil.empty() || int(m.hasil[0]) == nomor_lama) {
		return a;
	}
	a.resize(int64_t(m.hasil.size()));
	std::copy(m.hasil.begin(), m.hasil.end(), a.ptrw());
	return a;
}

// ---- getar, layar, jaringan

void LaskarPerangkat::getar(int ms, double kuat) {
	if (ms <= 0) {
		return;
	}
	Isi *i = isi.get();
	dispatch_async(i->antre_getar, ^{
		NSError *salah = nil;
		if (!i->haptik) {
			if (!CHHapticEngine.capabilitiesForHardware.supportsHaptics) {
				return;
			}
			i->haptik = [[CHHapticEngine alloc] initAndReturnError:&salah];
			i->haptik.playsHapticsOnly = YES;
			i->haptik.autoShutdownEnabled = YES;
		}
		if (![i->haptik startAndReturnError:&salah]) {
			i->haptik = nil;
			return;
		}
		NSArray *rasa = @[
			[[CHHapticEventParameter alloc] initWithParameterID:CHHapticEventParameterIDHapticIntensity value:float(std::clamp(kuat, 0.0, 1.0))],
			[[CHHapticEventParameter alloc] initWithParameterID:CHHapticEventParameterIDHapticSharpness value:0.6f],
		];
		CHHapticEvent *e = [[CHHapticEvent alloc] initWithEventType:ms < 30 ? CHHapticEventTypeHapticTransient : CHHapticEventTypeHapticContinuous
														 parameters:rasa
													   relativeTime:0
														   duration:std::clamp(ms, 30, 1000) / 1000.0];
		CHHapticPattern *pola = [[CHHapticPattern alloc] initWithEvents:@[ e ] parameters:@[] error:&salah];
		id<CHHapticPatternPlayer> main = pola ? [i->haptik createPlayerWithPattern:pola error:&salah] : nil;
		[main startAtTime:CHHapticTimeImmediate error:&salah];
	});
}

void LaskarPerangkat::jaga_layar(bool nyala) {
	UIApplication.sharedApplication.idleTimerDisabled = nyala;
}

/// Di Android ini membuka pesan siaran Wi-Fi. iPhone tidak memakainya, lihat Jaringan.pakai_siaran.
void LaskarPerangkat::dengar_siaran(bool) {
}

/// Daftar "alamat/siaran" untuk semua sambungan Wi-Fi dan hotspot, dipisah koma.
godot::String LaskarPerangkat::alamat_jaringan() {
	std::string s;
	ifaddrs *daftar = nullptr;
	if (getifaddrs(&daftar) != 0) {
		return godot::String();
	}
	for (ifaddrs *a = daftar; a; a = a->ifa_next) {
		if (!a->ifa_addr || a->ifa_addr->sa_family != AF_INET || !(a->ifa_flags & IFF_UP) || (a->ifa_flags & IFF_LOOPBACK)) {
			continue;
		}
		// en = Wi-Fi, bridge = hotspot HP ini. Jaringan seluler dan VPN tidak dipakai.
		if (std::strncmp(a->ifa_name, "en", 2) != 0 && std::strncmp(a->ifa_name, "bridge", 6) != 0) {
			continue;
		}
		const uint32_t ip = ntohl(reinterpret_cast<sockaddr_in *>(a->ifa_addr)->sin_addr.s_addr);
		const bool lokal = (ip >> 24) == 10 || (ip >> 20) == 0xAC1 || (ip >> 16) == 0xC0A8;
		if (!lokal) {
			continue;
		}
		char tulis[INET_ADDRSTRLEN] = {};
		char siar[INET_ADDRSTRLEN] = {};
		inet_ntop(AF_INET, &reinterpret_cast<sockaddr_in *>(a->ifa_addr)->sin_addr, tulis, sizeof(tulis));
		if (a->ifa_dstaddr) {
			inet_ntop(AF_INET, &reinterpret_cast<sockaddr_in *>(a->ifa_dstaddr)->sin_addr, siar, sizeof(siar));
		}
		s += (s.empty() ? "" : ",") + std::string(tulis) + "/" + siar;
	}
	freeifaddrs(daftar);
	return godot::String(s.c_str());
}

bool LaskarPerangkat::tiru_pilih(int ke, bool terbalik) {
#if TARGET_OS_SIMULATOR
	if (!isi->tiru.muat() || ke < 0 || ke >= int(isi->tiru.arah.size())) {
		return false;
	}
	isi->tiru.ke = ke;
	isi->tiru.terbalik = terbalik;
	isi->hitung = 0;
	return true;
#else
	return false;
#endif
}
