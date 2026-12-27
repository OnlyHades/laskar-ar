// Mendaftarkan LaskarPerangkat ke Godot saat permainan dibuka.
#include "Perangkat.h"

#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/godot.hpp>

using namespace godot;

static LaskarPerangkat *perangkat = nullptr;

static void mulai(ModuleInitializationLevel tingkat) {
	if (tingkat != MODULE_INITIALIZATION_LEVEL_SCENE) {
		return;
	}
	GDREGISTER_CLASS(LaskarPerangkat);
	perangkat = memnew(LaskarPerangkat);
	Engine::get_singleton()->register_singleton("LaskarPerangkat", perangkat);
}

static void selesai(ModuleInitializationLevel tingkat) {
	if (tingkat != MODULE_INITIALIZATION_LEVEL_SCENE || perangkat == nullptr) {
		return;
	}
	Engine::get_singleton()->unregister_singleton("LaskarPerangkat");
	memdelete(perangkat);
	perangkat = nullptr;
}

extern "C" GDExtensionBool GDE_EXPORT laskar_mulai(GDExtensionInterfaceGetProcAddress ambil, GDExtensionClassLibraryPtr pustaka, GDExtensionInitialization *awal) {
	GDExtensionBinding::InitObject o(ambil, pustaka, awal);
	o.register_initializer(mulai);
	o.register_terminator(selesai);
	o.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return o.init();
}
