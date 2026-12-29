type RequestContext = { waitUntil?: (work: Promise<unknown>) => void };

/**
 * Jalankan pekerjaan di belakang layar tanpa menahan balasan ke pengguna.
 * Fungsi Vercel berhenti begitu balasannya terkirim, jadi di sana pekerjaannya didaftarkan dulu
 * lewat `waitUntil` milik Vercel. Di server biasa pekerjaannya cukup berjalan sendiri.
 */
export function inBackground(work: Promise<unknown>, label: string) {
  const guarded = work.catch((err) => console.error(`${label} gagal:`, err));
  const vercel = (globalThis as Record<symbol, { get?: () => RequestContext | undefined } | undefined>)[
    Symbol.for("@vercel/request-context")
  ];
  vercel?.get?.()?.waitUntil?.(guarded);
}
