package com.amaurystudios.laskar

import android.os.Bundle
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import org.godotengine.godot.Godot
import org.godotengine.godot.GodotActivity
import org.godotengine.godot.plugin.GodotPlugin

/** Layar satu-satunya: menjalankan permainan Godot dan memberinya akses ke kamera dan sensor. */
class MainActivity : GodotActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        installSplashScreen()
        super.onCreate(savedInstanceState)
        // Permainan berjalan 60 gambar per detik. Di layar 90 atau 144 Hz angka itu tidak terbagi rata dan jatuh ke 45 atau 48.
        window.attributes = window.attributes.apply { preferredRefreshRate = 60f }
    }

    /** Layar penuh tanpa bilah navigasi, supaya tombol permainan tidak tertutup. */
    override fun getCommandLine(): MutableList<String> =
        (super.getCommandLine() + listOf("--fullscreen", "--disable_godot_splash", "--background_color", "#090A0A")).toMutableList()

    override fun getHostPlugins(engine: Godot): Set<GodotPlugin> = setOf(Perangkat(engine))
}
