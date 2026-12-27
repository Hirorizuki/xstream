// Dipanggil CI: tulis info rilis terbaru yang dibaca tombol "Cek update".
import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';

const e = process.env;
initializeApp({ credential: cert(JSON.parse(e.FIREBASE_SERVICE_ACCOUNT)) });

await getFirestore().doc('app_config/latest_release_public').set({
  versionName: e.VERSION,
  buildNumber: Number(e.BUILD),
  minSupportedBuildNumber: 0,
  channel: 'public',
  apkUrl: `https://github.com/${e.GITHUB_REPOSITORY}/releases/download/${e.TAG}/xstream.apk`,
  sha256: e.SHA256,
  fileSizeBytes: Number(e.SIZE),
  changelog: e.COMMIT_MSG || 'Pembaruan XSTREAM',
  forceUpdate: false,
  publishedAt: FieldValue.serverTimestamp(),
});
