# Menyalakan push notification (Firebase)

Push dikirim lewat Firebase Cloud Messaging, gratis di paket Spark. Tanpa pengaturan di bawah, aplikasi dan
server tetap berjalan: notifikasi hanya muncul di halaman Notifikasi, tidak sampai ke layar kunci HP.

## 1. Buat project

1. Buka <https://console.firebase.google.com>, masuk dengan akun Google tim, lalu buat project baru.
2. Google Analytics boleh dimatikan, aplikasi ini tidak memakainya.

## 2. Daftarkan aplikasi Android

1. Di halaman project, tambahkan aplikasi **Android**.
2. Isi nama paket persis `id.dubidu.app`. SHA-1 boleh dikosongkan.
3. Unduh `google-services.json`, taruh di `mobile/android/app/google-services.json`.
4. Lewati langkah "Add Firebase SDK", semuanya sudah terpasang.

Berkas itu tidak ikut ke Git, jadi setiap anggota tim yang membangun aplikasi perlu menaruhnya sendiri.

## 3. Beri server izin mengirim

1. Di **Project settings → Cloud Messaging**, pastikan *Firebase Cloud Messaging API (V1)* aktif.
2. Di **Project settings → Service accounts**, pilih **Generate new private key**. Sebuah berkas JSON terunduh.
3. Isi variabel `FIREBASE_SERVICE_ACCOUNT` di server dengan isi berkas itu:
   - **Vercel**: Settings → Environment Variables, tempel isi JSON apa adanya, lalu deploy ulang.
   - **Lokal**: ubah dulu menjadi base64 supaya muat satu baris, lalu taruh di `backend/.env`.

     ```powershell
     [Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\lokasi\kunci.json")) | Set-Clipboard
     ```

Berkas ini rahasia: siapa pun yang memegangnya bisa mengirim notifikasi atas nama aplikasi. Jangan masukkan ke
Git atau membagikannya lewat chat. Kalau bocor, hapus kuncinya di Google Cloud Console lalu buat yang baru.

## 4. Coba

1. Jalankan aplikasi di HP Android yang memiliki Google Play: `flutter run --release`.
2. Masuk, lalu izinkan notifikasi saat diminta.
3. Tutup aplikasinya, lalu kirim chat ke akun itu dari akun lain. Notifikasi muncul dan mengetuknya membuka
   percakapan.

Kalau tidak muncul:

| Periksa | Penyebab yang mungkin |
| --- | --- |
| Log server `FIREBASE_SERVICE_ACCOUNT bukan JSON…` | isi variabel terpotong |
| Log server `Login ke Firebase gagal` | kunci sudah dihapus atau salah project |
| Log server `Firebase menolak push (403 …)` | API V1 belum aktif, atau kunci dari project lain |
| Tidak ada log | izin notifikasi ditolak, atau dimatikan di Pengaturan aplikasi |

## iOS dan web

Push di iOS butuh akun Apple Developer berbayar: unggah kunci APNs ke Firebase, tambahkan
`GoogleService-Info.plist` ke target Runner, dan nyalakan kemampuan *Push Notifications* di Xcode. Versi web tidak
memakai push.
