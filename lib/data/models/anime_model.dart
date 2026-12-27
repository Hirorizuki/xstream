class AnimeItem {
  final String id;
  final String title;
  final String? synonyms;
  final String synopsis;
  final String type;
  final String status;
  final String? year;
  final String day;
  final String? studio;
  final String? airedStart;
  final String? airedEnd;
  final int views;
  final int favorites;
  final List<String> genres;
  final String? seasonLabel;
  final String poster;
  final String cover;

  AnimeItem({
    required this.id,
    required this.title,
    this.synonyms,
    required this.synopsis,
    required this.type,
    required this.status,
    this.year,
    required this.day,
    this.studio,
    this.airedStart,
    this.airedEnd,
    required this.views,
    required this.favorites,
    required this.genres,
    this.seasonLabel,
    required this.poster,
    required this.cover,
  });

  factory AnimeItem.fromJson(Map<String, dynamic> json) {
    return AnimeItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      synonyms: json['synonyms']?.toString(),
      synopsis: (json['synopsis'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      year: json['year']?.toString(),
      day: (json['day'] ?? '').toString(),
      studio: json['studio']?.toString(),
      airedStart: json['airedStart']?.toString(),
      airedEnd: json['airedEnd']?.toString(),
      views: int.tryParse((json['views'] ?? '0').toString()) ?? 0,
      favorites: int.tryParse((json['favorites'] ?? '0').toString()) ?? 0,
      genres: (json['genres'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      seasonLabel: json['seasonLabel']?.toString(),
      poster: (json['poster'] ?? '').toString(),
      cover: (json['cover'] ?? '').toString(),
    );
  }
}

class TrailerItem {
  final String id;
  final String movieId;
  final String title;
  final String? synopsis;
  final String? youtubeUrl;
  final String poster;

  TrailerItem({
    required this.id,
    required this.movieId,
    required this.title,
    this.synopsis,
    this.youtubeUrl,
    required this.poster,
  });

  factory TrailerItem.fromJson(Map<String, dynamic> json) {
    return TrailerItem(
      id: (json['id'] ?? '').toString(),
      movieId: (json['movieId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      synopsis: json['synopsis']?.toString(),
      youtubeUrl: json['youtubeUrl']?.toString(),
      poster: (json['poster'] ?? '').toString(),
    );
  }
}

class SliderItem {
  final String id;
  final String? type;
  final String image;
  final String? link;

  SliderItem({
    required this.id,
    this.type,
    required this.image,
    this.link,
  });

  factory SliderItem.fromJson(Map<String, dynamic> json) {
    return SliderItem(
      id: (json['id'] ?? '').toString(),
      type: json['type']?.toString(),
      image: (json['image'] ?? '').toString(),
      link: json['link']?.toString(),
    );
  }
}

class HomeData {
  final List<AnimeItem> hot;
  final List<AnimeItem> newest;
  final List<AnimeItem> latestEpisodes;
  final List<AnimeItem> popular;
  final List<AnimeItem> waiting;
  final List<AnimeItem> random;
  final List<TrailerItem> trailers;
  final List<SliderItem> sliders;

  HomeData({
    required this.hot,
    required this.newest,
    required this.latestEpisodes,
    required this.popular,
    required this.waiting,
    required this.random,
    required this.trailers,
    required this.sliders,
  });

  factory HomeData.fromJson(Map<String, dynamic> json) {
    List<AnimeItem> parseAnimeList(String key) {
      return (json[key] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AnimeItem.fromJson)
          .toList();
    }

    return HomeData(
      hot: parseAnimeList('hot'),
      newest: parseAnimeList('newest'),
      latestEpisodes: parseAnimeList('latestEpisodes'),
      popular: parseAnimeList('popular'),
      waiting: parseAnimeList('waiting'),
      random: parseAnimeList('random'),
      trailers: (json['trailers'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(TrailerItem.fromJson)
          .toList(),
      sliders: (json['sliders'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(SliderItem.fromJson)
          .toList(),
    );
  }
}

class GenreItem {
  final String id;
  final String name;
  final String group;
  final String image;

  GenreItem({
    required this.id,
    required this.name,
    required this.group,
    required this.image,
  });

  factory GenreItem.fromJson(Map<String, dynamic> json) {
    return GenreItem(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      group: (json['group'] ?? 'Genre').toString(),
      image: (json['image'] ?? '').toString(),
    );
  }
}

class ExploreResult {
  final int page;
  final String sort;
  final String? keyword;
  final List<String> genreIds;
  final int total;
  final bool hasMore;
  final List<AnimeItem> items;

  ExploreResult({
    required this.page,
    required this.sort,
    this.keyword,
    required this.genreIds,
    required this.total,
    required this.hasMore,
    required this.items,
  });

  factory ExploreResult.fromJson(Map<String, dynamic> json) {
    return ExploreResult(
      page: int.tryParse((json['page'] ?? '0').toString()) ?? 0,
      sort: (json['sort'] ?? 'views').toString(),
      keyword: json['keyword']?.toString(),
      genreIds: (json['genreIds'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      total: int.tryParse((json['total'] ?? '0').toString()) ?? 0,
      hasMore: json['hasMore'] == true,
      items: (json['items'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AnimeItem.fromJson)
          .toList(),
    );
  }
}

class EpisodeItem {
  final String id;
  final String movieId;
  final String index;
  final String title;
  final int views;
  final String? releasedAt;
  final bool isNew;
  final String thumbnail;

  EpisodeItem({
    required this.id,
    required this.movieId,
    required this.index,
    required this.title,
    required this.views,
    this.releasedAt,
    required this.isNew,
    required this.thumbnail,
  });

  factory EpisodeItem.fromJson(Map<String, dynamic> json) {
    return EpisodeItem(
      id: (json['id'] ?? '').toString(),
      movieId: (json['movieId'] ?? '').toString(),
      index: (json['index'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      views: int.tryParse((json['views'] ?? '0').toString()) ?? 0,
      releasedAt: json['releasedAt']?.toString(),
      isNew: json['isNew'] == true,
      thumbnail: (json['thumbnail'] ?? '').toString(),
    );
  }
}

class AnimeDetailData {
  final AnimeItem anime;
  final EpisodeItem? firstEpisode;
  final List<AnimeItem> seasons;

  AnimeDetailData({
    required this.anime,
    this.firstEpisode,
    required this.seasons,
  });

  factory AnimeDetailData.fromJson(Map<String, dynamic> json) {
    final firstEpJson = json['firstEpisode'];
    return AnimeDetailData(
      anime: AnimeItem.fromJson(json),
      firstEpisode: firstEpJson is Map<String, dynamic>
          ? EpisodeItem.fromJson(firstEpJson)
          : null,
      seasons: (json['seasons'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AnimeItem.fromJson)
          .toList(),
    );
  }
}

class EpisodeListResult {
  final String movieId;
  final int page;
  final int total;
  final bool hasMore;
  final List<EpisodeItem> episodes;

  EpisodeListResult({
    required this.movieId,
    required this.page,
    required this.total,
    required this.hasMore,
    required this.episodes,
  });

  factory EpisodeListResult.fromJson(Map<String, dynamic> json) {
    return EpisodeListResult(
      movieId: (json['movieId'] ?? '').toString(),
      page: int.tryParse((json['page'] ?? '0').toString()) ?? 0,
      total: int.tryParse((json['total'] ?? '0').toString()) ?? 0,
      hasMore: json['hasMore'] == true,
      episodes: (json['episodes'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(EpisodeItem.fromJson)
          .toList(),
    );
  }
}

class StreamServerItem {
  final String id;
  final String serverId;
  final String name;
  final String type;
  final String quality;
  final int qualityNum;
  final double? sizeMb;
  final String? uploader;
  final String? domain;
  final String url;

  StreamServerItem({
    required this.id,
    required this.serverId,
    required this.name,
    required this.type,
    required this.quality,
    required this.qualityNum,
    this.sizeMb,
    this.uploader,
    this.domain,
    required this.url,
  });

  bool get isDirect => type.toLowerCase() == 'direct';

  factory StreamServerItem.fromJson(Map<String, dynamic> json) {
    return StreamServerItem(
      id: (json['id'] ?? '').toString(),
      serverId: (json['serverId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      quality: (json['quality'] ?? '').toString(),
      qualityNum: int.tryParse((json['qualityNum'] ?? '0').toString()) ?? 0,
      sizeMb: json['sizeMb'] != null
          ? double.tryParse(json['sizeMb'].toString())
          : null,
      uploader: json['uploader']?.toString(),
      domain: json['domain']?.toString(),
      url: (json['url'] ?? '').toString(),
    );
  }
}

class EpisodeStreamData {
  final EpisodeItem episode;
  final EpisodeItem? nextEpisode;
  final Map<String, String> streamHeaders;
  final StreamServerItem? bestDirect;
  final List<StreamServerItem> directStreams;
  final List<StreamServerItem> embedStreams;
  final List<StreamServerItem> servers;

  EpisodeStreamData({
    required this.episode,
    this.nextEpisode,
    required this.streamHeaders,
    this.bestDirect,
    required this.directStreams,
    required this.embedStreams,
    required this.servers,
  });

  factory EpisodeStreamData.fromJson(Map<String, dynamic> json) {
    final headersRaw = json['streamHeaders'] as Map<String, dynamic>? ?? {};
    final headers = headersRaw.map(
      (key, value) => MapEntry(key, value.toString()),
    );

    List<StreamServerItem> parseServers(String key) {
      return (json[key] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(StreamServerItem.fromJson)
          .toList();
    }

    final bestJson = json['bestDirect'];
    final nextJson = json['nextEpisode'];

    return EpisodeStreamData(
      episode: EpisodeItem.fromJson(
        (json['episode'] as Map<String, dynamic>? ?? {}),
      ),
      nextEpisode: nextJson is Map<String, dynamic>
          ? EpisodeItem.fromJson(nextJson)
          : null,
      streamHeaders: headers,
      bestDirect: bestJson is Map<String, dynamic>
          ? StreamServerItem.fromJson(bestJson)
          : null,
      directStreams: parseServers('directStreams'),
      embedStreams: parseServers('embedStreams'),
      servers: parseServers('servers'),
    );
  }
}
