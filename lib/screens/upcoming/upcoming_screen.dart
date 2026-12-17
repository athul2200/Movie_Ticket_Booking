import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/core/constants/app_constants.dart';
import 'package:booking/data/mock_data.dart';
import 'package:booking/models/movie_model.dart';
import 'package:booking/widgets/app_image.dart';
import 'package:booking/widgets/category_chips.dart';
import 'package:booking/services/supabase_catalog_service.dart';

/// ============================================================
/// UpComing Screen — Displays owner-added movies that do NOT
/// have any scheduled showtimes yet.
/// ============================================================

class UpcomingScreen extends StatefulWidget {
  const UpcomingScreen({super.key});

  @override
  State<UpcomingScreen> createState() => _UpcomingScreenState();
}

class _UpcomingScreenState extends State<UpcomingScreen> {
  int _selectedCategoryIndex = 0;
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

  /// Owner-added movies that are active and NOT scheduled for showtimes.
  List<MovieModel> get _filteredUpcomingMovies {
    final unscheduledMovies = MockData.allMovies.where((m) {
      final isOwnerAddedActive = m.isActive;
      final isNotScheduled = !MockData.isMovieScheduled(m.title);
      return isOwnerAddedActive && isNotScheduled;
    }).toList();

    final uniqueMovies = MockData.deduplicateMovies(unscheduledMovies);
    final selectedCategory = MockData.categories[_selectedCategoryIndex];

    return uniqueMovies.where((movie) {
      final matchesCategory =
          selectedCategory == 'All Movies' ||
          movie.genres.any(
            (g) =>
                g.trim().toLowerCase() == selectedCategory.trim().toLowerCase(),
          );

      final matchesSearch =
          _searchQuery.isEmpty ||
          movie.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          movie.genres.any(
            (g) => g.toLowerCase().contains(_searchQuery.toLowerCase()),
          );

      return matchesCategory && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final upcomingMovies = _filteredUpcomingMovies;

    return Scaffold(
      backgroundColor: context.movixPalette.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── Custom App Bar Header ──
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
                            Icons.upcoming,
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
                                'Upcoming Movies',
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
                                'Owner added releases coming soon',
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
                            '${upcomingMovies.length} ${upcomingMovies.length == 1 ? "Movie" : "Movies"}',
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
                          hintText: 'Search upcoming movies...',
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

            // ── Category Chips ──
            SliverToBoxAdapter(
              child: CategoryChips(
                categories: MockData.categories,
                selectedIndex: _selectedCategoryIndex,
                onSelected: (index) {
                  if (_selectedCategoryIndex != index) {
                    setState(() {
                      _selectedCategoryIndex = index;
                    });
                  }
                },
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),

            // ── Upcoming Movies Cards or Empty State ──
            if (upcomingMovies.isEmpty)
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
                            Icons.upcoming_outlined,
                            size: 56,
                            color: context.movixPalette.accent,
                          ),
                        ),
                        SizedBox(height: AppSpacing.lg),
                        Text(
                          'No Upcoming Movies',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: context.movixPalette.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        SizedBox(height: AppSpacing.xs),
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
                    final movie = upcomingMovies[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: _buildUpcomingMovieCard(context, movie),
                    );
                  }, childCount: upcomingMovies.length),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
          ],
        ),
      ),
    );
  }

  /// Custom App Bar header
  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          // ── Back Button ──
          GestureDetector(
            onTap: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacementNamed(context, '/home');
              }
            },
            child: Icon(
              Icons.arrow_back,
              size: AppSizes.iconLg,
              color: context.movixPalette.textPrimary,
            ),
          ),
          SizedBox(width: AppSpacing.md),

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

  /// UpComing Movie Card design
  Widget _buildUpcomingMovieCard(BuildContext context, MovieModel movie) {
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
          // ── Poster Banner with Badges ──
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.lg),
                ),
                child: AppImage(
                  urlOrPath: movie.bannerUrl.isNotEmpty
                      ? movie.bannerUrl
                      : movie.posterUrl,
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 160,
                    color: context.movixPalette.card,
                    child: Center(
                      child: Icon(
                        Icons.movie,
                        size: 48,
                        color: context.movixPalette.textHint,
                      ),
                    ),
                  ),
                ),
              ),

              // Top dark gradient overlay for badge readability
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppRadius.lg),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black54,
                        Colors.transparent,
                        Colors.black87,
                      ],
                      stops: [0.0, 0.4, 1.0],
                    ),
                  ),
                ),
              ),

              // Coming Soon Badge
              Positioned(
                top: AppSpacing.sm,
                left: AppSpacing.sm,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: context.movixPalette.accent,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.stars,
                        size: 12,
                        color: context.movixPalette.onAccent,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'COMING SOON',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: context.movixPalette.onAccent,
                          fontWeight: FontWeight.w800,
                          fontSize: 10,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Certification Badge (UA/U)
              Positioned(
                top: AppSpacing.sm,
                right: AppSpacing.sm,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Text(
                    movie.certification.isNotEmpty ? movie.certification : 'UA',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),

              // Movie Title & Duration Overlay at bottom of poster
              Positioned(
                bottom: AppSpacing.sm,
                left: AppSpacing.md,
                right: AppSpacing.md,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      movie.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 14,
                          color: context.movixPalette.accent,
                        ),
                        SizedBox(width: 4),
                        Text(
                          movie.duration.isNotEmpty
                              ? movie.duration
                              : 'Duration TBD',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (movie.genres.isNotEmpty) ...[
                          SizedBox(width: 8),
                          Text(
                            '•',
                            style: TextStyle(color: Colors.white54),
                          ),
                          SizedBox(width: 8),
                          Text(
                            movie.genres.join(', '),
                            style: TextStyle(
                              color: context.movixPalette.accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          // ── Details Body ──
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Description Synopsis
                Text(
                  movie.description.isNotEmpty
                      ? movie.description
                      : 'No detailed synopsis provided yet for this upcoming title.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.movixPalette.textSecondary,
                    height: 1.4,
                    fontSize: 13,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: AppSpacing.md),

                // Theater Listing Badge
                if (movie.theaters.isNotEmpty)
                  Row(
                    children: [
                      Icon(
                        Icons.theater_comedy_outlined,
                        size: 14,
                        color: context.movixPalette.textHint,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Added at: ${movie.theaters.join(", ")}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: context.movixPalette.textHint,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                SizedBox(height: AppSpacing.md),

                // ── Action Buttons Row ──
                Row(
                  children: [
                    // Play Trailer button (if available)
                    if (movie.trailerUrl.trim().isNotEmpty) ...[
                      OutlinedButton.icon(
                        onPressed: () async {
                          final trailer = movie.trailerUrl.trim();
                          String formattedUrl = trailer;
                          if (!formattedUrl.startsWith('http://') &&
                              !formattedUrl.startsWith('https://')) {
                            formattedUrl = 'https://$formattedUrl';
                          }
                          final uri = Uri.parse(formattedUrl);
                          try {
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            } else {
                              await launchUrl(
                                uri,
                                mode: LaunchMode.platformDefault,
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Could not open trailer: $trailer',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                        icon: Icon(
                          Icons.play_circle_fill,
                          size: 18,
                          color: context.movixPalette.accent,
                        ),
                        label: Text('Trailer'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: context.movixPalette.accent,
                          side: BorderSide(
                            color: context.movixPalette.accent,
                            width: 1.2,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                      ),
                      SizedBox(width: AppSpacing.sm),
                    ],

                    // View Details button
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            '/movie-detail',
                            arguments: movie,
                          );
                        },
                        icon: Icon(Icons.info_outline, size: 18),
                        label: Text('View Details'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.movixPalette.surface,
                          foregroundColor: context.movixPalette.textPrimary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            side: BorderSide(
                              color: context.movixPalette.divider.withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
