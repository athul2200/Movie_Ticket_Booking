import 'package:flutter/material.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/core/constants/app_constants.dart';
import 'package:booking/data/mock_data.dart';
import 'package:booking/models/theater_model.dart';
import 'package:booking/models/movie_model.dart';
import 'package:booking/widgets/app_image.dart';
import 'package:booking/services/supabase_catalog_service.dart';

/// ============================================================
/// Theaters Screen — Displays all available theaters in the User module
/// ============================================================

class TheatersScreen extends StatefulWidget {
  const TheatersScreen({super.key});

  @override
  State<TheatersScreen> createState() => _TheatersScreenState();
}

class _TheatersScreenState extends State<TheatersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    SupabaseCatalogService.instance.dataVersion.addListener(_refreshMovies);
  }

  void _refreshMovies() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    SupabaseCatalogService.instance.dataVersion.removeListener(_refreshMovies);
    _searchController.dispose();
    super.dispose();
  }

  List<TheaterModel> get _filteredTheaters {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return MockData.theaters;
    }
    return MockData.theaters.where((theater) {
      final nameMatches = theater.name.toLowerCase().contains(query);
      final typeMatches = theater.type.toLowerCase().contains(query);
      return nameMatches || typeMatches;
    }).toList();
  }

  List<MovieModel> _getMoviesForTheater(String theaterName) {
    final movies = MockData.allMovies.where((m) {
      final matchesTheater = m.theaters.any(
        (t) => MockData.theaterMatches(t, theaterName),
      );
      final hasSchedule = MockData.isMovieScheduled(m.title, theaterName);
      return m.isActive && (matchesTheater || hasSchedule);
    }).toList();
    return MockData.deduplicateMovies(movies);
  }

  List<String> _getScreensForTheater(String theaterName) {
    final prices = MockData.screenPrices[theaterName];
    if (prices != null && prices.isNotEmpty) {
      return prices.keys.toList();
    }
    final layouts = MockData.screenLayouts[theaterName];
    if (layouts != null && layouts.isNotEmpty) {
      return layouts.keys.toList();
    }
    return ['Screen 01', 'Screen 02'];
  }

  @override
  Widget build(BuildContext context) {
    final theaters = _filteredTheaters;

    return Scaffold(
      backgroundColor: context.movixPalette.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── App Bar ──
            SliverToBoxAdapter(child: _buildAppBar(context)),

            // ── Section Title Banner ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: context.movixPalette.accent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Icon(
                            Icons.theaters,
                            color: context.movixPalette.accent,
                            size: 24,
                          ),
                        ),
                        SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Theaters',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: context.movixPalette.textPrimary,
                                    ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Explore cinemas and showtimes near you',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: context.movixPalette.textSecondary,
                                      fontSize: 12,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: context.movixPalette.surface,
                            borderRadius: BorderRadius.circular(AppRadius.full),
                            border: Border.all(
                              color: context.movixPalette.accent.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            '${theaters.length} ${theaters.length == 1 ? "Theater" : "Theaters"}',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: context.movixPalette.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: AppSpacing.md),

                    // ── Search Field (collapsible / toggleable) ──
                    if (_isSearching) ...[
                      TextField(
                        controller: _searchController,
                        autofocus: true,
                        style: TextStyle(
                          color: context.movixPalette.textPrimary,
                          fontSize: 14,
                        ),
                        onChanged: (val) =>
                            setState(() => _searchQuery = val.trim()),
                        decoration: InputDecoration(
                          hintText: 'Search theaters by name...',
                          hintStyle: TextStyle(
                            color: context.movixPalette.textHint,
                            fontSize: 13,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: context.movixPalette.accent,
                            size: 20,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              Icons.clear,
                              color: context.movixPalette.textSecondary,
                              size: 18,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                                _isSearching = false;
                              });
                            },
                          ),
                          filled: true,
                          fillColor: context.movixPalette.surface,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 16,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide(
                              color: context.movixPalette.accent,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: AppSpacing.md),
                    ],
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),

            // ── Theaters List or Empty State ──
            if (theaters.isEmpty)
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.xxl,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            color: context.movixPalette.surface,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: context.movixPalette.accent.withValues(alpha: 0.2),
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            Icons.theaters_outlined,
                            size: 56,
                            color: context.movixPalette.accent,
                          ),
                        ),
                        SizedBox(height: AppSpacing.lg),
                        Text(
                          'No Theaters Found',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: context.movixPalette.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        SizedBox(height: AppSpacing.xs),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'No theaters match "$_searchQuery".'
                              : 'No theaters are currently available.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: context.movixPalette.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final theater = theaters[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: _buildTheaterCard(context, theater),
                    );
                  }, childCount: theaters.length),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
          ],
        ),
      ),
    );
  }

  /// Custom App Bar matching User module
  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          // ── Location pin ──
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.location_on,
                size: AppSizes.iconMd,
                color: context.movixPalette.accent,
              ),
              SizedBox(width: AppSpacing.xs),
              Text(
                'Los Angeles, CA',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.movixPalette.textPrimary,
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                ),
              ),
            ],
          ),

          const Spacer(),

          // ── Movix Logo ──
          Text(
            'Movix',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: context.movixPalette.accent,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),

          const Spacer(),

          // ── Search Icon Toggle ──
          GestureDetector(
            onTap: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
            child: Icon(
              _isSearching ? Icons.close : Icons.search,
              size: AppSizes.iconLg,
              color: context.movixPalette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  /// Individual Theater Card
  Widget _buildTheaterCard(BuildContext context, TheaterModel theater) {
    final screens = _getScreensForTheater(theater.name);
    final movies = _getMoviesForTheater(theater.name);
    final prices = MockData.screenPrices[theater.name];

    return Container(
      decoration: BoxDecoration(
        color: context.movixPalette.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: context.movixPalette.divider.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowColor.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Top Header Banner with Icon & Badges ──
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.movixPalette.accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: context.movixPalette.accent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Icon(
                    Icons.theater_comedy,
                    color: context.movixPalette.accent,
                    size: 28,
                  ),
                ),
                SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              theater.name.endsWith('Theater')
                                  ? theater.name
                                  : '${theater.name} Theater',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: context.movixPalette.textPrimary,
                                    fontSize: 18,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              border: Border.all(
                                color: Colors.green.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 7,
                                  color: Colors.green,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'OPEN',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: context.movixPalette.textHint,
                          ),
                          SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Los Angeles, CA • Central Cinema Complex',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: context.movixPalette.textSecondary,
                                    fontSize: 12,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Divider(color: context.movixPalette.divider, height: 1),

          // ── Features & Screens Row ──
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.tv, size: 14, color: context.movixPalette.accent),
                    SizedBox(width: 6),
                    Text(
                      'SCREENS (${screens.length})',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.movixPalette.textSecondary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: screens.map((screen) {
                    final price = prices?[screen];
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: context.movixPalette.background,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(color: context.movixPalette.divider),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.meeting_room_outlined,
                            size: 13,
                            color: context.movixPalette.textSecondary,
                          ),
                          SizedBox(width: 5),
                          Text(
                            screen,
                            style: TextStyle(
                              color: context.movixPalette.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (price != null) ...[
                            SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: context.movixPalette.accent.withValues(
                                  alpha: 0.15,
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '₹${price.toStringAsFixed(0)}',
                                style: TextStyle(
                                  color: context.movixPalette.accent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          // ── Movies Showing at this Theater ──
          if (movies.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 4,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.local_movies_outlined,
                    size: 14,
                    color: context.movixPalette.accent,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'PLAYING AT THIS THEATER',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: context.movixPalette.textSecondary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 6),
            SizedBox(
              height: 115,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                scrollDirection: Axis.horizontal,
                itemCount: movies.length,
                separatorBuilder: (_, _) => SizedBox(width: 10),
                itemBuilder: (context, mIndex) {
                  final movie = movies[mIndex];
                  return GestureDetector(
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        '/movie-detail',
                        arguments: movie,
                      );
                    },
                    child: Container(
                      width: 112,
                      decoration: BoxDecoration(
                        color: context.movixPalette.background,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(
                          color: context.movixPalette.divider.withValues(alpha: 0.6),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AppRadius.sm),
                        ),
                        child: AppImage(
                          urlOrPath: movie.posterUrl,
                          height: 105,
                          width: 112,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            height: 105,
                            color: context.movixPalette.card,
                            child: Center(
                              child: Icon(
                                Icons.movie,
                                size: 24,
                                color: context.movixPalette.textHint,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: AppSpacing.sm),
          ],
          SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}
