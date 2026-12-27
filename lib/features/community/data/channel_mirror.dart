import 'package:supabase_flutter/supabase_flutter.dart';

/// Salinan daftar komunitas di Supabase. Firestore tetap sumber utama untuk
/// chat; tabel ini hanya boleh ditulis super admin (lihat supabase_schema.sql).
class ChannelMirror {
  static const _table = 'community_channels';

  /// Upsert banyak sekaligus, supaya kategori yang dulu gagal ikut tersalin.
  static Future<void> saveAll(Map<String, Map<String, dynamic>> channels) =>
      Supabase.instance.client.from(_table).upsert([
        for (final MapEntry(key: id, value: channel) in channels.entries)
          {
            'id': id,
            'name': channel['name'] ?? id,
            'slug': channel['slug'] ?? id,
            'description': channel['description'] ?? '',
            'type': channel['type'] ?? 'custom',
            'write_role': channel['writeRole'] ?? 'all',
            'sort_order': channel['order'] ?? 0,
          },
      ]);

  static Future<void> delete(String id) =>
      Supabase.instance.client.from(_table).delete().eq('id', id);
}
