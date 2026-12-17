import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/core/constants/app_constants.dart';
import 'package:booking/core/utils/ist_time_utils.dart';
import 'package:booking/data/mock_data.dart';
import 'package:booking/models/movie_model.dart';
import 'package:booking/widgets/rating_badge.dart';
import 'package:booking/widgets/app_image.dart';
import 'package:booking/services/supabase_catalog_service.dart';

/// ============================================================
/// Movie Detail Screen — Full movie info page with:
/// - Hero banner with gradient
/// - Genre tags, rating, duration
/// - Play Trailer link
/// - Synopsis
/// - Cast & Crew
/// - Available Showtimes
/// - Rating scores (Rotten, IMDB, Metacritic, Fan Favorite)
/// - Book Tickets Now CTA
/// ============================================================

class MovieDetailScreen extends StatefulWidget {
  final MovieModel movie;

  const MovieDetailScreen({super.key, required this.movie});

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  /// IST-based date labels: today, tomorrow, day-after-tomorrow.
  late final List<String> _availableDates;
  String? _selectedDate;
  String? _selectedCinema;
  String? _selectedShowtime;
  String? _selectedScreen;
  String _selectedFormat = '';

  /// Periodic timer that refreshes the UI every minute so expired shows
  /// disappear automatically while the screen is open.
  Timer? _refreshTimer;

  // We will dynamically fetch this from MockData.movieSchedules in build.

  @override
  void initState() {
    super.initState();
    SupabaseCatalogService.instance.dataVersion.addListener(_refreshMovieData);
    // Generate today / tomorrow / day-after-tomorrow labels in IST.
    _availableDates = IstTimeUtils.generateAvailableDates();
    // Refresh every 60 seconds so expired shows vanish without user interaction.
    _refreshTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (!mounted) return;
      if (_selectedShowtime != null &&
          !IstTimeUtils.isShowtimeVisible(_selectedShowtime!)) {
        if (WidgetsBinding.instance.schedulerPhase ==
            SchedulerPhase.persistentCallbacks) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _selectedScreen = null;
                _selectedShowtime = null;
                _selectedFormat = '';
              });
            }
          });
        } else {
          setState(() {
            _selectedScreen = null;
            _selectedShowtime = null;
            _selectedFormat = '';
          });
        }
      }
    });
  }

  void _refreshMovieData() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    SupabaseCatalogService.instance.dataVersion.removeListener(
      _refreshMovieData,
    );
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.movixPalette.background,
      body: Stack(
        children: [
          // ── Scrollable content ──
          CustomScrollView(
            slivers: [
              // ── Hero banner with app bar overlay ──
              SliverToBoxAdapter(child: _buildHeroBanner(context)),

              // ── Main content ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: AppSpacing.lg),

                      // ── Genre tags ──
                      _buildGenreTags(context),
                      SizedBox(height: AppSpacing.md),

                      // ── Rating & Duration row ──
                      _buildRatingDurationRow(context),
                      SizedBox(height: AppSpacing.md),

                      // ── Play Trailer ──
                      _buildPlayTrailer(context),
                      SizedBox(height: AppSpacing.xl),

                      Text(
                        widget.movie.description.isNotEmpty
                            ? widget.movie.description
                            : 'In a world where memories can be bought and sold, a detective uncovers a long-buried secret that could plunge what\'s left of society into chaos. Neon Echoes is a visually stunning journey through a future that feels all too real, exploring the boundaries of humanity and artificial existence in a high-stakes race against time.',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          height: 1.6,
                          color: context.movixPalette.textPrimary,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: AppSpacing.xxl),

                      // ── Cast & Crew ──
                      _buildCastCrew(context),
                      SizedBox(height: AppSpacing.xxl),

                      // ── Available Showtimes ──
                      _buildShowtimes(context),
                      SizedBox(height: AppSpacing.xxl),

                      // ── Rating Scores ──
                      _buildRatingScores(context),
                      SizedBox(height: AppSpacing.xxl),

                      // ── User Reviews Section ──
                      _buildMovieReviewsSection(context),

                      // Bottom padding for the fixed CTA button
                      SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // ── Fixed bottom CTA bar ──
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomCTA(context),
          ),
        ],
      ),
    );
  }

  /// Hero banner with poster image, gradient overlay, and app bar
  Widget _buildHeroBanner(BuildContext context) {
    return SizedBox(
      height: AppSizes.heroDetailBannerHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // ── Background image ──
          AppImage(
            urlOrPath: widget.movie.bannerUrl.isNotEmpty
                ? widget.movie.bannerUrl
                : widget.movie.posterUrl,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              color: context.movixPalette.textPrimary,
              child: Center(
                child: Icon(Icons.movie, size: 64, color: context.movixPalette.textHint),
              ),
            ),
          ),

          // ── Gradient overlay ──
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x66000000),
                  Colors.transparent,
                  Color(0x99000000),
                ],
                stops: [0.0, 0.4, 1.0],
              ),
            ),
          ),

          // ── App bar overlay ──
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Back button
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
                        color: Colors.white,
                        size: AppSizes.iconLg,
                      ),
                    ),

                    // Movix logo
                    // Text(
                    //   'Movix',
                    //   style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    //         color: context.movixPalette.accent,
                    //         fontWeight: FontWeight.w800,
                    //         fontSize: 18,
                    //       ),
                    // ),

                    // Share button
                    GestureDetector(
                      onTap: () {
                        // TODO: Share functionality
                      },
                      child: Icon(
                        Icons.share_outlined,
                        color: Colors.white,
                        size: AppSizes.iconLg,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Genre tags
  Widget _buildGenreTags(BuildContext context) {
    final genres = widget.movie.genres;

    return Wrap(
      spacing: AppSpacing.sm,
      children: genres.map((genre) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: context.movixPalette.surface,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            genre.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: context.movixPalette.textPrimary,
              fontSize: 11,
              letterSpacing: 0.5,
            ),
          ),
        );
      }).toList(),
    );
  }

  /// Rating (star + avg rating) and Duration (clock + duration) row
  Widget _buildRatingDurationRow(BuildContext context) {
    final avgRating = MockData.getAverageRating(widget.movie);
    return Row(
      children: [
        // ── Rating ──
        Icon(Icons.star, size: 18, color: context.movixPalette.accent),
        SizedBox(width: 4),
        Text(
          '${avgRating.toStringAsFixed(1)} / 5',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: context.movixPalette.textPrimary,
          ),
        ),
        SizedBox(width: AppSpacing.lg),

        // ── Duration ──
        Icon(Icons.access_time, size: 16, color: context.movixPalette.textSecondary),
        SizedBox(width: 4),
        Text(
          widget.movie.duration,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  /// Play Trailer link
  Widget _buildPlayTrailer(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final trailer = widget.movie.trailerUrl.trim();
        if (trailer.isNotEmpty) {
          String formattedUrl = trailer;
          if (!formattedUrl.startsWith('http://') &&
              !formattedUrl.startsWith('https://')) {
            formattedUrl = 'https://$formattedUrl';
          }
          final uri = Uri.parse(formattedUrl);
          try {
            if (await canLaunchUrl(uri)) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            } else {
              await launchUrl(uri, mode: LaunchMode.platformDefault);
            }
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Could not open trailer: $trailer')),
              );
            }
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('No trailer link provided for this movie.'),
            ),
          );
        }
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.play_circle_filled,
            size: 22,
            color: AppColors.greenAccent,
          ),
          SizedBox(width: AppSpacing.sm),
          Text(
            'Play Trailer',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppColors.greenAccent,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  /// Cast & Crew section
  Widget _buildCastCrew(BuildContext context) {
    // Use per-movie cast if available, otherwise fall back to global placeholder cast
    final castList =
        MockData.movieCast.containsKey(widget.movie.title) &&
            MockData.movieCast[widget.movie.title]!.isNotEmpty
        ? MockData.movieCast[widget.movie.title]!
        : MockData.cast;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Cast & Crew',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        SizedBox(height: AppSpacing.lg),

        if (castList.isEmpty)
          Text(
            'No cast information available.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.movixPalette.textSecondary),
          )
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: castList.map((c) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: context.movixPalette.surface,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(color: context.movixPalette.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      c.name,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: context.movixPalette.textPrimary,
                      ),
                    ),
                    Text(
                      c.role,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.movixPalette.accent,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  /// Available Showtimes section — 3-step progressive disclosure
  Widget _buildShowtimes(BuildContext context) {
    // Fetch dynamic theater data for this specific movie and selected date
    // We only try to read schedules if a date is selected, otherwise we can default to empty.
    final Map<String, Map<String, List<String>>> theaterData;
    if (_selectedDate != null) {
      theaterData =
          MockData.movieSchedules[widget.movie.title]?[_selectedDate] ?? {};
    } else {
      theaterData = {};
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Step 1: Date Selector ──
        _buildSectionHeader(context, 'Select Date'),
        SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _availableDates.map((date) {
              final isSelected = _selectedDate == date;
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        // Unselecting the date clears everything
                        _selectedDate = null;
                        _selectedCinema = null;
                        _selectedScreen = null;
                        _selectedShowtime = null;
                      } else {
                        // Selecting a new date preserves existing theater/time selections
                        _selectedDate = date;
                      }
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 100),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? context.movixPalette.accent : context.movixPalette.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: isSelected
                            ? context.movixPalette.accent
                            : context.movixPalette.divider,
                        width: isSelected ? 2 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: context.movixPalette.accent.withValues(
                                  alpha: 0.35,
                                ),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : [],
                    ),
                    child: Text(
                      date,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: isSelected
                            ? context.movixPalette.onAccent
                            : context.movixPalette.textPrimary,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        // ── Step 2: Theaters (visible after date selection) ──
        if (_selectedDate != null) ...[
          SizedBox(height: AppSpacing.xl),
          _buildSectionHeader(context, 'Select Theater'),
          SizedBox(height: AppSpacing.sm),
          Builder(
            builder: (context) {
              final validCinemas = theaterData.keys
                  .where(
                    (cinema) => MockData.theaters.any((t) => t.name == cinema),
                  )
                  .where((cinema) => widget.movie.theaters.contains(cinema))
                  .toList();

              if (validCinemas.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Row(
                    children: [
                      Icon(
                        Icons.event_busy_outlined,
                        size: 18,
                        color: context.movixPalette.textSecondary,
                      ),
                      SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'No shows scheduled for this date yet.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: context.movixPalette.textSecondary,
                                fontSize: 13,
                              ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: validCinemas.map((cinema) {
                  final isSelected = _selectedCinema == cinema;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _buildTheaterCard(
                      context,
                      cinema: cinema,
                      isSelected: isSelected,
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],

        // ── Step 3: Screens & Times (visible after theater selection) ──
        if (_selectedCinema != null) ...[
          SizedBox(height: AppSpacing.xl),
          _buildSectionHeader(context, 'Select Screen & Time'),
          SizedBox(height: AppSpacing.sm),
          Builder(
            builder: (context) {
              // Filter each screen's showtimes to only active (IST) ones.
              final activeScreens = (theaterData[_selectedCinema] ?? {}).entries
                  .map((entry) {
                    final activeTimes =
                        IstTimeUtils.filterActiveShowtimesForDate(
                          entry.value,
                          _selectedDate!,
                        );
                    return MapEntry(entry.key, activeTimes);
                  })
                  .where((entry) => entry.value.isNotEmpty)
                  .toList();

              if (activeScreens.isEmpty) {
                // All shows for this theater have started / are within 30 min.
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Row(
                    children: [
                      Icon(
                        Icons.schedule_outlined,
                        size: 18,
                        color: context.movixPalette.textSecondary,
                      ),
                      SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'No more shows available for today at this theater.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: context.movixPalette.textSecondary,
                                fontSize: 13,
                              ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: activeScreens.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _buildScreenCard(
                      context,
                      screenName: entry.key,
                      times: entry.value,
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: 16,
      ),
    );
  }

  Widget _buildTheaterCard(
    BuildContext context, {
    required String cinema,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCinema = isSelected ? null : cinema;
          // Reset downstream
          _selectedScreen = null;
          _selectedShowtime = null;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? context.movixPalette.accent.withValues(alpha: 0.1)
              : context.movixPalette.surface,
          border: Border.all(
            color: isSelected ? context.movixPalette.accent : context.movixPalette.divider,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? context.movixPalette.accent.withValues(alpha: 0.15)
                    : context.movixPalette.background,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(
                Icons.theater_comedy_outlined,
                size: 20,
                color: isSelected ? context.movixPalette.accent : context.movixPalette.textSecondary,
              ),
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cinema,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? context.movixPalette.accent
                          : context.movixPalette.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.keyboard_arrow_down
                  : Icons.keyboard_arrow_right,
              color: isSelected ? context.movixPalette.accent : context.movixPalette.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScreenCard(
    BuildContext context, {
    required String screenName,
    required List<String> times,
  }) {
    final isScreenSelected = _selectedScreen == screenName;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.movixPalette.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: isScreenSelected
              ? context.movixPalette.accent.withValues(alpha: 0.5)
              : context.movixPalette.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Screen label
          Row(
            children: [
              Icon(
                Icons.monitor_outlined,
                size: 16,
                color: context.movixPalette.textSecondary,
              ),
              SizedBox(width: 6),
              Text(
                screenName,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.sm),
          // Time slots
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: times.map((time) {
              final isTimeSelected =
                  _selectedScreen == screenName && _selectedShowtime == time;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isTimeSelected) {
                      // Unselect if already selected
                      _selectedScreen = null;
                      _selectedShowtime = null;
                      _selectedFormat = '';
                    } else {
                      // Select new time
                      _selectedScreen = screenName;
                      _selectedShowtime = time;
                      _selectedFormat = screenName.contains('IMAX')
                          ? 'IMAX'
                          : screenName.contains('Dolby')
                          ? 'Dolby'
                          : screenName.contains('4DX')
                          ? '4DX'
                          : screenName.contains('MX4D')
                          ? 'MX4D'
                          : '';
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 50),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isTimeSelected
                        ? context.movixPalette.accent
                        : context.movixPalette.background,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(
                      color: isTimeSelected
                          ? context.movixPalette.accent
                          : context.movixPalette.divider,
                      width: isTimeSelected ? 2 : 1,
                    ),
                    boxShadow: isTimeSelected
                        ? [
                            BoxShadow(
                              color: context.movixPalette.accent.withValues(alpha: 0.3),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : [],
                  ),
                  child: Text(
                    time,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: isTimeSelected
                          ? context.movixPalette.onAccent
                          : context.movixPalette.textPrimary,
                      fontWeight: isTimeSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  /// Rating scores grid (Rotten, IMDB, Metacritic, Fan Favorite)
  Widget _buildRatingScores(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: RatingBadge(value: '92%', label: 'ROTTEN'),
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: RatingBadge(value: '8.8', label: 'IMDB'),
            ),
          ],
        ),
        SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: RatingBadge(value: '82', label: 'METACRITIC'),
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: RatingBadge(
                value: '',
                label: 'FAN FAVORITE',
                icon: Icons.favorite,
                iconColor: context.movixPalette.accent,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// ── User Reviews for this selected movie ──
  Widget _buildMovieReviewsSection(BuildContext context) {
    final movieReviews = MockData.reviews.where((r) {
      return r.movieTitle.trim().toLowerCase() ==
          widget.movie.title.trim().toLowerCase();
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'User Reviews (${movieReviews.length})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            Row(
              children: [
                Icon(Icons.star, color: Color(0xFFFFD600), size: 16),
                SizedBox(width: 4),
                Text(
                  '${MockData.getAverageRating(widget.movie)} / 5',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: context.movixPalette.textPrimary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ],
        ),
        SizedBox(height: AppSpacing.md),

        // List of reviews for this selected movie
        if (movieReviews.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: context.movixPalette.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: context.movixPalette.divider),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.rate_review_outlined,
                  size: 36,
                  color: context.movixPalette.textHint,
                ),
                SizedBox(height: AppSpacing.sm),
                Text(
                  'No reviews for "${widget.movie.title}" yet.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.movixPalette.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Be the first to share your experience!',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: context.movixPalette.textHint),
                ),
              ],
            ),
          )
        else
          Column(
            children: movieReviews.map((review) {
              return Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: context.movixPalette.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: context.movixPalette.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: context.movixPalette.accent,
                          child: Text(
                            review.userInitials,
                            style: TextStyle(
                              color: context.movixPalette.onAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                review.userName,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: context.movixPalette.textPrimary,
                                      fontSize: 13,
                                    ),
                              ),
                              Row(
                                children: List.generate(
                                  5,
                                  (index) => Icon(
                                    index < review.rating
                                        ? Icons.star
                                        : Icons.star_border,
                                    color: const Color(0xFFFFD600),
                                    size: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          review.timeAgo,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: context.movixPalette.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),
                    Text(
                      '"${review.comment}"',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                        color: context.movixPalette.textPrimary,
                        height: 1.4,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  /// Fixed bottom CTA bar with "Book Tickets Now" button + bookmark icon
  Widget _buildBottomCTA(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.md,
        bottom: MediaQuery.of(context).padding.bottom + AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: context.movixPalette.background,
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowColor,
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // ── Book Tickets Now button ──
          Expanded(
            child: SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _selectedShowtime != null
                    ? () {
                        Navigator.pushNamed(
                          context,
                          '/seat-selection',
                          arguments: {
                            'movieTitle': widget.movie.title,
                            'showtime': _selectedShowtime!,
                            'cinema': _selectedCinema!,
                            'screen': _selectedScreen!,
                            'format': _selectedFormat,
                            'date': _selectedDate!.trim(),
                          },
                        );
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _selectedShowtime != null
                      ? context.movixPalette.accent
                      : context.movixPalette.surface,
                  foregroundColor: _selectedShowtime != null
                      ? context.movixPalette.onAccent
                      : context.movixPalette.textSecondary,
                  disabledBackgroundColor: context.movixPalette.surface,
                  disabledForegroundColor: context.movixPalette.textSecondary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    side: BorderSide(
                      color: _selectedShowtime != null
                          ? Colors.transparent
                          : context.movixPalette.divider,
                    ),
                  ),
                  textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                  elevation: 0,
                ),
                child: Text(
                  _selectedShowtime != null
                      ? 'Select Seats'
                      : 'Pick a Date & Time',
                ),
              ),
            ),
          ),
          SizedBox(width: AppSpacing.md),

          // ── Bookmark icon ──
          Container(
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              color: context.movixPalette.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: context.movixPalette.divider),
            ),
            child: Center(
              child: Icon(
                Icons.bookmark_border,
                size: AppSizes.iconLg,
                color: context.movixPalette.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
