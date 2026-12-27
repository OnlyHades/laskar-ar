// Pencari orang memakai Vision, mesin bawaan iPhone. Tidak ada model tambahan dan tidak ada gambar yang keluar dari HP.
#pragma once

#import <CoreVideo/CoreVideo.h>

#include <vector>

namespace laskar {

struct Orang {
	float kiri, atas, kanan, bawah, yakin; // ukuran 0..1 dari gambar, titik nol di kiri atas
};

/// Mengembalikan false kalau Vision gagal; daftar kosong berarti tidak ada orang.
bool cari_orang(CVPixelBufferRef gambar, std::vector<Orang> &hasil);

} // namespace laskar
