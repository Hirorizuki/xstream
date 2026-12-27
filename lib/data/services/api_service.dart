import 'package:dio/dio.dart';
import '../../core/config/app_config.dart';
import '../models/anime_model.dart';

class ApiService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );

  Future<HomeData> getHome() async {
    final res = await _dio.get('/api/home');
    final data = res.data['data'] as Map<String, dynamic>? ?? {};
    return HomeData.fromJson(data);
  }

  /// Daftar per section: new-releases, hot, popular-section, random.
  Future<List<AnimeItem>> getSection(String section, {required int limit}) async {
    final res = await _dio.get('/api/$section', queryParameters: {'limit': limit});
    final data = res.data['data'];
    final list = data is List ? data : (data?['items'] as List? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(AnimeItem.fromJson)
        .toList();
  }

  Future<List<GenreItem>> getGenres() async {
    final res = await _dio.get('/api/genres');
    final list = res.data['data'] as List<dynamic>? ?? [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(GenreItem.fromJson)
        .toList();
  }

  Future<ExploreResult> getPopular({int page = 0}) async {
    final res = await _dio.get('/api/popular', queryParameters: {'page': page});
    final data = res.data['data'] as Map<String, dynamic>? ?? {};
    return ExploreResult.fromJson(data);
  }

  Future<ExploreResult> exploreAnime({
    String keyword = '',
    List<String> genreIds = const [],
    String sort = 'views',
    int page = 0,
  }) async {
    final query = <String, dynamic>{
      'page': page,
      'sort': sort,
      if (keyword.trim().isNotEmpty) 'keyword': keyword.trim(),
      if (genreIds.isNotEmpty) 'genre': genreIds.join(','),
    };
    final res = await _dio.get('/api/explore', queryParameters: query);
    final data = res.data['data'] as Map<String, dynamic>? ?? {};
    return ExploreResult.fromJson(data);
  }

  Future<ExploreResult> search(
    String q, {
    int page = 0,
    String sort = 'views',
    List<String> genreIds = const [],
  }) async {
    final res = await _dio.get('/api/search', queryParameters: {
      'q': q.trim(),
      'page': page,
      'sort': sort,
      if (genreIds.isNotEmpty) 'genre': genreIds.join(','),
    });
    final data = res.data['data'] as Map<String, dynamic>? ?? {};
    return ExploreResult.fromJson(data);
  }

  Future<ExploreResult> getByGenre(
    String genre, {
    int page = 0,
    String sort = 'views',
  }) async {
    final res = await _dio.get('/api/genre/$genre', queryParameters: {
      'page': page,
      'sort': sort,
    });
    final data = res.data['data'] as Map<String, dynamic>? ?? {};
    return ExploreResult.fromJson(data);
  }

  Future<Map<String, List<AnimeItem>>> getSchedule({String day = 'ALL'}) async {
    final res = await _dio.get('/api/schedule', queryParameters: {'day': day});
    final data = res.data['data'] as Map<String, dynamic>? ?? {};

    if (data['schedule'] is Map<String, dynamic>) {
      final scheduleMap = data['schedule'] as Map<String, dynamic>;
      final result = <String, List<AnimeItem>>{};
      scheduleMap.forEach((key, value) {
        result[key] = (value as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(AnimeItem.fromJson)
            .toList();
      });
      return result;
    }

    final key = (data['day'] ?? day).toString().toUpperCase();
    final items = (data['items'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(AnimeItem.fromJson)
        .toList();
    return {key: items};
  }

  Future<AnimeDetailData> getAnimeDetail(String id) async {
    final res = await _dio.get('/api/anime/$id');
    final data = res.data['data'] as Map<String, dynamic>? ?? {};
    return AnimeDetailData.fromJson(data);
  }

  Future<EpisodeListResult> getEpisodes(String id, {int page = 0}) async {
    final res = await _dio.get('/api/anime/$id/episodes', queryParameters: {
      'page': page,
    });
    final data = res.data['data'] as Map<String, dynamic>? ?? {};
    return EpisodeListResult.fromJson(data);
  }

  Future<List<EpisodeItem>> getAllEpisodes(String id, {int maxPages = 50}) async {
    final res = await _dio.get('/api/anime/$id/episodes/all', queryParameters: {
      'maxPages': maxPages,
    });
    final data = res.data['data'] as Map<String, dynamic>? ?? {};
    return (data['episodes'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(EpisodeItem.fromJson)
        .toList();
  }

  Future<EpisodeStreamData> getEpisodeStream(String episodeId) async {
    final res = await _dio.get('/api/episode/$episodeId/stream');
    final data = res.data['data'] as Map<String, dynamic>? ?? {};
    return EpisodeStreamData.fromJson(data);
  }
}