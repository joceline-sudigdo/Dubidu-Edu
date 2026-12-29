package id.dubidu.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannels()
    }

    // id saluran sama dengan yang dikirim server (backend/src/lib/notify.ts)
    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val high = NotificationManager.IMPORTANCE_HIGH
        val normal = NotificationManager.IMPORTANCE_DEFAULT
        getSystemService(NotificationManager::class.java).createNotificationChannels(
            listOf(
                NotificationChannel("default", "Umum", normal),
                NotificationChannel("chat", "Chat", high),
                NotificationChannel("booking", "Jadwal & Pembayaran", high),
                NotificationChannel("laporan", "Report Card", normal),
            ),
        )
    }
}
