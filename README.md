# DUBIDU

Aplikasi yang menghubungkan orang tua anak berkebutuhan khusus dengan *shadow teacher* dan psikolog.

## Asal proyek

DUBIDU pertama kali dibuat oleh tim yang sama untuk Hackathon INCEPTION (Oktober–November 2026) dengan
aplikasi Expo/React Native. Repositori ini memindahkannya ke Flutter untuk Tech League 2026.
Backend dan web admin berasal dari proyek itu dan disesuaikan seperlunya; aplikasinya ditulis ulang.

## Struktur

| Folder | Isi | Teknologi |
| --- | --- | --- |
| `backend/` | REST API dan database | Express 5, Prisma 7, PostgreSQL |
| `admin/` | Web admin | Next.js 16 |
| `mobile/` | Aplikasi orang tua, teacher, dan psikolog | Flutter |

## Menjalankan backend

```bash
cd backend
cp .env.example .env   # lalu isi nilainya
npm install
npm run dev
```

Dokumentasi: [API](backend/docs/API.md) dan [database](backend/docs/DATABASE.md).

## Menjalankan web admin

```bash
cd admin
cp .env.example .env.local   # lalu isi nilainya
npm install
npm run dev
```

## Menjalankan aplikasi

```bash
cd mobile
flutter pub get
flutter run -d chrome
```
