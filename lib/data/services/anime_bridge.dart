/// Menyambungkan layar nobar dan title ke API XSTREAM.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../models/anime_model.dart';
import 'api_service.dart';
import 'user_store.dart';

class AnimeEpisode {
  const AnimeEpisode(this.episodeNumber, this.episodeId);
  final int episodeNumber;
  final String episodeId;
}

class AnimeDetail {
  const AnimeDetail({
    required this.id,
    required this.title,
    required this.type,
    required this.status,
    required this.episodes,
  });
  final String id, title, type, status;
  final List<AnimeEpisode> episodes;
  String? get origin => null;
  bool get isFullDetailLoaded => true;
}

class AnimeSummary {
  const AnimeSummary(this.id, this.title, this.posterUrl, this.coverUrl);
  final String id, title;
  final String? posterUrl, coverUrl;
}

class StreamServerOption {
  const StreamServerOption({
    required this.id,
    required this.shortLabel,
    required this.url,
    required this.quality,
    required this.headers,
  });
  final String id, shortLabel, url, quality;
  final Map<String, String> headers;
  bool get isDirectVideo => true;
}

class EpisodeStream {
  const EpisodeStream(this.servers);
  final List<StreamServerOption> servers;
  bool get isDemoFallback => false;
}

class AnimeRepository {
  final _api = ApiService();

  AnimeSummary _summary(AnimeItem a) =>
      AnimeSummary(a.id, a.title, a.poster, a.cover);

  Future<List<AnimeSummary>> fetchPopular({int perPage = 20}) async =>
      (await _api.getPopular()).items.take(perPage).map(_summary).toList();

  Future<List<AnimeSummary>> fetchLatestEpisodes({int limit = 24}) async =>
      (await _api.getSection('latest-episodes', limit: limit))
          .map(_summary)
          .toList();

  Future<List<AnimeSummary>> searchAnime({required String query}) async =>
      (await _api.search(query)).items.map(_summary).toList();

  Future<AnimeDetail> fetchAnimeDetail(String id) async {
    final results = await Future.wait<Object>(
        [_api.getAnimeDetail(id), _api.getAllEpisodes(id)]);
    final anime = (results[0] as AnimeDetailData).anime;
    return AnimeDetail(
      id: anime.id,
      title: anime.title,
      type: anime.type,
      status: anime.status,
      episodes: [
        for (final e in results[1] as List<EpisodeItem>)
          AnimeEpisode(double.tryParse(e.index)?.floor() ?? 0, e.id),
      ],
    );
  }

  /// Hanya stream MP4 langsung yang bisa disinkronkan.
  Future<EpisodeStream> fetchEpisodeStream(
    String episodeId, {
    String? fallbackTitle,
    int? fallbackEpisodeNumber,
  }) async {
    final data = await _api.getEpisodeStream(episodeId);
    return EpisodeStream([
      for (final s in data.directStreams)
        StreamServerOption(
          id: s.id,
          shortLabel: s.name,
          url: AppConfig.proxyStreamUrl(s.url),
          quality: s.quality.isEmpty ? 'Auto' : s.quality,
          headers: data.streamHeaders,
        ),
    ]);
  }
}

final animeRepositoryProvider = Provider((ref) => AnimeRepository());

class HistoryEntry {
  HistoryEntry(Map<String, dynamic> r)
      : animeId = '${r['anime_id'] ?? ''}',
        title = '${r['anime_title'] ?? ''}',
        posterUrl = r['poster'] as String?,
        episodeNumber = double.tryParse('${r['episode_number']}')?.floor() ?? 1;
  final String animeId, title;
  final String? posterUrl;
  final int episodeNumber;
}

class SavedEntry {
  SavedEntry(Map<String, dynamic> r)
      : id = '${r['anime_id'] ?? ''}',
        title = '${r['title'] ?? ''}',
        posterUrl = r['poster'] as String?;
  final String id, title;
  final String? posterUrl;
  String get status => 'Watchlist';
}

final continueWatchingProvider = FutureProvider.autoDispose(
  (ref) async =>
      (await UserStore.rows('watch_history')).map(HistoryEntry.new).toList(),
);

final savedAnimeProvider = FutureProvider.autoDispose(
  (ref) async =>
      (await UserStore.rows('watchlist')).map(SavedEntry.new).toList(),
);
