import 'package:flutter/material.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/core/constants/app_constants.dart';
import 'package:booking/data/mock_data.dart';
import 'package:booking/models/seat_row_model.dart';
import 'package:booking/screens/owner/widgets/admin_app_bar.dart';
import 'package:booking/screens/seat_selection/seat_selection_screen.dart';
import 'package:booking/services/seat_reservation_service.dart';
import 'package:booking/widgets/app_image.dart';
import 'package:booking/services/supabase_catalog_service.dart';

/// Detailed view for a single cinema screen in the Owner module.
///
/// Shows movie info, revenue, and a live seating occupancy map built
/// directly from [MockData.screenLayouts] — the same data that backs
/// the user-facing seat selection screen.
class OwnerScreenDetailsScreen extends StatefulWidget {
  final String theaterName;
  final String screenName;

  const OwnerScreenDetailsScreen({
    super.key,
    this.theaterName = 'Kairali',
    this.screenName = 'Screen 01',
  });

  @override
  State<OwnerScreenDetailsScreen> createState() =>
      _OwnerScreenDetailsScreenState();
}

class _OwnerScreenDetailsScreenState extends State<OwnerScreenDetailsScreen> {
  // Key used by SeatReservationService for this screen
  late final String _screenKey;

  // Seats permanently booked via confirmed bookings
  late final Set<String> _permanentlyBooked;

  @override
  void initState() {
    super.initState();
    SupabaseCatalogService.instance.dataVersion.addListener(
      _onMovieDataChanged,
    );
    // Use a fixed showtime key for the overview (we show aggregate status)
    _screenKey = SeatReservationService.screenKey(
      cinema: widget.theaterName,
      screen: widget.screenName,
      date: '24 Apr',
      showtime: '10:00 AM',
    );

    _permanentlyBooked = MockData.bookings
        .where(
          (b) =>
              b.cinema == widget.theaterName ||
              b.cinema.startsWith('${widget.theaterName} •'),
        )
        .expand((b) => b.seats)
        .toSet();

    _permanentlyBooked.addAll(
      MockData.getBlockedSeats(widget.theaterName, widget.screenName),
    );
  }

  void _onMovieDataChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    SupabaseCatalogService.instance.dataVersion.removeListener(
      _onMovieDataChanged,
    );
    super.dispose();
  }

  List<ScheduledMovieInfo> get _scheduledMovies =>
      MockData.getScheduledMoviesForScreen(
        widget.theaterName,
        widget.screenName,
      );

  List<SeatRow> get _rows =>
      MockData.getLayout(widget.theaterName, widget.screenName);

  int get _totalCapacity => _rows.fold(0, (s, r) => s + r.seatCount);

  // ─────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final reservedSeats = SeatReservationService.instance.reservedSeats(
      _screenKey,
    );
    final bookedCount = reservedSeats.length + _permanentlyBooked.length;
    final bookedPercent = _totalCapacity > 0
        ? (bookedCount / _totalCapacity).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      backgroundColor: context.movixPalette.surface,
      appBar: AdminAppBar(title: widget.theaterName, showBackButton: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──
            Text(
              'AUDITORIUM DETAILS',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: context.movixPalette.textSecondary,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            SizedBox(height: AppSpacing.xs),
            Text(
              widget.screenName,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: context.movixPalette.textPrimary,
              ),
            ),
            SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                if (_scheduledMovies.isNotEmpty) ...[
                  _buildBadge(
                    'LIVE NOW',
                    context.movixPalette.accent,
                    context.movixPalette.onAccent,
                  ),
                  SizedBox(width: AppSpacing.sm),
                ] else
                  _buildBadge(
                    'NO SHOWS',
                    context.movixPalette.divider,
                    context.movixPalette.textSecondary,
                  ),
                _buildBadge('2D', context.movixPalette.divider, context.movixPalette.textSecondary),
              ],
            ),
            SizedBox(height: AppSpacing.xl),

            // ── Scheduled Movies ──
            Text(
              'NOW RUNNING',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: context.movixPalette.textSecondary,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            SizedBox(height: AppSpacing.sm),
            if (_scheduledMovies.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.xxl,
                  horizontal: AppSpacing.xl,
                ),
                decoration: BoxDecoration(
                  color: context.movixPalette.background,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(
                    color: context.movixPalette.divider.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: context.movixPalette.surface,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.movie_creation_outlined,
                        size: 40,
                        color: context.movixPalette.textHint,
                      ),
                    ),
                    SizedBox(height: AppSpacing.md),
                    Text(
                      'No Movies Scheduled',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: context.movixPalette.textSecondary,
                      ),
                    ),
                    SizedBox(height: AppSpacing.xs),
                    Text(
                      'This screen has no active shows.\nUse Schedule Management to assign movies.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.movixPalette.textHint,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._scheduledMovies.map(
                (info) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: _buildMovieCard(context, info),
                ),
              ),
            SizedBox(height: AppSpacing.xl),

            // ── Revenue Card ──
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: context.movixPalette.accent,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                boxShadow: [
                  BoxShadow(
                    color: context.movixPalette.accent.withValues(alpha: 0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -20,
                    bottom: -20,
                    child: Icon(
                      Icons.local_activity,
                      size: 100,
                      color: AppColors.textBlack.withValues(alpha: 0.1),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SHOW REVENUE',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textBlack.withValues(alpha: 0.8),
                          letterSpacing: 1.2,
                        ),
                      ),
                      SizedBox(height: AppSpacing.xs),
                      Text(
                        '\$2,450.00',
                        style: Theme.of(context).textTheme.headlineLarge
                            ?.copyWith(
                              color: context.movixPalette.onAccent,
                              fontWeight: FontWeight.w800,
                              fontSize: 32,
                            ),
                      ),
                      SizedBox(height: AppSpacing.xl),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Quota Progress',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: AppColors.textBlack.withValues(
                                    alpha: 0.8,
                                  ),
                                ),
                          ),
                          Text(
                            '82%',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: context.movixPalette.onAccent,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                      SizedBox(height: AppSpacing.xs),
                      LinearProgressIndicator(
                        value: 0.82,
                        backgroundColor: AppColors.textBlack.withValues(
                          alpha: 0.2,
                        ),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          context.movixPalette.onAccent,
                        ),
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: AppSpacing.xxl),

            // ── Seating Occupancy ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    'Seating\nOccupancy',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildLegendItem(
                      context.movixPalette.background,
                      'Available',
                      isOutlined: true,
                    ),
                    SizedBox(width: AppSpacing.sm),
                    _buildLegendItem(context.movixPalette.accent, 'Booked'),
                    SizedBox(width: AppSpacing.sm),
                    _buildLegendItem(context.movixPalette.divider, 'Reserved'),
                  ],
                ),
              ],
            ),
            SizedBox(height: AppSpacing.lg),

            // ── Live Seat Map ──
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: context.movixPalette.background,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.shadowColor.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Screen bar at top
                  Center(
                    child: Container(
                      width: 150,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.movixPalette.accent,
                        borderRadius: BorderRadius.circular(2),
                        boxShadow: [
                          BoxShadow(
                            color: context.movixPalette.accent.withValues(alpha: 0.5),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'S C R E E N',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      letterSpacing: 3,
                      fontSize: 8,
                      color: context.movixPalette.textHint,
                    ),
                  ),
                  SizedBox(height: AppSpacing.xl),

                  // Dynamic seat grid from MockData.screenLayouts
                  if (_rows.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xl,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.chair_outlined,
                            size: 36,
                            color: context.movixPalette.divider,
                          ),
                          SizedBox(height: AppSpacing.sm),
                          Text(
                            'No seating layout defined.\nSet one up in the Layout Editor.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: context.movixPalette.textHint),
                          ),
                        ],
                      ),
                    )
                  else
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: _rows.map((row) {
                          return _buildSeatRow(context, row, reservedSeats);
                        }).toList(),
                      ),
                    ),

                  SizedBox(height: AppSpacing.xl),
                  Divider(color: context.movixPalette.divider.withValues(alpha: 0.5)),
                  SizedBox(height: AppSpacing.sm),

                  // Link to open the full interactive seat selection screen
                  TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SeatSelectionScreen(
                            movieTitle: _scheduledMovies.isNotEmpty
                                ? _scheduledMovies.first.movie.title
                                : 'No Movie Scheduled',
                            showtime:
                                _scheduledMovies.isNotEmpty &&
                                    _scheduledMovies.first.showtimes.isNotEmpty
                                ? _scheduledMovies.first.showtimes.first
                                : '10:00 AM',
                            cinema: widget.theaterName,
                            screen: widget.screenName,
                            format: '2D',
                            date: '24 Apr',
                            isReadOnly: true,
                          ),
                        ),
                      );
                    },
                    icon: Icon(
                      Icons.open_in_new,
                      size: 16,
                      color: context.movixPalette.accent,
                    ),
                    label: Text(
                      'Open Full Interactive Seating Chart',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: context.movixPalette.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: AppSpacing.xl),

            // ── Availability Breakdown ──
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: context.movixPalette.background,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: context.movixPalette.divider.withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AVAILABILITY BREAKDOWN',
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(letterSpacing: 1.0),
                  ),
                  SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$_totalCapacity',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Total Capacity',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '$bookedCount',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: context.movixPalette.accent,
                                ),
                          ),
                          Text(
                            'Booked (${(bookedPercent * 100).toStringAsFixed(0)}%)',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: AppSpacing.lg),
                  LinearProgressIndicator(
                    value: bookedPercent,
                    backgroundColor: context.movixPalette.surface,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      context.movixPalette.accent,
                    ),
                    minHeight: 12,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ],
              ),
            ),
            SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  SEAT ROW
  // ─────────────────────────────────────────────

  Widget _buildSeatRow(
    BuildContext context,
    SeatRow row,
    Set<String> reservedSeats,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Left label
          SizedBox(
            width: 18,
            child: Text(
              row.rowName,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: context.movixPalette.textSecondary,
              ),
            ),
          ),
          SizedBox(width: 4),

          // Seat boxes
          ...List.generate(row.seatCount, (i) {
            final seatNum = i + 1;
            final seatId = '${row.rowName}-$seatNum';
            final formattedId = '${row.rowName}$seatNum';

            final isPermanentlyBooked =
                _permanentlyBooked.contains(formattedId) ||
                _permanentlyBooked.contains(seatId);
            final isReserved =
                !isPermanentlyBooked && reservedSeats.contains(seatId);

            Color bgColor;
            Color textColor;
            bool isOutlined = false;

            if (isPermanentlyBooked) {
              bgColor = context.movixPalette.accent;
              textColor = context.movixPalette.onAccent;
            } else if (isReserved) {
              bgColor = context.movixPalette.divider;
              textColor = context.movixPalette.textPrimary;
            } else {
              bgColor = context.movixPalette.background;
              textColor = context.movixPalette.textSecondary;
              isOutlined = true;
            }

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(4),
                border: isOutlined
                    ? Border.all(color: context.movixPalette.divider)
                    : null,
              ),
              child: Center(
                child: Text(
                  '$seatNum',
                  style: TextStyle(
                    fontSize: 7,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ),
            );
          }),

          SizedBox(width: 4),
          // Right label
          SizedBox(
            width: 18,
            child: Text(
              row.rowName,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: context.movixPalette.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  HELPERS
  // ─────────────────────────────────────────────

  Widget _buildBadge(String text, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildMovieCard(BuildContext context, ScheduledMovieInfo info) {
    final movie = info.movie;
    final showtimesStr = info.showtimes.isNotEmpty
        ? info.showtimes.join(', ')
        : 'No showtimes set';

    return Container(
      decoration: BoxDecoration(
        color: context.movixPalette.background,
        borderRadius: BorderRadius.circular(AppRadius.lg),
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
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg),
            ),
            child: AppImage(
              urlOrPath: movie.bannerUrl.isNotEmpty
                  ? movie.bannerUrl
                  : movie.posterUrl,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (ctx, err, stack) => Container(
                height: 180,
                color: context.movixPalette.divider,
                child: Center(
                  child: Icon(Icons.movie, size: 48, color: context.movixPalette.textHint),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        movie.title,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: context.movixPalette.accent,
                            ),
                      ),
                    ),
                    Row(
                      children: [
                        Icon(
                          Icons.star,
                          color: context.movixPalette.accent,
                          size: 16,
                        ),
                        SizedBox(width: 4),
                        Text(
                          movie.rating.toStringAsFixed(1),
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: context.movixPalette.accent,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      color: context.movixPalette.textSecondary,
                      size: 18,
                    ),
                    SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        showtimesStr,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: context.movixPalette.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (movie.duration.isNotEmpty) ...[
                      SizedBox(width: AppSpacing.sm),
                      Text(
                        '(${movie.duration})',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
                if (movie.genres.isNotEmpty) ...[
                  SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Icon(
                        Icons.masks_outlined,
                        color: context.movixPalette.textSecondary,
                        size: 18,
                      ),
                      SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          movie.genres.join(', '),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: context.movixPalette.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(
    Color color,
    String label, {
    bool isOutlined = false,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            border: isOutlined ? Border.all(color: context.movixPalette.divider) : null,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10),
        ),
      ],
    );
  }
}
