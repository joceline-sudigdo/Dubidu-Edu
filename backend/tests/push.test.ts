// Uji pengiriman push ke Firebase (tanpa database & tanpa internet).
import assert from "node:assert/strict";
import { generateKeyPairSync } from "node:crypto";
import { afterEach, describe, it } from "node:test";

import jwt from "jsonwebtoken";

process.env.DATABASE_URL ??= "postgresql://tidak-dipakai";
process.env.JWT_SECRET ??= "tes";
const { pushToDevices } = await import("../src/lib/push.js");

const { publicKey, privateKey } = generateKeyPairSync("rsa", {
  modulusLength: 2048,
  publicKeyEncoding: { type: "spki", format: "pem" },
  privateKeyEncoding: { type: "pkcs8", format: "pem" },
});
let akun = 0;
/** Akun baru tiap tes supaya token akses tes sebelumnya tidak dipakai lagi */
const account = () =>
  JSON.stringify({ project_id: "dubidu-tes", client_email: `push${++akun}@dubidu-tes.iam.gserviceaccount.com`, private_key: privateKey });

const device = (name: string) => `hp-${name}`.padEnd(22, "x");
const message = { title: "Pesan baru", body: "Halo", channel: "chat", badge: 3, data: { link: "/chat/1", category: "CHAT" } };

const realFetch = globalThis.fetch;
const logError = console.error;
afterEach(() => {
  globalThis.fetch = realFetch;
  console.error = logError;
});

/** Firebase tiruan. `reply` menentukan jawaban per perangkat. */
function fakeFirebase(reply: (fid: string) => [number, unknown] = () => [200, {}]) {
  const sent: { url: string; auth: string; message: any }[] = [];
  const logins: string[] = [];
  globalThis.fetch = (async (url: string, init: RequestInit) => {
    if (url.includes("oauth2")) {
      logins.push((init.body as URLSearchParams).get("assertion")!);
      return Response.json({ access_token: "akses", expires_in: 3600 });
    }
    const { message } = JSON.parse(init.body as string);
    sent.push({ url, auth: new Headers(init.headers).get("authorization")!, message });
    const [status, body] = reply(message.fid);
    return Response.json(body, { status });
  }) as typeof fetch;
  return { sent, logins };
}

describe("push Firebase", () => {
  it("mengirim ke tiap perangkat dengan token akses yang ditandatangani", async () => {
    process.env.FIREBASE_SERVICE_ACCOUNT = account();
    const { sent, logins } = fakeFirebase();
    assert.deepEqual(await pushToDevices([device("satu"), device("dua")], message), []);
    await pushToDevices([device("satu")], message);

    assert.equal(logins.length, 1); // token akses dipakai ulang
    const claims = jwt.verify(logins[0]!, publicKey, { algorithms: ["RS256"] }) as jwt.JwtPayload;
    assert.equal(claims.scope, "https://www.googleapis.com/auth/firebase.messaging");
    assert.equal(sent.length, 3);
    assert.equal(sent[0]!.url, "https://fcm.googleapis.com/v1/projects/dubidu-tes/messages:send");
    assert.equal(sent[0]!.auth, "Bearer akses");
    assert.deepEqual(sent.map((s) => s.message.fid), [device("satu"), device("dua"), device("satu")]);
    assert.deepEqual(sent[0]!.message.notification, { title: "Pesan baru", body: "Halo" });
    assert.deepEqual(sent[0]!.message.data, { link: "/chat/1", category: "CHAT" });
    assert.equal(sent[0]!.message.android.notification.channel_id, "chat");
  });

  it("mengembalikan perangkat yang sudah tidak terpasang, kegagalan lain dibiarkan", async () => {
    process.env.FIREBASE_SERVICE_ACCOUNT = Buffer.from(account()).toString("base64");
    console.error = () => {};
    const { sent } = fakeFirebase((fid) =>
      fid === device("hilang")
        ? [404, { error: { status: "NOT_FOUND", details: [{ errorCode: "UNREGISTERED" }] } }]
        : fid === device("gangguan")
          ? [503, { error: { status: "UNAVAILABLE" } }]
          : [200, {}],
    );
    assert.deepEqual(await pushToDevices([device("hilang"), device("gangguan"), device("ok")], message), [device("hilang")]);
    assert.equal(sent.length, 3);
  });

  it("alamat berformat lain dilewati tanpa dihapus", async () => {
    process.env.FIREBASE_SERVICE_ACCOUNT = account();
    const { sent, logins } = fakeFirebase();
    assert.deepEqual(await pushToDevices(["TokenLain[abc]"], message), []);
    assert.equal(sent.length + logins.length, 0);
  });

  it("tanpa pengaturan push nonaktif, pengaturan rusak tidak membocorkan isinya", async () => {
    const { sent } = fakeFirebase();
    process.env.FIREBASE_SERVICE_ACCOUNT = "";
    assert.deepEqual(await pushToDevices([device("satu")], message), []);
    process.env.FIREBASE_SERVICE_ACCOUNT = '{"private_key":"rahasia"';
    await assert.rejects(pushToDevices([device("satu")], message), (error: Error) => !error.message.includes("rahasia"));
    assert.equal(sent.length, 0);
  });
});
