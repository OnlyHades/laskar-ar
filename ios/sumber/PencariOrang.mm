#import "PencariOrang.h"

#import <Foundation/Foundation.h>
#import <Vision/Vision.h>

#include <TargetConditionals.h>

__asm__(".linker_option \"-framework\", \"Vision\"");

namespace laskar {

bool cari_orang(CVPixelBufferRef gambar, std::vector<Orang> &hasil) {
	hasil.clear();
	@autoreleasepool {
		VNDetectHumanRectanglesRequest *cari = [[VNDetectHumanRectanglesRequest alloc] init];
		// Bawaannya hanya mencari badan bagian atas; permainan butuh seluruh badan untuk tahu jaraknya.
		cari.upperBodyOnly = NO;
#if TARGET_OS_SIMULATOR
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
		cari.usesCPUOnly = YES;
#pragma clang diagnostic pop
#endif
		VNImageRequestHandler *kerja = [[VNImageRequestHandler alloc] initWithCVPixelBuffer:gambar options:@{}];
		NSError *salah = nil;
		if (![kerja performRequests:@[ cari ] error:&salah]) {
			NSLog(@"LaskarAR pencarian orang gagal: %@", salah);
			return false;
		}
		for (VNHumanObservation *o in cari.results) {
			if (o.confidence < 0.3f) {
				continue;
			}
			// Vision menghitung dari kiri bawah.
			const CGRect k = o.boundingBox;
			hasil.push_back({ float(CGRectGetMinX(k)), float(1.0 - CGRectGetMaxY(k)), float(CGRectGetMaxX(k)), float(1.0 - CGRectGetMinY(k)), o.confidence });
		}
	}
	return true;
}

} // namespace laskar
