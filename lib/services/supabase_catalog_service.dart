import 'package:booking/core/config/supabase_config.dart';
import 'package:booking/core/utils/movie_poster_uploader.dart';
import 'package:booking/data/mock_data.dart';
import 'package:booking/models/cast_model.dart' as cast_model;
import 'package:booking/models/movie_model.dart';
import 'package:booking/models/seat_row_model.dart';
import 'package:booking/models/theater_model.dart';
import 'package:booking/services/auth_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Supabase is the source of truth for the shared Movix catalog.
///
/// The existing widgets currently consume the in-memory MockData collections;
/// this service only uses those collections as a UI cache. No catalog data is
/// read from or written to SharedPreferences by this service.
class SupabaseCatalogService {
  SupabaseCatalogService._();

  static final SupabaseCatalogService instance = SupabaseCatalogService._();

  static const String mediaBucket = 'movie-media';
  static const List<String> theaterIds = ['Kairali', 'Nila'];

  final ValueNotifier<int> dataVersion = ValueNotifier<int>(0);
  RealtimeChannel? _channel;
  bool _reloadInProgress = false;

  SupabaseClient get _client {
    if (!SupabaseConfig.isConfigured) {
      throw StateError('Supabase is not configured for this build.');
    }
    return Supabase.instance.client;
  }

  Future<void> loadForProfile(UserProfile profile) async {
    if (!profile.isActive) {
      throw StateError('An active Movix profile is required.');
    }
    try {
      await _importLegacyCacheOnce(profile);
    } catch (error, stackTrace) {
      debugPrint('[SupabaseCatalog] Legacy import skipped: $error\n$stackTrace');
    }
    await _loadRemote();
    await _watchCatalog();
  }

  /// Fetches movies owned by [ownerId] directly from Supabase `movies`,
  /// along with cast and schedules for [theaterId], updating the shared cache.
  Future<List<MovieModel>> fetchOwnerMovies({
    required String ownerId,
    required String theaterId,
  }) async {
    if (ownerId.trim().isEmpty) {
      throw StateError('A logged-in owner account is required.');
    }
    debugPrint(
      '[OWNER_MOVIES] Supabase query: public.movies '
      'owner_id="${_diagnosticUid(ownerId)}", theater_id="$theaterId"',
    );
    // Movie rows are the required result. A failed cast or schedule query
    // must not discard successfully fetched movies and leave this screen empty.
    final movieRows = _asRows(
      await _client
          .from('movies')
          .select()
          .eq('owner_id', ownerId)
          .eq('theater_id', theaterId)
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 15)),
    );
    final supportRows = await Future.wait([
      _fetchOwnerCastRows(theaterId, ownerId),
      _fetchOwnerScheduleRows(theaterId, ownerId),
    ]);
    final castRows = supportRows[0];
    final scheduleRows = supportRows[1];
    debugPrint(
      '[OWNER_MOVIES] Supabase result counts: movies=${movieRows.length}, '
      'movie_cast=${castRows.length}, show_schedules=${scheduleRows.length}',
    );

    final ownerMovies = <MovieModel>[];
    final titleByCompositeId = <String, String>{};
    for (final row in movieRows) {
      final rowTheater = _string(row['theater_id'], theaterId);
      final movieId = _string(row['id']);
      final title = _string(row['title']);
      final genres = _strings(row['genres']);
      final language = _string(row['language']);
      titleByCompositeId['$rowTheater/$movieId'] = title;
      try {
        ownerMovies.add(MovieModel.fromJson({
          'id': movieId,
          'title': title,
          'description': _string(row['description']),
          // MovieModel uses genres.first for the Owner card subtitle. Preserve
          // the stored language for legacy rows whose genres array is empty.
          'genres': genres.isNotEmpty
              ? genres
              : language.isNotEmpty
              ? [language]
              : const <String>[],
          'language': language,
          'duration': _string(row['duration']),
          'rating': _number(row['rating']),
          'certification': _string(row['certification'], 'UA'),
          'posterUrl': _string(row['poster_url']),
          'bannerUrl': _string(row['banner_url']),
          'trailerUrl': _string(row['trailer_url']),
          'theaters': [rowTheater],
          'isActive': row['is_active'] != false,
        }));
      } catch (error, stackTrace) {
        debugPrint(
          '[OWNER_MOVIES] MovieModel parse failed: id="$movieId", '
          'title="$title", columns=${row.keys.toList()}, error=$error\n'
          '$stackTrace',
        );
        Error.throwWithStackTrace(
          FormatException(
            'Could not parse movies row id="$movieId", title="$title": $error',
          ),
          stackTrace,
        );
      }
    }

    // Merge owner movies into MockData without discarding movies from other theaters.
    final ownerIds = ownerMovies.map((m) => m.id).toSet();
    MockData.allMovies.removeWhere(
      (m) =>
          ownerIds.contains(m.id) ||
          m.theaters.any((t) => MockData.theaterMatches(t, theaterId)),
    );
    MockData.allMovies.insertAll(0, ownerMovies);
    MockData.syncFeaturedMovies();

    for (final title in titleByCompositeId.values) {
      MockData.movieCast.remove(title);
    }
    for (final row in castRows) {
      final title =
          titleByCompositeId['${_string(row['theater_id'])}/${_string(row['movie_id'])}'];
      if (title == null) continue;
      MockData.movieCast
          .putIfAbsent(title, () => [])
          .add(
            cast_model.CastModel(
              name: _string(row['name']),
              role: _string(row['role'], 'ACTOR'),
            ),
          );
    }

    for (final dateMap in MockData.movieSchedules.values) {
      for (final theaterMap in dateMap.values) {
        theaterMap.remove(theaterId);
      }
    }
    for (final row in scheduleRows) {
      final movieTitle =
          titleByCompositeId['${_string(row['theater_id'])}/${_string(row['movie_id'])}'];
      if (movieTitle == null) continue;
      MockData.movieSchedules
          .putIfAbsent(movieTitle, () => {})
          .putIfAbsent(_string(row['schedule_date']), () => {})
          .putIfAbsent(_string(row['theater_id']), () => {})
          .putIfAbsent(_string(row['screen_name']), () => [])
          .add(_string(row['show_time']));
    }

    return ownerMovies;
  }

  /// Copies each device's old SharedPreferences catalog to Supabase once.
  /// The old keys remain untouched. `ignoreDuplicates` means this import never
  /// overwrites rows already migrated or edited in Supabase.
  Future<void> _importLegacyCacheOnce(UserProfile profile) async {
    if (profile.role == UserRole.user) return;
    final preferences = await SharedPreferences.getInstance();
    final importKey = 'supabaseCatalogImportV1:${profile.uid}';
    if (preferences.getBool(importKey) == true) return;

    final targets = profile.role == UserRole.owner
        ? [profile.assignedTheater!]
        : theaterIds;
    for (final theaterId in targets) {
      for (final movie in MockData.allMovies.where(
        (item) =>
            item.theaters.isEmpty ||
            item.theaters.any(
              (theater) => MockData.theaterMatches(theater, theaterId),
            ),
      )) {
        var posterUrl = movie.posterUrl;
        var bannerUrl = movie.bannerUrl;
        try {
          posterUrl = await _storeImage(
            posterUrl,
            theaterId,
            movie.id,
            'poster',
          );
          bannerUrl = movie.bannerUrl == movie.posterUrl
              ? posterUrl
              : await _storeImage(bannerUrl, theaterId, movie.id, 'banner');
        } catch (error, stackTrace) {
          debugPrint(
            '[SupabaseCatalog] Legacy poster import skipped for '
            '${movie.id}: $error\n$stackTrace',
          );
          if (!posterUrl.startsWith('http')) posterUrl = '';
          if (!bannerUrl.startsWith('http')) bannerUrl = posterUrl;
        }
        final imported = movie.copyWith(
          posterUrl: posterUrl,
          bannerUrl: bannerUrl,
          theaters: [theaterId],
        );
        await _client
            .from('movies')
            .upsert(
              _movieRow(imported, theaterId: theaterId, ownerUid: profile.uid),
              onConflict: 'theater_id,id',
              ignoreDuplicates: true,
            );

        final cast =
            MockData.movieCast[movie.title] ?? const <cast_model.CastModel>[];
        if (cast.isNotEmpty) {
          final castRows = <Map<String, dynamic>>[];
          for (var index = 0; index < cast.length; index++) {
            final member = cast[index];
            castRows.add({
              'theater_id': theaterId,
              'movie_id': movie.id,
              'name': member.name,
              'role': member.role,
              'sort_order': index,
              'owner_uid': profile.uid,
            });
          }
          await _client
              .from('movie_cast')
              .upsert(
                castRows,
                onConflict: 'theater_id,movie_id,sort_order',
                ignoreDuplicates: true,
              );
        }
      }

      final prices =
          MockData.screenPrices[theaterId] ?? const <String, double>{};
      final layouts =
          MockData.screenLayouts[theaterId] ?? const <String, List<SeatRow>>{};
      final screenNames = {...prices.keys, ...layouts.keys};
      if (screenNames.isNotEmpty) {
        await _client
            .from('screens')
            .upsert(
              screenNames
                  .map(
                    (screenName) => {
                      'theater_id': theaterId,
                      'screen_name': screenName,
                      'capacity':
                          MockData.screenCapacities[theaterId]?[screenName] ??
                          (layouts[screenName] ?? const <SeatRow>[]).fold<int>(
                            0,
                            (sum, seat) => sum + seat.seatCount,
                          ),
                      'ticket_price': prices[screenName] ?? 0,
                      'seat_layout': (layouts[screenName] ?? const <SeatRow>[])
                          .map((seat) => seat.toJson())
                          .toList(),
                      'is_active': true,
                    },
                  )
                  .toList(),
              onConflict: 'theater_id,screen_name',
              ignoreDuplicates: true,
            );
      }

      final movieIdsByTitle = {
        for (final movie in MockData.allMovies)
          movie.title.trim().toLowerCase(): movie.id,
      };
      final scheduleRows = <Map<String, dynamic>>[];
      for (final movieEntry in MockData.movieSchedules.entries) {
        final movieId = movieIdsByTitle[movieEntry.key.trim().toLowerCase()];
        if (movieId == null) continue;
        for (final dateEntry in movieEntry.value.entries) {
          for (final theaterEntry in dateEntry.value.entries) {
            if (!MockData.theaterMatches(theaterEntry.key, theaterId)) continue;
            for (final screenEntry in theaterEntry.value.entries) {
              for (final time in screenEntry.value) {
                scheduleRows.add({
                  'theater_id': theaterId,
                  'movie_id': movieId,
                  'schedule_date': dateEntry.key,
                  'screen_name': screenEntry.key,
                  'show_time': time,
                  'owner_uid': profile.uid,
                });
              }
            }
          }
        }
      }
      if (scheduleRows.isNotEmpty) {
        await _client
            .from('show_schedules')
            .upsert(
              scheduleRows,
              onConflict:
                  'theater_id,movie_id,schedule_date,screen_name,show_time',
              ignoreDuplicates: true,
            );
      }
    }
    await preferences.setBool(importKey, true);
  }

  Future<void> _loadRemote() async {
    final results = await Future.wait([
      _client.from('theaters').select(),
      _client.from('screens').select(),
      _client.from('movies').select(),
      _client.from('movie_cast').select().order('sort_order'),
      _client.from('show_schedules').select(),
      _client.from('movie_ratings').select('movie_title, rating'),
    ]);
    final theaterRows = _asRows(results[0]);
    final screenRows = _asRows(results[1]);
    final movieRows = _asRows(results[2]);
    final castRows = _asRows(results[3]);
    final scheduleRows = _asRows(results[4]);
    final ratingRows = _asRows(results[5]);

    MockData.theaters = theaterRows.map((row) {
      return TheaterModel(
        name: _string(row['name'], row['id']),
        type: _string(row['theater_type']),
        showtimes: _strings(row['default_showtimes']),
      );
    }).toList();

    MockData.screenPrices = {};
    MockData.screenCapacities = {};
    MockData.screenLayouts = {};
    for (final row in screenRows) {
      final theaterId = _string(row['theater_id']);
      final screenName = _string(row['screen_name']);
      MockData.screenPrices.putIfAbsent(theaterId, () => {})[screenName] =
          _number(row['ticket_price']);
      MockData.screenCapacities.putIfAbsent(theaterId, () => {})[screenName] =
          row['capacity'] is num ? (row['capacity'] as num).toInt() : 0;
      MockData.screenLayouts.putIfAbsent(theaterId, () => {})[screenName] =
          _seatRows(row['seat_layout']);
    }

    final moviesByKey = <String, MovieModel>{};
    for (final row in movieRows) {
      final theaterId = _string(row['theater_id']);
      final movieId = _string(row['id']);
      final data = <String, dynamic>{
        'id': movieId,
        'title': _string(row['title']),
        'description': _string(row['description']),
        'genres': _strings(row['genres']),
        'language': _string(row['language']),
        'duration': _string(row['duration']),
        'rating': _number(row['rating']),
        'certification': _string(row['certification'], 'UA'),
        'posterUrl': _string(row['poster_url']),
        'bannerUrl': _string(row['banner_url']),
        'trailerUrl': _string(row['trailer_url']),
        'theaters': [theaterId],
        'isActive': row['is_active'] == true,
      };
      final movie = MovieModel.fromJson(data);
      final key = movieId.isNotEmpty ? movieId : movie.title.toLowerCase();
      final previous = moviesByKey[key];
      moviesByKey[key] = previous == null
          ? movie
          : previous.copyWith(
              theaters: {...previous.theaters, theaterId}.toList(),
            );
    }
    MockData.allMovies = MockData.deduplicateMovies(
      moviesByKey.values.toList(),
    );
    MockData.featuredMovies = MockData.allMovies
        .where((movie) => movie.isActive)
        .toList();
    MockData.syncFeaturedMovies();

    MockData.movieCast = {};
    final titleByCompositeId = {
      for (final row in movieRows)
        '${_string(row['theater_id'])}/${_string(row['id'])}': _string(
          row['title'],
        ),
    };
    for (final row in castRows) {
      final title =
          titleByCompositeId['${_string(row['theater_id'])}/${_string(row['movie_id'])}'];
      if (title == null) continue;
      MockData.movieCast
          .putIfAbsent(title, () => [])
          .add(
            cast_model.CastModel(
              name: _string(row['name']),
              role: _string(row['role'], 'ACTOR'),
            ),
          );
    }

    MockData.movieSchedules = {};
    for (final row in scheduleRows) {
      final movieTitle =
          titleByCompositeId['${_string(row['theater_id'])}/${_string(row['movie_id'])}'];
      if (movieTitle == null) continue;
      MockData.movieSchedules
          .putIfAbsent(movieTitle, () => {})
          .putIfAbsent(_string(row['schedule_date']), () => {})
          .putIfAbsent(_string(row['theater_id']), () => {})
          .putIfAbsent(_string(row['screen_name']), () => [])
          .add(_string(row['show_time']));
    }
    MockData.supabaseMovieRatings = {};
    for (final row in ratingRows) {
      MockData.supabaseMovieRatings
          .putIfAbsent(_string(row['movie_title']), () => [])
          .add(_number(row['rating']));
    }
    dataVersion.value++;
  }

  Future<void> _watchCatalog() async {
    await _channel?.unsubscribe();
    final channel = _client.channel('movix-catalog');
    for (final table in [
      'theaters',
      'screens',
      'movies',
      'movie_cast',
      'show_schedules',
      'movie_ratings',
    ]) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => _scheduleReload(),
      );
    }
    _channel = channel..subscribe();
  }

  void _scheduleReload() {
    if (_reloadInProgress) return;
    _reloadInProgress = true;
    _loadRemote()
        .catchError((Object error, StackTrace stackTrace) {
          debugPrint(
            '[SupabaseCatalog] Realtime reload failed: $error\n$stackTrace',
          );
        })
        .whenComplete(() => _reloadInProgress = false);
  }

  Future<void> disposeRealtime() async {
    await _channel?.unsubscribe();
    _channel = null;
  }

  Future<MovieModel> saveOwnerMovie({
    required MovieModel movie,
    required String theaterId,
  }) async {
    _requireOwnerTheater(theaterId);
    final uid = _uid;
    final posterUrl = await _storeImage(
      movie.posterUrl,
      theaterId,
      movie.id,
      'poster',
    );
    final bannerUrl = movie.bannerUrl == movie.posterUrl
        ? posterUrl
        : await _storeImage(movie.bannerUrl, theaterId, movie.id, 'banner');
    final saved = movie.copyWith(
      posterUrl: posterUrl,
      bannerUrl: bannerUrl,
      theaters: [theaterId],
    );
    await _client
        .from('movies')
        .upsert(
          _movieRow(saved, theaterId: theaterId, ownerUid: uid),
          onConflict: 'theater_id,id',
        );
    await _saveCast(saved, theaterId, uid);
    await _replaceMovieCache(saved);
    return saved;
  }

  Future<void> deleteOwnerMovie({
    required String movieId,
    required String theaterId,
  }) async {
    _requireOwnerTheater(theaterId);
    final deleted = await _client
        .from('movies')
        .delete()
        .match({
          'theater_id': theaterId,
          'id': movieId,
          'owner_id': _uid,
        })
        .select('id');
    if (deleted.isEmpty) {
      throw StateError(
        'Movie could not be deleted (not found or permission denied by RLS).',
      );
    }
    try {
      final prefix = '$theaterId/$movieId';
      final objects = await _client.storage
          .from(mediaBucket)
          .list(path: prefix);
      if (objects.isNotEmpty) {
        await _client.storage
            .from(mediaBucket)
            .remove(objects.map((object) => '$prefix/${object.name}').toList());
      }
    } catch (error, stackTrace) {
      debugPrint(
        '[SupabaseCatalog] Movie image cleanup failed for '
        '$theaterId/$movieId: $error\n$stackTrace',
      );
    }
    final movie = _firstOrNull(
      MockData.allMovies.where((item) => item.id == movieId),
    );
    if (movie != null) {
      MockData.movieSchedules.remove(movie.title);
      MockData.movieCast.remove(movie.title);
    }
    MockData.allMovies.removeWhere((item) => item.id == movieId);
    MockData.featuredMovies.removeWhere((item) => item.id == movieId);
    dataVersion.value++;
  }

  Future<void> saveAdminMovie(MovieModel movie) async {
    _requireAdmin();
    final savedMovies = <MovieModel>[];
    for (final theaterId in movie.theaters.where(theaterIds.contains)) {
      final current = await _client
          .from('movies')
          .select('owner_id, owner_uid')
          .eq('theater_id', theaterId)
          .eq('id', movie.id)
          .maybeSingle();
      final posterUrl = await _storeImage(
        movie.posterUrl,
        theaterId,
        movie.id,
        'poster',
      );
      final bannerUrl = movie.bannerUrl == movie.posterUrl
          ? posterUrl
          : await _storeImage(movie.bannerUrl, theaterId, movie.id, 'banner');
      final saved = movie.copyWith(
        posterUrl: posterUrl,
        bannerUrl: bannerUrl,
        theaters: [theaterId],
      );
      savedMovies.add(saved);
      await _client
          .from('movies')
          .upsert(
            _movieRow(
              saved,
              theaterId: theaterId,
              ownerUid: _string(
                current?['owner_id'],
                _string(current?['owner_uid'], _uid),
              ),
            ),
            onConflict: 'theater_id,id',
          );
      await _saveCast(saved, theaterId, _uid);
    }
    if (savedMovies.isNotEmpty) {
      final merged = savedMovies.first.copyWith(
        theaters: savedMovies.map((item) => item.theaters.single).toList(),
      );
      await _replaceMovieCache(merged);
    }
  }

  /// Persists the current theater's schedules from the schedule editor's
  /// in-memory editing state. RLS independently restricts the theater scope.
  Future<void> saveTheaterSchedules(String theaterId) async {
    _requireManageTheater(theaterId);
    final rows = <Map<String, dynamic>>[];
    for (final movieEntry in MockData.movieSchedules.entries) {
      final movie = _firstOrNull(
        MockData.allMovies.where(
          (item) => item.title.toLowerCase() == movieEntry.key.toLowerCase(),
        ),
      );
      if (movie == null) continue;
      for (final dateEntry in movieEntry.value.entries) {
        for (final theaterEntry in dateEntry.value.entries) {
          if (theaterEntry.key != theaterId) continue;
          for (final screenEntry in theaterEntry.value.entries) {
            for (final time in screenEntry.value) {
              rows.add({
                'theater_id': theaterId,
                'movie_id': movie.id,
                'schedule_date': dateEntry.key,
                'screen_name': screenEntry.key,
                'show_time': time,
              });
            }
          }
        }
      }
    }
    await _client.rpc(
      'replace_theater_schedules',
      params: {'p_theater_id': theaterId, 'p_schedules': rows},
    );
    dataVersion.value++;
  }

  Future<void> saveTheaterScreens(String theaterId) async {
    _requireManageTheater(theaterId);
    final prices = MockData.screenPrices[theaterId] ?? const <String, double>{};
    final layouts =
        MockData.screenLayouts[theaterId] ?? const <String, List<SeatRow>>{};
    final names = {...prices.keys, ...layouts.keys};
    final rows = names
        .map(
          (screenName) => {
            'theater_id': theaterId,
            'screen_name': screenName,
            'capacity':
                MockData.screenCapacities[theaterId]?[screenName] ??
                (layouts[screenName] ?? const <SeatRow>[]).fold<int>(
                  0,
                  (sum, seat) => sum + seat.seatCount,
                ),
            'ticket_price': prices[screenName] ?? 0,
            'seat_layout': (layouts[screenName] ?? const <SeatRow>[])
                .map((seat) => seat.toJson())
                .toList(),
            'is_active': true,
          },
        )
        .toList();
    if (rows.isNotEmpty) {
      await _client
          .from('screens')
          .upsert(rows, onConflict: 'theater_id,screen_name');
    }
    dataVersion.value++;
  }

  Future<void> saveTheater(TheaterModel theater) async {
    _requireAdmin();
    await _client.from('theaters').upsert({
      'id': theater.name,
      'name': theater.name,
      'theater_type': theater.type,
      'default_showtimes': theater.showtimes,
    }, onConflict: 'id');
    dataVersion.value++;
  }

  /// Saves the signed-in regular user's rating for a movie. The database
  /// enforces the role and user UID through RLS; upsert keeps one rating
  /// per user and movie title.
  Future<void> saveMovieRating(String movieTitle, double rating) async {
    final profile = AuthService.instance.cachedProfile;
    if (profile == null || profile.role != UserRole.user || !profile.isActive) {
      throw StateError('An active regular user is required to rate movies.');
    }
    if (rating < 0 || rating > 5) {
      throw RangeError.range(rating, 0, 5, 'rating');
    }
    await _client.from('movie_ratings').upsert({
      'movie_title': movieTitle,
      'user_uid': profile.uid,
      'rating': rating,
    }, onConflict: 'movie_title,user_uid');
    await _loadRemote();
  }

  void _requireOwnerTheater(String theaterId) {
    final profile = AuthService.instance.cachedProfile;
    if (profile?.role != UserRole.owner ||
        profile?.assignedTheater != theaterId ||
        !theaterIds.contains(theaterId)) {
      throw StateError('This owner cannot manage the selected theater.');
    }
  }

  void _requireManageTheater(String theaterId) {
    final profile = AuthService.instance.cachedProfile;
    if (profile == null ||
        (profile.role == UserRole.owner &&
            profile.assignedTheater != theaterId) ||
        (profile.role != UserRole.owner && profile.role != UserRole.admin)) {
      throw StateError('The signed-in account cannot manage this theater.');
    }
  }

  void _requireAdmin() {
    if (AuthService.instance.cachedProfile?.role != UserRole.admin) {
      throw StateError('Admin authorization is required.');
    }
  }

  String get _uid {
    final uid = AuthService.instance.currentUserId;
    if (uid == null || uid.isEmpty) {
      throw StateError('An authenticated user is required.');
    }
    return uid;
  }

  Map<String, dynamic> _movieRow(
    MovieModel movie, {
    required String theaterId,
    required String ownerUid,
  }) => {
    'theater_id': theaterId,
    'id': movie.id,
    'title': movie.title,
    'description': movie.description,
    'genres': movie.genres,
    'language': movie.genres.isNotEmpty ? movie.genres.first : '',
    'duration': movie.duration,
    'rating': movie.rating,
    'certification': movie.certification,
    'poster_url': movie.posterUrl,
    'banner_url': movie.bannerUrl,
    'trailer_url': movie.trailerUrl,
    'is_active': movie.isActive,
    'owner_uid': ownerUid,
    'owner_id': ownerUid,
  };

  Future<void> _saveCast(MovieModel movie, String theaterId, String uid) async {
    await _client.from('movie_cast').delete().match({
      'theater_id': theaterId,
      'movie_id': movie.id,
    });
    final cast =
        MockData.movieCast[movie.title] ?? const <cast_model.CastModel>[];
    if (cast.isEmpty) {
      return;
    }
    final rows = <Map<String, dynamic>>[];
    for (var index = 0; index < cast.length; index++) {
      final member = cast[index];
      rows.add({
        'theater_id': theaterId,
        'movie_id': movie.id,
        'name': member.name,
        'role': member.role,
        'sort_order': index,
        'owner_uid': uid,
        'owner_id': uid,
      });
    }
    await _client.from('movie_cast').insert(rows);
  }

  Future<String> _storeImage(
    String path,
    String theaterId,
    String movieId,
    String imageName,
  ) async {
    final marker = '/storage/v1/object/public/$mediaBucket/';
    if (path.contains(marker)) return path;
    final isRemoteUrl =
        path.startsWith('http://') || path.startsWith('https://');
    try {
      final bytes = await _readImage(path);
      final extension = _imageExtension(path);
      final objectPath = '$theaterId/$movieId/$imageName.$extension';
      await _client.storage
          .from(mediaBucket)
          .uploadBinary(
            objectPath,
            bytes,
            fileOptions: FileOptions(
              contentType: _contentType(extension),
              upsert: true,
            ),
          );
      return _client.storage.from(mediaBucket).getPublicUrl(objectPath);
    } catch (error) {
      if (isRemoteUrl) {
        debugPrint(
          '[SupabaseCatalog] Using external image URL directly after mirror skip: $error',
        );
        return path;
      }
      rethrow;
    }
  }

  Future<Uint8List> _readImage(String source) async {
    if (source.startsWith('data:')) {
      return UriData.parse(source).contentAsBytes();
    }
    if (source.startsWith('assets/')) {
      final data = await rootBundle.load(source);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    }
    if (source.startsWith('http://') ||
        source.startsWith('https://') ||
        source.startsWith('blob:')) {
      final response = await http
          .get(Uri.parse(source))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError(
          'Could not fetch the selected image (HTTP ${response.statusCode}).',
        );
      }
      return response.bodyBytes;
    }
    return readLocalMovieMedia(source);
  }

  String _imageExtension(String path) {
    if (path.startsWith('data:')) {
      final mime = path.substring(5).split(';').first.toLowerCase();
      return switch (mime) {
        'image/png' => 'png',
        'image/webp' => 'webp',
        'image/gif' => 'gif',
        _ => 'jpg',
      };
    }
    final extension =
        Uri.tryParse(path)?.path.split('.').last.toLowerCase() ?? '';
    return switch (extension) {
      'png' => 'png',
      'webp' => 'webp',
      'gif' => 'gif',
      _ => 'jpg',
    };
  }

  String _contentType(String extension) => switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    _ => 'image/jpeg',
  };

  Future<void> _replaceMovieCache(MovieModel movie) async {
    final index = MockData.allMovies.indexWhere((item) => item.id == movie.id);
    if (index == -1) {
      MockData.allMovies.insert(0, movie);
    } else {
      MockData.allMovies[index] = movie;
    }
    MockData.syncFeaturedMovies();
    dataVersion.value++;
  }

  void _clearCatalogCache() {
    MockData.theaters = [];
    MockData.allMovies = [];
    MockData.featuredMovies = [];
    MockData.movieCast = {};
    MockData.movieSchedules = {};
    MockData.screenPrices = {};
    MockData.screenCapacities = {};
    MockData.screenLayouts = {};
  }

  List<Map<String, dynamic>> _asRows(dynamic value) => (value as List)
      .map((row) => Map<String, dynamic>.from(row as Map))
      .toList();

  T? _firstOrNull<T>(Iterable<T> values) {
    final iterator = values.iterator;
    return iterator.moveNext() ? iterator.current : null;
  }

  String _string(Object? value, [String fallback = '']) =>
      value is String ? value : fallback;

  String _diagnosticUid(String uid) =>
      uid.length <= 8 ? uid : '${uid.substring(0, 8)}…';

  Future<List<Map<String, dynamic>>> _fetchOwnerCastRows(
    String theaterId,
    String ownerId,
  ) async {
    try {
      final response = await _client
          .from('movie_cast')
          .select()
          .eq('theater_id', theaterId)
          .order('sort_order')
          .timeout(const Duration(seconds: 8));
      return _asRows(response);
    } catch (error, stackTrace) {
      _logOwnerMoviesSupportQueryError(
        table: 'movie_cast',
        theaterId: theaterId,
        ownerId: ownerId,
        error: error,
        stackTrace: stackTrace,
      );
      return const [];
    }
  }

  Future<List<Map<String, dynamic>>> _fetchOwnerScheduleRows(
    String theaterId,
    String ownerId,
  ) async {
    try {
      final response = await _client
          .from('show_schedules')
          .select()
          .eq('theater_id', theaterId)
          .timeout(const Duration(seconds: 8));
      return _asRows(response);
    } catch (error, stackTrace) {
      _logOwnerMoviesSupportQueryError(
        table: 'show_schedules',
        theaterId: theaterId,
        ownerId: ownerId,
        error: error,
        stackTrace: stackTrace,
      );
      return const [];
    }
  }

  void _logOwnerMoviesSupportQueryError({
    required String table,
    required String theaterId,
    required String ownerId,
    required Object error,
    required StackTrace stackTrace,
  }) {
    if (error is PostgrestException) {
      debugPrint(
        '[OWNER_MOVIES] Optional $table query failed: code=${error.code}, '
        'message=${error.message}, details=${error.details}, '
        'hint=${error.hint}, theater_id="$theaterId", '
        'owner_id="${_diagnosticUid(ownerId)}"\n$stackTrace',
      );
    } else {
      debugPrint(
        '[OWNER_MOVIES] Optional $table query failed: $error, '
        'theater_id="$theaterId", '
        'owner_id="${_diagnosticUid(ownerId)}"\n$stackTrace',
      );
    }
  }

  double _number(Object? value) => value is num ? value.toDouble() : 0;

  List<String> _strings(Object? value) => value is List
      ? value.map((item) => item.toString()).toList()
      : <String>[];

  List<SeatRow> _seatRows(Object? value) {
    if (value is! List) return [];
    return value.whereType<Map>().map((row) {
      final data = Map<String, dynamic>.from(row);
      return SeatRow(
        rowName: _string(data['rowName']),
        seatCount: data['seatCount'] is num
            ? (data['seatCount'] as num).toInt()
            : 0,
      );
    }).toList();
  }
}
