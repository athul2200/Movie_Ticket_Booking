import 'package:flutter/material.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/core/constants/app_constants.dart';
import 'package:booking/data/mock_data.dart';
import 'package:booking/models/movie_model.dart';
import 'package:booking/widgets/hero_banner.dart';
import 'package:booking/widgets/category_chips.dart';
import 'package:booking/widgets/movie_card.dart';
import 'package:booking/screens/upcoming/upcoming_screen.dart';
import 'package:booking/services/auth_service.dart';
import 'package:booking/services/supabase_catalog_service.dart';

/// ============================================================
/// Home Screen — Main landing screen with:
/// - Custom app bar (location, logo, search)
/// - Hero carousel banner
/// - Upcoming movies card
/// - Category filter chips
/// - Movie grid (2 columns)
/// ============================================================

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedCategoryIndex = 0;
  late List<MovieModel> _displayedMovies;

  @override
  void initState() {
    super.initState();
    SupabaseCatalogService.instance.dataVersion.addListener(
      _onMovieDataChanged,
    );
    _updateDisplayedMovies();
    final profile = AuthService.instance.cachedProfile;
    if (profile != null) {
      SupabaseCatalogService.instance.loadForProfile(profile).catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        debugPrint('User movie catalog load failed: $error\n$stackTrace');
      });
    }
  }

  void _onMovieDataChanged() {
    if (!mounted) return;
    setState(_updateDisplayedMovies);
  }

  @override
  void dispose() {
    SupabaseCatalogService.instance.dataVersion.removeListener(
      _onMovieDataChanged,
    );
    super.dispose();
  }

  void _updateDisplayedMovies() {
    final scheduledMovies = MockData.activeScheduledMovies;
    final uniqueMovies = MockData.deduplicateMovies(scheduledMovies);
    final selectedCategory = MockData.categories[_selectedCategoryIndex];
    _displayedMovies = selectedCategory == 'All Movies'
        ? uniqueMovies
        : uniqueMovies
              .where(
                (m) => m.genres.any((g) => g.trim() == selectedCategory.trim()),
              )
              .toList();
  }

  @override
  Widget build(BuildContext context) {
    _updateDisplayedMovies();
    final scheduledMovies = MockData.activeScheduledMovies;
    final activeScheduledTitles = scheduledMovies
        .map((m) => m.title.trim().toLowerCase())
        .toSet();

    // Cross-reference featuredMovies with latest allMovies data to enforce isActive & scheduled filters
    final scheduledFeatured = MockData.featuredMovies
        .map((m) {
          return MockData.allMovies.firstWhere(
            (am) =>
                am.id == m.id ||
                am.title.trim().toLowerCase() == m.title.trim().toLowerCase(),
            orElse: () => m,
          );
        })
        .where(
          (m) =>
              m.isActive &&
              activeScheduledTitles.contains(m.title.trim().toLowerCase()),
        )
        .toList();

    final featuredRaw = scheduledFeatured.isNotEmpty
        ? scheduledFeatured
        : scheduledMovies;
    final featured = MockData.deduplicateMovies(featuredRaw);

    return Scaffold(
      backgroundColor: context.movixPalette.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── App Bar ──
            SliverToBoxAdapter(child: _buildAppBar(context)),

            // ── Hero Carousel Banner ──
            SliverToBoxAdapter(
              child: HeroBanner(
                movies: featured,
                onBookNow: (movie) {
                  if (movie.isActive) {
                    Navigator.pushNamed(
                      context,
                      '/movie-detail',
                      arguments: movie,
                    );
                  }
                },
              ),
            ),

            // ── Spacing ──
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),

            // ── Upcoming Movies Card ──
            SliverToBoxAdapter(
              child: _buildUpcomingMoviesCard(context),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),

            // ── Category Chips ──
            SliverToBoxAdapter(
              child: CategoryChips(
                categories: MockData.categories,
                selectedIndex: _selectedCategoryIndex,
                onSelected: (index) {
                  if (_selectedCategoryIndex != index) {
                    setState(() {
                      _selectedCategoryIndex = index;
                      _updateDisplayedMovies();
                    });
                  }
                },
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),

            // ── Movie Grid (2 columns) or Empty State ──
            if (_displayedMovies.isEmpty)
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
                        Icon(
                          Icons.movie_outlined,
                          size: 64,
                          color: context.movixPalette.textHint,
                        ),
                        SizedBox(height: AppSpacing.md),
                        Text(
                          'No movies available',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: context.movixPalette.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        SizedBox(height: AppSpacing.xs),
                        Text(
                          'Check back later for new releases and showtimes.',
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
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.51,
                    crossAxisSpacing: AppSpacing.lg,
                    mainAxisSpacing: AppSpacing.lg,
                  ),
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final movie = _displayedMovies[index];
                    return MovieCard(
                      movie: movie,
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          '/movie-detail',
                          arguments: movie,
                        );
                      },
                    );
                  }, childCount: _displayedMovies.length),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),

            // ── Bottom padding ──
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
          ],
        ),
      ),
    );
  }

  /// Custom App Bar matching Figma:
  /// [Location pin + "Los Angeles, CA"]  [Movix logo]  [Search icon]
  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          // ── Location ──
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

          // ── Movix Logo (text) ──
          Text(
            'Movix',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: context.movixPalette.accent,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),

          const Spacer(),

          // ── Search Icon ──
          GestureDetector(
            onTap: () {
              // TODO: Navigate to search
            },
            child: Icon(
              Icons.search,
              size: AppSizes.iconLg,
              color: context.movixPalette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  /// Upcoming Movies Section represented as a sleek Card
  Widget _buildUpcomingMoviesCard(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const UpcomingScreen()),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: context.movixPalette.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: context.movixPalette.accent.withValues(alpha: 0.25),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.shadowColor.withValues(alpha: 0.12),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      context.movixPalette.accent,
                      context.movixPalette.accent.withValues(alpha: 0.75),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  boxShadow: [
                    BoxShadow(
                      color: context.movixPalette.accent.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.upcoming,
                  color: context.movixPalette.onAccent,
                  size: 24,
                ),
              ),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Upcoming Movies',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: context.movixPalette.textPrimary,
                    fontSize: 16,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: context.movixPalette.accent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
