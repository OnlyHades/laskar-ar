// Jembatan antara permainan (Godot) dan iPhone: kamera belakang, sensor gerak, pencari orang, lampu, getar, dan alamat Wi-Fi.
// Nama dan bentuk fungsinya sama persis dengan Perangkat.kt di Android, jadi kode permainannya satu untuk keduanya.
// Gambar kamera hanya dipakai di HP ini; tidak pernah disimpan atau dikirim ke mana pun.
#pragma once

#include <godot_cpp/classes/object.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/string.hpp>

#include <memory>

class LaskarPerangkat : public godot::Object {
	GDCLASS(LaskarPerangkat, godot::Object)

	struct Isi;
	std::unique_ptr<Isi> isi;

protected:
	static void _bind_methods();

public:
	LaskarPerangkat();
	~LaskarPerangkat();

	bool punya_izin_kamera();
	void minta_izin_kamera();

	bool mulai_sensor();
	godot::PackedFloat32Array orientasi();

	void mulai_kamera();
	void hentikan_kamera();
	godot::PackedFloat32Array ambil_bingkai(int nomor_lama);
	godot::PackedByteArray gambar_y();
	godot::PackedByteArray gambar_uv();
	void atur_zoom(double besar);

	bool punya_senter();
	void kedip_senter(int ms);

	void atur_pendeteksi(bool nyala);
	bool pendeteksi_siap();
	godot::PackedFloat32Array orang_terlihat(int nomor_lama);

	void getar(int ms, double kuat);
	void jaga_layar(bool nyala);
	void dengar_siaran(bool nyala);
	godot::String alamat_jaringan();

	/// Hanya di iPhone tiruan: memilih gambar dan arah rekaman untuk diuji.
	bool tiru_pilih(int ke, bool terbalik);
};
