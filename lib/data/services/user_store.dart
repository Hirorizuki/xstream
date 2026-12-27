import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../../core/config/app_config.dart';

/// Data milik pengguna: daftar di Supabase, profil komunitas di Firestore.
class UserStore {
  static String? get uid => FirebaseAuth.instance.currentUser?.uid;

  static Future<List<Map<String, dynamic>>> rows(String table) async {
    final id = uid;
    if (id == null) return const [];
    return Supabase.instance.client
        .from(table)
        .select()
        .eq('firebase_uid', id)
        .order(table == 'watch_history' ? 'updated_at' : 'created_at',
            ascending: false);
  }

  /// Posisi terakhir untuk episode ini, atau nol.
  static Future<Duration> resumePosition(
      String animeId, String episodeId) async {
    final id = uid;
    if (id == null) return Duration.zero;
    try {
      final row = await Supabase.instance.client
          .from('watch_history')
          .select('episode_id, position_seconds, duration_seconds')
          .eq('firebase_uid', id)
          .eq('anime_id', animeId)
          .maybeSingle();
      if (row == null || row['episode_id'] != episodeId) return Duration.zero;
      final pos = (row['position_seconds'] as num?)?.toInt() ?? 0;
      final dur = (row['duration_seconds'] as num?)?.toInt() ?? 0;
      // Hampir tamat: mulai dari awal.
      if (dur > 0 && pos > dur - 30) return Duration.zero;
      return Duration(seconds: pos);
    } catch (_) {
      return Duration.zero;
    }
  }

  /// Buat dokumen role super admin untuk akun pemilik. Izinnya diperiksa
  /// ulang oleh firestore.rules, jadi akun lain tidak bisa melakukannya.
  static Future<void> ensureSuperAdmin(User user) async {
    if (user.email != AppConfig.superAdminEmail || !user.emailVerified) return;
    final ref =
        FirebaseFirestore.instance.collection('user_roles').doc(user.uid);
    try {
      if ((await ref.get()).data()?['role'] == 'super_admin') return;
      await ref.set({'role': 'super_admin', 'permissions': <String>[]});
    } catch (_) {
      // Offline atau rules belum di-deploy; dicoba lagi saat app dibuka.
    }
  }

  /// Dibutuhkan komunitas (username, avatar, mention). Field mengikuti
  /// firestore.rules.
  static Future<void> ensureProfile(User user) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final name = (user.displayName ?? '').trim();
    final photo = user.photoURL;
    final data = <String, dynamic>{
      'uid': user.uid,
      'email': user.email ?? '',
      'photoUrl': photo != null && photo.startsWith('https://') ? photo : null,
      'provider': 'google',
      'updatedAt': FieldValue.serverTimestamp(),
    };
    try {
      if ((await ref.get()).exists) {
        // Nama dan foto yang diubah pengguna jangan ditimpa data Google.
        await ref.set({...data}..remove('photoUrl'), SetOptions(merge: true));
      } else {
        final safe = name.isEmpty ? 'Pengguna XSTREAM' : name;
        await ref.set({
          ...data,
          'displayName': safe.length > 120 ? safe.substring(0, 120) : safe,
          'totalWatchMinutes': 0,
          'watchedCount': 0,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (_) {
      // Offline atau rules belum di-deploy; dicoba lagi saat login berikutnya.
    }
  }
}
