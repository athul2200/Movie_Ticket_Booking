import 'package:flutter/material.dart';
import 'package:booking/models/movie_model.dart';
import 'package:booking/data/mock_data.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/core/constants/app_constants.dart';
import 'package:booking/screens/owner/widgets/admin_app_bar.dart';
import 'package:booking/screens/owner/movies_management/add_movie_screen.dart';
import 'package:booking/screens/owner/schedule_management/owner_schedule_screen.dart';
import 'package:booking/screens/owner/schedule_management/edit_schedule_dialog.dart';
import 'package:booking/widgets/app_image.dart';
import 'package:booking/services/supabase_catalog_service.dart';
import 'package:booking/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ============================================================
/// Owner Movies Screen — View movies added to theater catalog.
/// Shows added movies with filtering by theater and schedule status.
/// ============================================================

class OwnerMoviesScreen extends StatefulWidget {
  final String theaterName;
  final bool openAddOnLoad;

  const OwnerMoviesScreen({
    super.key,
    this.theaterName = 'Kairali',
    this.openAddOnLoad = false,
  });

  @override
  State<OwnerMoviesScreen> createState() => _OwnerMoviesScreenState();
}

class _OwnerMoviesScreenState extends State<OwnerMoviesScreen> {
  String _selectedScheduleFilter =
      'All'; // 'All' | 'Scheduled' | 'Not Scheduled'
  bool _isLoading = true;
  String? _errorMessage;
  List<MovieModel> _ownerMovies = const [];
  int _loadRequestId = 0;

  @override
  void initState() {
    super.initState();
    SupabaseCatalogService.instance.dataVersion.addListener(
      _onCatalogDataChanged,
    );
    _loadOwnerMovies();
    if (widget.openAddOnLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openMovieForm();
      });
    }
  }

  @override
  void dispose() {
    SupabaseCatalogService.instance.dataVersion.removeListener(
      _onCatalogDataChanged,
    );
    super.dispose();
  }

  void _onCatalogDataChanged() {
    if (!mounted) return;
    _loadOwnerMovies(showSpinner: false);
  }

  @override
  void didUpdateWidget(covariant OwnerMoviesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.theaterName != widget.theaterName) {
      _loadOwnerMovies();
    } else {
      setState(() {});
    }
  }

  String _formatLoadError(Object error) {
    if (error is PostgrestException) {
      if (error.code == '42501' ||
          error.message.toLowerCase().contains('row-level security')) {
        return 'Permission denied by Supabase RLS policy. '
            'code=${error.code}; message=${error.message}; '
            'details=${error.details}; hint=${error.hint}';
      }
      if (error.code == '42703' || error.message.contains('owner_id')) {
        return 'Database column/migration issue. code=${error.code}; '
            'message=${error.message}; details=${error.details}; '
            'hint=${error.hint}';
      }
      return 'Supabase query failed. code=${error.code}; '
          'message=${error.message}; details=${error.details}; '
          'hint=${error.hint}';
    }
    return error.toString();
  }

  Future<void> _loadOwnerMovies({bool showSpinner = true}) async {
    final requestId = ++_loadRequestId;
    final auth = AuthService.instance;
    final profile = auth.cachedProfile;
    final ownerId = auth.currentUserId;
    if (profile == null ||
        profile.role != UserRole.owner ||
        !profile.isActive ||
        ownerId == null ||
        ownerId.isEmpty ||
        profile.uid != ownerId ||
        profile.assignedTheater != widget.theaterName) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _ownerMovies = const [];
        _errorMessage = 'Owner session does not match this Movies screen. '
            'screenTheater="${widget.theaterName}"; '
            'profileRole=${profile?.role.name ?? 'missing'}; '
            'profileTheater=${profile?.assignedTheater ?? 'missing'}; '
            'authUserId=${ownerId == null ? 'missing' : _shortId(ownerId)}; '
            'profileUserId=${profile == null ? 'missing' : _shortId(profile.uid)}. '
            'Sign in again or verify the owner profile assignment.';
      });
      return;
    }

    debugPrint(
      '[OWNER_MOVIES] fetch start: theater_id="${widget.theaterName}", '
      'owner_id="${_shortId(ownerId)}", role=${profile.role.name}',
    );

    if (showSpinner && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final fetched = await SupabaseCatalogService.instance.fetchOwnerMovies(
        ownerId: ownerId,
        theaterId: widget.theaterName,
      );
      debugPrint(
        '[OWNER_MOVIES] fetch complete: theater_id="${widget.theaterName}", '
        'owner_id="${_shortId(ownerId)}", rows=${fetched.length}',
      );
      if (!mounted || requestId != _loadRequestId) return;
      setState(() {
        _ownerMovies = fetched;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (error, stackTrace) {
      final details = _formatLoadError(error);
      debugPrint(
        '[OWNER_MOVIES] fetch failed: theater_id="${widget.theaterName}", '
        'owner_id="${_shortId(ownerId)}", $details\n$stackTrace',
      );
      if (!mounted || requestId != _loadRequestId) return;
      setState(() {
        _isLoading = false;
        _errorMessage = details;
      });
    }
  }

  String _shortId(String id) =>
      id.length <= 8 ? id : '${id.substring(0, 8)}…';

  List<MovieModel> get _managedMovies {
    return _ownerMovies.where((m) {
      // Schedule filter
      final isScheduled = MockData.isMovieScheduled(
        m.title,
        widget.theaterName,
      );
      if (_selectedScheduleFilter == 'Scheduled') return isScheduled;
      if (_selectedScheduleFilter == 'Not Scheduled') return !isScheduled;
      return true;
    }).toList();
  }

  int get _theaterMovieCount => _ownerMovies.length;

  int get _scheduledCount => _ownerMovies
      .where((m) => MockData.isMovieScheduled(m.title, widget.theaterName))
      .length;

  int get _notScheduledCount => _ownerMovies
      .where((m) => !MockData.isMovieScheduled(m.title, widget.theaterName))
      .length;

  String get _sectionTitle {
    if (_selectedScheduleFilter == 'Scheduled') return 'Scheduled Movies';
    if (_selectedScheduleFilter == 'Not Scheduled') {
      return 'Not Scheduled Movies';
    }
    return 'All Added Movies';
  }

  Future<void> _openMovieForm([MovieModel? movieToEdit]) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddMovieScreen(
          theaterName: widget.theaterName,
          movieToEdit: movieToEdit,
        ),
      ),
    );
    if (result == true) {
      await _loadOwnerMovies(showSpinner: false);
    }
  }

  /// Opens the schedule editing screen directly for a scheduled movie.
  Future<void> _openEditSchedule(MovieModel movie) async {
    final saved = await EditScheduleDialog.showMultiScreen(
      context,
      movieTitle: movie.title,
      theaterName: widget.theaterName,
    );
    if (saved == true && mounted) {
      setState(() {});
    }
  }

  Widget _buildScheduleFilterChip(
    String label,
    int count, {
    IconData? icon,
    Color? activeColor,
  }) {
    final isSelected = _selectedScheduleFilter == label;
    final color = activeColor ?? context.movixPalette.accent;
    final onSelectedColor = AppColors.textOn(color);
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedScheduleFilter = label;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color : context.movixPalette.surface,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: isSelected ? color : context.movixPalette.divider,
            width: 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: isSelected ? onSelectedColor : context.movixPalette.textSecondary,
              ),
              SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? onSelectedColor : context.movixPalette.textPrimary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 13,
              ),
            ),
            SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? onSelectedColor.withValues(alpha: 0.25)
                    : context.movixPalette.background,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  color: isSelected ? onSelectedColor : context.movixPalette.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final movies = _managedMovies;
    final totalAdded = _theaterMovieCount;

    return Scaffold(
      backgroundColor: context.movixPalette.background,
      appBar: AdminAppBar(title: widget.theaterName),
      body: RefreshIndicator(
        color: context.movixPalette.accent,
        onRefresh: () => _loadOwnerMovies(showSpinner: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            // ── Header with Add Movie Action ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Movie Management',
                        style: Theme.of(context).textTheme.headlineLarge
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: context.movixPalette.textPrimary,
                            ),
                      ),
                      SizedBox(height: AppSpacing.xs),
                      Text(
                        'All movies added to your theater catalog.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _openMovieForm(),
                  icon: Icon(Icons.add, size: 18),
                  label: Text('Add Movie'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.movixPalette.accent,
                    foregroundColor: context.movixPalette.onAccent,
                    minimumSize: const Size(0, 50),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: AppSpacing.lg),

            // ── Schedule Status Filters ──
            if (_theaterMovieCount > 0) ...[
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _buildScheduleFilterChip('All', _theaterMovieCount),
                  _buildScheduleFilterChip(
                    'Scheduled',
                    _scheduledCount,
                    icon: Icons.check_circle_outline,
                    activeColor: const Color(0xFF16A34A),
                  ),
                  _buildScheduleFilterChip(
                    'Not Scheduled',
                    _notScheduledCount,
                    icon: Icons.schedule,
                    activeColor: const Color(0xFF64748B),
                  ),
                ],
              ),
              SizedBox(height: AppSpacing.lg),
            ],

            // ── Added Movies Title & Count Badge ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _sectionTitle,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: context.movixPalette.surface,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    '${movies.length} ${movies.length == 1 ? "Movie" : "Movies"}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.movixPalette.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: AppSpacing.lg),

            // ── Movies List ──
            if (_isLoading && _ownerMovies.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl * 2),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: context.movixPalette.accent),
                      SizedBox(height: AppSpacing.md),
                      Text(
                        'Loading your movies...',
                        style: TextStyle(color: context.movixPalette.textSecondary),
                      ),
                    ],
                  ),
                ),
              )
            else if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: context.movixPalette.surface,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: Colors.red.shade400.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 48,
                        color: Colors.red.shade400,
                      ),
                      SizedBox(height: AppSpacing.md),
                      Text(
                        'Unable to load movies',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: context.movixPalette.textPrimary,
                            ),
                      ),
                      SizedBox(height: AppSpacing.xs),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.red.shade300,
                        ),
                      ),
                      SizedBox(height: AppSpacing.lg),
                      ElevatedButton.icon(
                        onPressed: () => _loadOwnerMovies(),
                        icon: Icon(Icons.refresh),
                        label: Text('Retry'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.movixPalette.accent,
                          foregroundColor: context.movixPalette.onAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (movies.isEmpty && totalAdded == 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                child: Center(
                  child: Text(
                    'No movies added yet',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: context.movixPalette.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else if (movies.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _selectedScheduleFilter == 'Scheduled'
                            ? Icons.event_busy_outlined
                            : _selectedScheduleFilter == 'Not Scheduled'
                            ? Icons.task_alt_outlined
                            : Icons.movie_outlined,
                        size: 56,
                        color: context.movixPalette.textHint,
                      ),
                      SizedBox(height: AppSpacing.md),
                      Text(
                        totalAdded == 0
                            ? 'No movies added yet'
                            : _selectedScheduleFilter == 'Scheduled'
                            ? 'No Scheduled Movies'
                            : _selectedScheduleFilter == 'Not Scheduled'
                            ? 'No Unscheduled Movies'
                            : 'No movies found',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: context.movixPalette.textPrimary,
                            ),
                      ),
                      SizedBox(height: AppSpacing.xs),
                      Text(
                        totalAdded == 0
                            ? 'No movie matched this owner and theater. A row may still exist if its owner_id or theater_id differs, or if Supabase RLS filtered it. Check public.movies for owner_id="${_shortId(AuthService.instance.currentUserId ?? '')}" and theater_id="${widget.theaterName}".\n\nUse Add Movie above to add a title to this theater catalog.'
                            : _selectedScheduleFilter == 'Scheduled'
                            ? 'None of the movies in this view have scheduled showtimes.'
                            : _selectedScheduleFilter == 'Not Scheduled'
                            ? 'All movies in this view are currently scheduled with active showtimes!'
                            : 'No movies match the selected filters.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: context.movixPalette.textSecondary,
                        ),
                      ),
                      SizedBox(height: AppSpacing.lg),
                      if (totalAdded == 0)
                        ElevatedButton.icon(
                          onPressed: () => _openMovieForm(),
                          icon: Icon(Icons.add),
                          label: Text('Add Movie'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: context.movixPalette.accent,
                            foregroundColor: context.movixPalette.onAccent,
                          ),
                        )
                      else if (_selectedScheduleFilter == 'Scheduled' &&
                          _notScheduledCount > 0)
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => OwnerScheduleScreen(
                                  theaterName: widget.theaterName,
                                ),
                              ),
                            ).then((_) => setState(() {}));
                          },
                          icon: Icon(Icons.calendar_today, size: 18),
                          label: Text('Schedule Shows'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: context.movixPalette.accent,
                            foregroundColor: context.movixPalette.onAccent,
                          ),
                        )
                      else if (_selectedScheduleFilter != 'All')
                        OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              _selectedScheduleFilter = 'All';
                            });
                          },
                          icon: Icon(Icons.clear_all, size: 18),
                          label: Text('Reset Filters'),
                        ),
                    ],
                  ),
                ),
              )
            else
              ...movies.asMap().entries.map((entry) {
                final index = entry.key;
                final movie = entry.value;
                final isLive = MockData.isMovieScheduled(
                  movie.title,
                  widget.theaterName,
                );
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index < movies.length - 1 ? AppSpacing.md : 0,
                  ),
                  child: _buildManagedMovieCard(
                    movie: movie,
                    badgeText: isLive ? 'Scheduled' : 'Not Scheduled',
                    isLive: isLive,
                    onEdit: () => _openMovieForm(movie),
                    onEditSchedule: isLive
                        ? () => _openEditSchedule(movie)
                        : null,
                    onDelete: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: Text('Remove Movie'),
                          content: Text(
                            'Remove "${movie.title}" from catalog?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: Text(
                                'Remove',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        try {
                          await SupabaseCatalogService.instance
                              .deleteOwnerMovie(
                                movieId: movie.id,
                                theaterId: widget.theaterName,
                              );
                        } catch (error, stackTrace) {
                          debugPrint(
                            'Owner movie delete failed: $error\n$stackTrace',
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: Colors.red.shade700,
                                content: Text(
                                  'Movie could not be deleted: ${_formatLoadError(error)}',
                                ),
                              ),
                            );
                          }
                          return;
                        }
                        if (!mounted) return;
                        setState(() {
                          _ownerMovies.removeWhere((m) => m.id == movie.id);
                          MockData.allMovies.removeWhere(
                            (m) => m.id == movie.id,
                          );
                          MockData.featuredMovies.removeWhere(
                            (m) => m.id == movie.id,
                          );
                          MockData.movieSchedules.remove(movie.title);
                        });
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '"${movie.title}" removed successfully.',
                              ),
                              backgroundColor: context.movixPalette.accent,
                            ),
                          );
                        }
                      }
                    },
                  ),
                );
              }),
            SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }

  Widget _buildManagedMovieCard({
    required MovieModel movie,
    required String? badgeText,
    required bool isLive,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
    VoidCallback? onEditSchedule,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: context.movixPalette.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowColor.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.md),
                ),
                child: AppImage(
                  urlOrPath: movie.posterUrl,
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 140,
                    color: context.movixPalette.surface,
                    child: Center(
                      child: Icon(
                        Icons.movie,
                        size: 40,
                        color: context.movixPalette.textHint,
                      ),
                    ),
                  ),
                ),
              ),
              if (badgeText != null)
                Positioned(
                  top: AppSpacing.sm,
                  right: AppSpacing.sm,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isLive
                          ? const Color(0xFF16A34A)
                          : const Color(0xFF475569),
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isLive) ...[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: 4),
                        ] else ...[
                          Icon(
                            Icons.schedule,
                            size: 11,
                            color: Colors.white,
                          ),
                          SizedBox(width: 4),
                        ],
                        Text(
                          badgeText,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              // Remove button overlay
              Positioned(
                top: AppSpacing.sm,
                left: AppSpacing.sm,
                child: GestureDetector(
                  onTap: onDelete,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.delete_outline,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            movie.title,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 2),
                          Text(
                            '${movie.duration} • ${movie.genres.isNotEmpty ? movie.genres.first : "General"}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          if (movie.theaters.isNotEmpty) ...[
                            SizedBox(height: 6),
                            Wrap(
                              spacing: 4,
                              runSpacing: 4,
                              children: movie.theaters
                                  .map(
                                    (th) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: context.movixPalette.accent.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.sm,
                                        ),
                                      ),
                                      child: Text(
                                        th,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: context.movixPalette.accent,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                          // Schedule summary for scheduled movies
                          if (isLive) _buildScheduleSummary(movie),
                        ],
                      ),
                    ),
                    // Edit metadata button
                    ElevatedButton.icon(
                      onPressed: onEdit,
                      icon: Icon(Icons.edit_outlined, size: 16),
                      label: Text('Edit'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.movixPalette.surface,
                        foregroundColor: context.movixPalette.accent,
                        elevation: 0,
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          side: BorderSide(
                            color: context.movixPalette.accent.withValues(alpha: 0.3),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                // Edit Schedule button — only for scheduled movies
                if (onEditSchedule != null) ...[
                  SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: onEditSchedule,
                      icon: Icon(Icons.edit_calendar_outlined, size: 16),
                      label: Text('Edit Schedule'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF16A34A),
                        side: BorderSide(
                          color: Color(0xFF16A34A),
                          width: 1.2,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                      ),
                    ),
                  ),
                ],
                SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onDelete,
                    icon: Icon(Icons.delete_outline, size: 17),
                    label: Text('Remove Movie'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      side: BorderSide(color: Colors.red.shade400),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Compact schedule summary shown inside the movie card.
  Widget _buildScheduleSummary(MovieModel movie) {
    final sched = MockData.movieSchedules[movie.title] ?? {};
    final List<String> lines = [];
    sched.forEach((dateLabel, theaterMap) {
      theaterMap.forEach((th, screenMap) {
        if (MockData.theaterMatches(th, widget.theaterName)) {
          screenMap.forEach((screen, times) {
            if (times.isNotEmpty) {
              lines.add(
                '$dateLabel · $screen · ${times.take(2).join(', ')}${times.length > 2 ? '…' : ''}',
              );
            }
          });
        }
      });
    });
    if (lines.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: lines
            .map(
              (line) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.schedule,
                    size: 12,
                    color: Color(0xFF16A34A),
                  ),
                  SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      line,
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF16A34A),
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            )
            .toList(),
      ),
    );
  }
}
