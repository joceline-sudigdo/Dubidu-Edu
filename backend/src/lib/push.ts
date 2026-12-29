import jwt from "jsonwebtoken";
import { z } from "zod";

import { config } from "../config.js";

/** Alamat push satu perangkat: Firebase Installation ID (FID), 22 karakter base64url */
export const DEVICE_ID = /^[\w-]{22}$/;

export type PushMessage = {
  title: string;
  body: string;
  /** Saluran notifikasi Android */
  channel: string;
  /** Angka di ikon aplikasi */
  badge: number;
  /** Dibaca aplikasi saat notifikasi diketuk */
  data: Record<string, string>;
};

const serviceAccount = z.object({ project_id: z.string(), client_email: z.string(), private_key: z.string() });
type ServiceAccount = z.infer<typeof serviceAccount>;

const TOKEN_URL = "https://oauth2.googleapis.com/token";
const TIMEOUT_MS = 10_000;

/** Isi FIREBASE_SERVICE_ACCOUNT: file JSON service account, apa adanya atau base64. Kosong = push nonaktif. */
function readServiceAccount(): ServiceAccount | null {
  const raw = config.firebaseServiceAccount?.trim();
  if (!raw) return null;
  try {
    return serviceAccount.parse(JSON.parse(raw.startsWith("{") ? raw : Buffer.from(raw, "base64").toString("utf8")));
  } catch {
    // isi variabelnya tidak ikut ditulis ke log
    throw new Error("FIREBASE_SERVICE_ACCOUNT bukan JSON service account yang valid");
  }
}

let access: { token: string; email: string; expiresAt: number } | null = null;

/** Token akses Google berlaku 1 jam, dipakai ulang sampai hampir habis. */
async function accessToken(account: ServiceAccount) {
  if (access && access.email === account.client_email && access.expiresAt > Date.now()) return access.token;
  const assertion = jwt.sign({ scope: "https://www.googleapis.com/auth/firebase.messaging" }, account.private_key, {
    algorithm: "RS256",
    issuer: account.client_email,
    audience: TOKEN_URL,
    expiresIn: "1h",
  });
  const res = await fetch(TOKEN_URL, {
    method: "POST",
    body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion }),
    signal: AbortSignal.timeout(TIMEOUT_MS),
  });
  if (!res.ok) throw new Error(`Login ke Firebase gagal (${res.status})`);
  const data = (await res.json()) as { access_token: string; expires_in: number };
  access = {
    token: data.access_token,
    email: account.client_email,
    expiresAt: Date.now() + (data.expires_in - 300) * 1000,
  };
  return access.token;
}

/** Kirim ke semua perangkat. Mengembalikan perangkat yang sudah tidak terdaftar supaya bisa dihapus. */
export async function pushToDevices(devices: string[], message: PushMessage): Promise<string[]> {
  const targets = devices.filter((device) => DEVICE_ID.test(device));
  const account = targets.length > 0 ? readServiceAccount() : null;
  if (!account) return [];

  const authorization = `Bearer ${await accessToken(account)}`;
  const send = async (fid: string) => {
    const res = await fetch(`https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`, {
      method: "POST",
      headers: { authorization, "content-type": "application/json" },
      body: JSON.stringify({
        message: {
          fid,
          notification: { title: message.title, body: message.body },
          data: message.data,
          android: {
            priority: "HIGH",
            notification: { channel_id: message.channel, sound: "default", notification_count: message.badge },
          },
          apns: { payload: { aps: { sound: "default", badge: message.badge } } },
        },
      }),
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    if (res.ok) return null;
    const error = (await res.json().catch(() => null)) as { error?: { status?: string; details?: { errorCode?: string }[] } } | null;
    if (error?.error?.details?.some((detail) => detail.errorCode === "UNREGISTERED")) return fid;
    throw new Error(`Firebase menolak push (${res.status} ${error?.error?.status ?? ""})`);
  };

  // satu HP yang gagal tidak menghalangi HP lain
  const results = await Promise.allSettled(targets.map(send));
  for (const result of results) if (result.status === "rejected") console.error("Push gagal:", result.reason);
  return results.flatMap((result) => (result.status === "fulfilled" && result.value ? [result.value] : []));
}
