// Isi bawaan; versi terbaru diambil dari web admin.

class LegalDoc {
  const LegalDoc({required this.title, required this.updated, required this.sections, this.intro});

  final String title;
  final String updated;
  final String? intro;
  final List<({String heading, String body})> sections;
}

const termsDoc = LegalDoc(
  title: 'Syarat & Ketentuan',
  updated: 'Terakhir diperbarui 1 November 2026',
  sections: [
    (
      heading: '1. Tentang Dubidu',
      body: 'Dubidu adalah platform yang mempertemukan orang tua dengan shadow teacher dan psikolog mitra untuk mendampingi anak berkebutuhan khusus. Dubidu bukan penyedia layanan medis dan tidak menggantikan diagnosis profesional.',
    ),
    (
      heading: '2. Akun pengguna',
      body: 'Kamu wajib memberikan data yang benar saat mendaftar dan menjaga kerahasiaan kata sandi. Satu akun hanya untuk satu orang. Dubidu berhak menangguhkan akun yang melanggar ketentuan.',
    ),
    (
      heading: '3. Verifikasi pendamping',
      body: 'Shadow teacher dan psikolog melalui verifikasi dokumen identitas, pendidikan, dan sertifikasi. Meski begitu, orang tua tetap disarankan melakukan sesi trial sebelum kontrak dimulai.',
    ),
    (
      heading: '4. Pembayaran & kontrak',
      body: 'Pembayaran kontrak disimpan di rekening bersama (escrow) dan dicairkan ke shadow teacher per termin setelah laporan sesi diterima. Biaya platform 10% (5% untuk pengguna Plus) dipotong dari setiap pencairan.',
    ),
    (
      heading: '5. Dubidu Plus',
      body: 'Langganan Plus diperpanjang otomatis sesuai paket (bulanan/tahunan) dan bisa dihentikan kapan saja dari menu Dubidu Plus. Biaya yang sudah dibayar tidak dapat dikembalikan untuk periode berjalan.',
    ),
    (
      heading: '6. Ikan & hadiah',
      body: 'Ikan adalah poin loyalitas yang tidak dapat diuangkan. Voucher hasil penukaran berlaku 30 hari dan tunduk pada ketentuan mitra penyedia hadiah.',
    ),
    (
      heading: '7. Perilaku di komunitas',
      body: 'Dilarang membagikan foto atau data anak lain tanpa izin, ujaran kebencian, promosi tanpa izin, dan informasi medis yang menyesatkan. Postingan yang melanggar dapat dihapus.',
    ),
    (
      heading: '8. Pelanggaran & pencabutan penugasan shadow teacher',
      body: 'Shadow teacher dilarang melakukan kekerasan fisik maupun verbal, perundungan, pelecehan, hukuman yang merendahkan, atau tindakan tidak wajar lainnya terhadap anak. Dubidu dan lembaga tempat pendampingan (sekolah atau pusat terapi) berhak memberi peringatan, menghentikan sementara, atau mencabut penugasan shadow teacher secara langsung bila pelanggaran terbukti dari laporan orang tua, lembaga, atau hasil pemeriksaan tim Dubidu. Pencabutan dapat disertai penonaktifan akun, penahanan dana termin yang sedang berjalan, dan pelaporan ke pihak berwenang. Riwayat pelanggaran dicatat dan dipakai dalam verifikasi, sehingga shadow teacher yang melanggar tidak dapat menerima penugasan baru. Dasar hukum: UU Perlindungan Anak (UU No. 35/2014), UU Penyandang Disabilitas (UU No. 8/2016), UU TPKS (UU No. 12/2022), dan UU Pelindungan Data Pribadi (UU No. 27/2022).',
    ),
  ],
);

const privacyDoc = LegalDoc(
  title: 'Kebijakan Privasi',
  updated: 'Terakhir diperbarui 1 November 2026',
  sections: [
    (
      heading: 'Data yang kami kumpulkan',
      body: 'Nama, kontak, domisili, foto KTP untuk verifikasi, profil dan kondisi anak, rekam medis yang kamu unggah (opsional), riwayat chat, laporan sesi, dan data transaksi.',
    ),
    (
      heading: 'Untuk apa data dipakai',
      body: 'Mencocokkan anak dengan pendamping yang tepat, menampilkan report card, memproses pembayaran, menjaga keamanan akun, dan meningkatkan layanan. Kami tidak menjual data kamu.',
    ),
    (
      heading: 'Siapa yang bisa melihat',
      body: 'Profil kebutuhan anak hanya ditampilkan sebagai inisial kepada shadow teacher sampai kamu menyetujui koneksi. Rekam medis hanya bisa dibuka oleh psikolog atau teacher yang kamu izinkan.',
    ),
    (
      heading: 'Keamanan',
      body: 'Data dienkripsi saat dikirim dan disimpan. Akses internal dibatasi hanya untuk tim yang membutuhkan, misalnya tim verifikasi dan dukungan pelanggan.',
    ),
    (
      heading: 'Hak kamu',
      body: 'Kamu bisa mengubah data profil, mengunduh laporan, menonaktifkan notifikasi, dan meminta penghapusan akun kapan saja dari menu Pengaturan.',
    ),
  ],
);

/// Wajib dibaca sampai akhir sebelum mendaftar sebagai shadow teacher.
const teacherTermsDoc = LegalDoc(
  title: 'Syarat & Ketentuan Shadow Teacher',
  updated: 'Terakhir diperbarui 14 November 2026',
  intro: 'Shadow teacher mendampingi anak berkebutuhan khusus yang rentan. Karena itu, sebelum mendaftar kamu wajib membaca dan menyetujui ketentuan berikut.',
  sections: [
    (
      heading: '1. Kode etik pendampingan',
      body: 'Mendampingi anak dengan sabar, hangat, dan menghormati martabatnya. Mengikuti arahan orang tua, guru kelas, dan psikolog mitra, serta menjaga sikap profesional selama di sekolah, rumah, maupun di chat.',
    ),
    (
      heading: '2. Larangan',
      body: 'Dilarang: (a) kekerasan fisik maupun verbal, membentak, mengancam, atau mempermalukan anak; (b) hukuman fisik, mengikat, mengurung, atau menahan makan/minum; (c) pelecehan dalam bentuk apa pun; (d) tindakan tidak wajar atau di luar rencana pendampingan tanpa persetujuan orang tua; (e) memotret, merekam, atau membagikan data dan kondisi anak di luar Dubidu; (f) meminta pembayaran di luar aplikasi; (g) bertugas di bawah pengaruh alkohol atau obat terlarang.',
    ),
    (
      heading: '3. Hak Dubidu dan lembaga untuk memberhentikan',
      body: 'Dubidu dan lembaga tempat pendampingan (sekolah, pusat terapi, atau institusi mitra) berhak memberi peringatan, menghentikan sementara, atau mencabut penugasan shadow teacher secara langsung, tanpa menunggu kontrak selesai, bila shadow teacher terbukti melanggar ketentuan ini. Lembaga dapat menyampaikan laporan dan permintaan pencabutan kepada Dubidu, dan Dubidu menindaklanjutinya.',
    ),
    (
      heading: '4. Proses laporan & peringatan',
      body: 'Laporan dapat datang dari orang tua, lembaga, psikolog mitra, atau tim Dubidu. Untuk pelanggaran ringan diberikan peringatan tertulis lewat aplikasi. Untuk pelanggaran berat atau yang membahayakan anak, penugasan langsung dihentikan sementara selama pemeriksaan, dan shadow teacher diberi kesempatan menyampaikan klarifikasi.',
    ),
    (
      heading: '5. Sanksi',
      body: 'Bila terbukti bersalah: penugasan dicabut, akun dinonaktifkan, dana termin yang sedang berjalan dapat ditahan untuk penyelesaian dengan orang tua, dan pelanggaran yang termasuk tindak pidana dilaporkan ke pihak berwenang. Riwayat pelanggaran dicatat dalam verifikasi, sehingga shadow teacher yang melanggar tidak dapat menerima penugasan baru di Dubidu.',
    ),
    (
      heading: '6. Verifikasi & kerahasiaan',
      body: 'Kamu bersedia diverifikasi (identitas, ijazah, sertifikat, referensi, dan wawancara dengan psikolog mitra) serta menjaga kerahasiaan kondisi, foto, dan laporan anak selama dan setelah masa pendampingan.',
    ),
    (
      heading: '7. Dasar hukum',
      body: 'Ketentuan ini mengacu pada: UU No. 35 Tahun 2014 tentang Perubahan atas UU No. 23 Tahun 2002 tentang Perlindungan Anak (Pasal 76C: larangan kekerasan terhadap anak); UU No. 8 Tahun 2016 tentang Penyandang Disabilitas; UU No. 12 Tahun 2022 tentang Tindak Pidana Kekerasan Seksual; dan UU No. 27 Tahun 2022 tentang Pelindungan Data Pribadi.',
    ),
    (
      heading: '8. Laporan sesi & pembayaran',
      body: 'Kamu wajib mengisi laporan harian setiap selesai sesi. Pembayaran dari orang tua ditahan Dubidu dan dicairkan per termin setelah sesi & laporan selesai, dipotong biaya platform 10% (5% untuk pengguna Plus).',
    ),
  ],
);
