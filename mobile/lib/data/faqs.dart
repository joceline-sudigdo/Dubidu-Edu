typedef Faq = ({String question, String answer});

/// Tampil selama daftar terbaru dari server belum terambil.
const List<Faq> bundledFaqs = [
  (
    question: 'Bagaimana sistem matching bekerja?',
    answer:
        'Dubidu mencocokkan kebutuhan anak dengan keahlian shadow teacher, lalu mempertimbangkan '
        'rating dan lokasi. Kamu akan melihat 5 kandidat paling cocok setiap hari.',
  ),
  (
    question: 'Apakah shadow teacher sudah terverifikasi?',
    answer:
        'Ya. Setiap teacher melewati verifikasi identitas, sertifikat, dan observasi sebelum bisa '
        'menerima pendampingan.',
  ),
  (
    question: 'Bagaimana pembayaran dilakukan?',
    answer:
        'Orang tua membayar per termin. Dana ditahan aman oleh Dubidu dan baru dicairkan ke '
        'teacher setelah sesi dan laporan selesai.',
  ),
  (
    question: 'Bisakah saya mengganti teacher?',
    answer:
        'Bisa. Hubungi tim Dubidu lewat email, kami bantu proses penggantian dan penyesuaian '
        'kontrak.',
  ),
  (
    question: 'Kenapa skip dibatasi 5 kali sehari?',
    answer:
        'Supaya proses pencocokan lebih bijak. Pengguna Dubidu Plus bisa melihat lebih banyak '
        'kandidat tanpa batas.',
  ),
];
