import { prisma, type NotificationCategory } from "../db.js";
import { inBackground } from "./background.js";
import { pushToDevices } from "./push.js";
import { emitToUser } from "./realtime.js";
import { allowsPush, readSettings } from "./settings.js";

type NotifyInput = {
  userId: string;
  category: NotificationCategory;
  title: string;
  body: string;
  icon?: string;
  tone?: "blue" | "green" | "red" | "yellow" | "gray";
  tag?: string;
  action?: string;
  link?: string;
};

/** Saluran notifikasi Android (harus sama dengan yang dibuat di aplikasi) */
const ANDROID_CHANNEL: Record<NotificationCategory, string> = {
  CHAT: "chat",
  BOOKING: "booking",
  LAPORAN: "laporan",
  LAINNYA: "default",
};

/**
 * Simpan notifikasi ke database, kirim realtime (Socket.IO), dan push ke semua HP user.
 * `push: false` = hanya tersimpan (mis. chat yang dibisukan). Push juga mengikuti preferensi di Pengaturan.
 */
export async function notify(input: NotifyInput, opts: { push?: boolean } = {}) {
  const notification = await prisma.notification.create({ data: input });
  emitToUser(input.userId, "notification:new", notification);
  if (opts.push !== false) inBackground(sendPush(input), "Push");
  return notification;
}

/** Kirim notifikasi yang sama ke semua akun ADMIN (mis. ada bukti transfer baru). */
export async function notifyAdmins(input: Omit<NotifyInput, "userId">) {
  const admins = await prisma.user.findMany({ where: { role: "ADMIN", isActive: true }, select: { id: true } });
  await Promise.all(admins.map((a) => notify({ ...input, userId: a.id })));
}

/** Kirim push lewat Firebase Cloud Messaging. Perangkat yang sudah tidak terdaftar otomatis dihapus. */
export async function sendPush(input: NotifyInput) {
  const [devices, user] = await Promise.all([
    prisma.deviceToken.findMany({ where: { userId: input.userId } }),
    prisma.user.findUnique({ where: { id: input.userId }, select: { settings: true } }),
  ]);
  if (devices.length === 0) return;
  if (!allowsPush(readSettings(user?.settings), input.category)) return;

  const expired = await pushToDevices(
    devices.map((device) => device.token),
    {
      title: input.title,
      body: input.body,
      channel: ANDROID_CHANNEL[input.category],
      badge: await prisma.notification.count({ where: { userId: input.userId, readAt: null } }),
      data: { category: input.category, ...(input.link ? { link: input.link } : {}) },
    },
  );
  if (expired.length > 0) await prisma.deviceToken.deleteMany({ where: { token: { in: expired } } });
}
