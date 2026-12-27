// Kirim push: anime/episode baru (topic) dan tag/balasan komunitas (token).
import { readFile, writeFile } from 'node:fs/promises';
import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';

const API = (process.env.API_BASE_URL || 'https://sloth.go.altare.global').replace(/\/+$/, '');
const STATE = '.notify-state.json';
const MAX_RELEASE_PUSH = 5;

initializeApp({ credential: cert(JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT)) });
const db = getFirestore();
const fcm = getMessaging();

async function getData(path) {
  const res = await fetch(API + path, { signal: AbortSignal.timeout(20000) });
  if (!res.ok) throw new Error(`${path}: HTTP ${res.status}`);
  return (await res.json()).data;
}

async function releases(state) {
  const data = await getData('/api/new-releases?limit=20');
  const list = Array.isArray(data) ? data : data?.items ?? [];
  const seeding = !state.seen;
  state.seen ??= {};
  let sent = 0;
  for (const anime of list) {
    let latest = 0;
    try {
      const eps = await getData(`/api/anime/${anime.id}/episodes/all?maxPages=50`);
      latest = Math.max(0, ...(eps?.episodes ?? []).map((x) => Number.parseFloat(x.index) || 0));
    } catch (err) {
      console.error(err.message);
      continue;
    }
    const before = state.seen[anime.id];
    if (before !== undefined && latest <= before) continue;
    if (!seeding) {
      // Sisanya dikirim pada putaran berikutnya.
      if (sent >= MAX_RELEASE_PUSH) continue;
      await fcm.send({
        topic: 'xstream_releases',
        notification: {
          title: before === undefined ? 'Anime baru' : `Episode ${latest} sudah tayang`,
          body: anime.title,
          ...(String(anime.poster).startsWith('https://') ? { imageUrl: anime.poster } : {}),
        },
        data: { anime_id: String(anime.id) },
        android: { priority: 'high' },
      });
      sent++;
    }
    state.seen[anime.id] = latest;
  }
  console.log(`Rilis: ${sent} notifikasi`);
}

async function community(state) {
  const now = Date.now();
  const since = Timestamp.fromMillis(state.lastRun ?? now);
  const until = Timestamp.fromMillis(now);
  const tokens = await db.collection('fcm_tokens').get();
  for (const doc of tokens.docs) {
    const items = await db.collection(`user_notifications/${doc.id}/items`)
      .where('createdAt', '>', since).where('createdAt', '<=', until)
      .orderBy('createdAt', 'desc').limit(5).get();
    for (const item of items.docs) {
      const n = item.data();
      if (n.type !== 'mention' && n.type !== 'reply') continue;
      try {
        await fcm.send({
          token: doc.data().token,
          notification: {
            title: n.type === 'reply' ? `${n.senderName} membalas kamu` : `${n.senderName} menandai kamu`,
            body: n.text || 'Gambar',
          },
          data: { channel_id: String(n.channelId ?? '') },
          android: { priority: 'high' },
        });
      } catch (err) {
        if (err.code === 'messaging/registration-token-not-registered') await doc.ref.delete();
        else console.error(err.message);
        break;
      }
    }
  }
  state.lastRun = now;
}

let state = {};
try { state = JSON.parse(await readFile(STATE, 'utf8')); } catch {}
let failed = false;
for (const job of [community, releases]) {
  try { await job(state); } catch (err) { console.error(err); failed = true; }
}
await writeFile(STATE, JSON.stringify(state));
if (failed) process.exitCode = 1;
