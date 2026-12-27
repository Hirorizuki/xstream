import 'package:supabase_flutter/supabase_flutter.dart';

/// Salinan daftar komunitas di Supabase. Firestore tetap sumber utama untuk
/// chat; tabel ini hanya boleh ditulis super admin (lihat supabase_schema.sql).
class ChannelMirror {
  static const _table = 'community_channels';

  static Future<void> save(String id, Map<String, dynamic> channel) =>
      Supabase.instance.client.from(_table).upsert({
        'id': id,
        'name': channel['name'],
        'slug': channel['slug'],
        'description': channel['description'],
        'type': channel['type'],
        'write_role': channel['writeRole'],
        'sort_order': channel['order'],
      });

  static Future<void> delete(String id) =>
      Supabase.instance.client.from(_table).delete().eq('id', id);
}
