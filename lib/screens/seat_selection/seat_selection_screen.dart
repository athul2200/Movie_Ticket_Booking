import 'package:flutter/material.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/core/constants/app_constants.dart';
import 'package:booking/data/mock_data.dart';
import 'package:booking/models/movie_model.dart';
import 'package:booking/models/booking_model.dart';
import 'package:booking/services/seat_reservation_service.dart';

/// ============================================================
/// Seat Selection Screen — 3-section cinema seat map:
///   Left (4 seats) | Aisle | Center (8 seats) | Aisle | Right (4 seats)
///
/// Seat reservation logic:
///   - Selecting a seat reserves it globally via SeatReservationService.
///   - Other users (or returning to this screen) see reserved seats as "Booked".
///   - Each reservation auto-cancels after 5 minutes.
///   - A countdown timer is displayed when seats are selected.
/// ============================================================

class SeatSelectionScreen extends StatefulWidget {
  final String movieTitle;
  final String showtime;
  final String cinema;
  final String screen;
  final String format;
  final String date;
  final bool isReadOnly;

  const SeatSelectionScreen({
    super.key,
    required this.movieTitle,
    required this.showtime,
    required this.cinema,
    required this.screen,
    required this.format,
    required this.date,
    this.isReadOnly = false,
  });

  @override
  State<SeatSelectionScreen> createState() => _SeatSelectionScreenState();
}

class _SeatSelectionScreenState extends State<SeatSelectionScreen> {
  // Seats selected by THIS user in this session
  final Set<String> _selectedSeats = {};

  // Key used for this specific show in the reservation service
  late final String _screenKey;
  late final double _seatPrice;

  /// Seats that cannot be selected: confirmed bookings + admin-blocked seats.
  /// Computed as a getter so it stays live with MockData changes.
  Set<String> get _permanentlyBlockedSeats {
    final result = MockData.bookings
        .where((b) =>
            b.movieTitle == widget.movieTitle &&
            b.date == widget.date &&
            b.time == widget.showtime &&
            (b.cinema == widget.cinema ||
                b.cinema.startsWith('${widget.cinema} •')))
        .expand((b) => b.seats)
        .toSet();
    // Add all admin-blocked seats for this cinema/screen/showtime
    result.addAll(
      MockData.getBlockedSeats(widget.cinema, widget.screen, widget.showtime),
    );
    return result;
  }

  @override
  void initState() {
    super.initState();
    _screenKey = SeatReservationService.screenKey(
      cinema: widget.cinema,
      screen: widget.screen,
      date: widget.date,
      showtime: widget.showtime,
    );

    // Calculate seat price once
    double price = 140.00;
    final Map<String, double>? theaterPrices = MockData.screenPrices[widget.cinema];
    if (theaterPrices != null) {
      for (final entry in theaterPrices.entries) {
        if (entry.key.toLowerCase() == widget.screen.toLowerCase()) {
          price = entry.value;
          break;
        }
      }
    }
    _seatPrice = price;

    // Listen to reservation changes (other users releasing seats, expiry, etc.)
    SeatReservationService.instance.addListener(_screenKey, _onReservationChanged);
  }

  @override
  void dispose() {
    SeatReservationService.instance.removeListener(_screenKey, _onReservationChanged);
    super.dispose();
  }

  void _onReservationChanged() {
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  // ── Seat tap logic ───────────────────────────────────────────

  void _onSeatTap(String seatId) {
    final service = SeatReservationService.instance;
    final formattedId = seatId.replaceAll('-', '');

    // Extra safety guard: ignore taps on blocked/booked seats
    final blocked = _permanentlyBlockedSeats;
    if (blocked.contains(seatId) || blocked.contains(formattedId)) return;

    if (_selectedSeats.contains(seatId)) {
      // Deselect → release reservation
      _selectedSeats.remove(seatId);
      service.releaseSeat(_screenKey, seatId);
    } else {
      // Select → reserve
      _selectedSeats.add(seatId);
      service.reserveSeat(_screenKey, seatId);
    }

    if (mounted) {
      setState(() {});
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
  }

  // ── Build ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.movixPalette.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Column(
                  children: [
                    SizedBox(height: AppSpacing.lg),
                    _buildMovieInfo(context),
                    SizedBox(height: AppSpacing.xl),
                    _buildSeatLegend(context),
                    SizedBox(height: AppSpacing.xl),
                    _buildSeatGrid(context),
                    SizedBox(height: AppSpacing.lg),
                    _buildScreenIndicator(context),
                    SizedBox(height: AppSpacing.lg),
                  ],
                ),
              ),
            ),
            if (!widget.isReadOnly) _buildBottomCTA(context),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              // Release all seats this user selected when going back
              for (final seatId in _selectedSeats) {
                SeatReservationService.instance.releaseSeat(_screenKey, seatId);
              }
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
          const Spacer(),
          Text(
            'Movix',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: context.movixPalette.accent,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          const Spacer(),
          SizedBox(width: AppSizes.iconLg),
        ],
      ),
    );
  }

  Widget _buildMovieInfo(BuildContext context) {
    return Column(
      children: [
        Text(
          widget.movieTitle,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 4),
        Text(
          '${widget.date} • ${widget.showtime} • ${widget.cinema} ${widget.screen}'
          '${widget.format.isNotEmpty ? ' • ${widget.format}' : ''}',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: context.movixPalette.textSecondary,
            fontSize: 13,
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: context.movixPalette.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.movixPalette.accent.withValues(alpha: 0.3)),
          ),
          child: Text(
            '₹${_seatPrice.toStringAsFixed(0)}',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: context.movixPalette.accent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSeatLegend(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _legendItem(context, context.movixPalette.surface, 'Available'),
        SizedBox(width: AppSpacing.xl),
        _legendItem(context, context.movixPalette.accent, 'Selected'),
        SizedBox(width: AppSpacing.xl),
        _legendItem(context, context.movixPalette.divider, 'Booked'),
      ],
    );
  }

  Widget _legendItem(BuildContext context, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: 11,
            color: context.movixPalette.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildSeatGrid(BuildContext context) {
    final reservedSeats = SeatReservationService.instance.reservedSeats(_screenKey);
    final layout = MockData.getLayout(widget.cinema, widget.screen);
    // Compute once per build — includes both bookings and admin-blocked seats
    final permanentlyBlocked = _permanentlyBlockedSeats;

    if (layout.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Text(
          'No seats configured for this screen.',
          style: TextStyle(color: context.movixPalette.textSecondary),
        ),
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        children: layout.map((seatRow) {
          final row = seatRow.rowName;
          final totalSeats = seatRow.seatCount;

          int leftCount = 0;
          int rightCount = 0;
          int centerCount = totalSeats;

          if (totalSeats >= 8) {
            leftCount = (totalSeats * 0.25).round();
            rightCount = (totalSeats * 0.25).round();
            centerCount = totalSeats - leftCount - rightCount;
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 20,
                  child: Text(
                    row,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 9,
                      color: context.movixPalette.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(width: 3),
                if (leftCount > 0) ...[
                  _buildBlock(context, row, 'L', leftCount, 1, reservedSeats, permanentlyBlocked),
                  SizedBox(width: 10),
                ],
                _buildBlock(context, row, 'C', centerCount, leftCount + 1, reservedSeats, permanentlyBlocked),
                if (rightCount > 0) ...[
                  SizedBox(width: 10),
                  _buildBlock(context, row, 'R', rightCount, leftCount + centerCount + 1, reservedSeats, permanentlyBlocked),
                ],
                SizedBox(width: 3),
                SizedBox(
                  width: 20,
                  child: Text(
                    row,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 9,
                      color: context.movixPalette.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBlock(
    BuildContext context,
    String row,
    String section,
    int count,
    int startCol,
    Set<String> reservedSeats,
    Set<String> permanentlyBookedSeats,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (col) {
        final seatNumber = startCol + col;
        final seatId = '$row-$seatNumber';
        
        // Bookings are saved as A1 instead of A-1
        final formattedSeatId = '$row$seatNumber';

        final isSelectedByMe = _selectedSeats.contains(seatId);
        final isPermanentlyBooked =
            permanentlyBookedSeats.contains(formattedSeatId) ||
            permanentlyBookedSeats.contains(seatId);
        // A seat is "booked" if someone else reserved it (not this user) or it is permanently booked
        final isBookedByOther = (!isSelectedByMe && reservedSeats.contains(seatId)) || isPermanentlyBooked;

        return GestureDetector(
          onTap: (widget.isReadOnly || isBookedByOther)
              ? null
              : () => _onSeatTap(seatId),
          child: Container(
            width: 20,
            height: 22,
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelectedByMe
                  ? context.movixPalette.accent
                  : isBookedByOther
                      ? context.movixPalette.divider
                      : context.movixPalette.surface,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '$seatNumber',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 8,
                fontWeight: FontWeight.w700,
                color: isSelectedByMe
                    ? context.movixPalette.onAccent
                    : isBookedByOther
                        ? Colors.white
                        : context.movixPalette.textPrimary,
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildScreenIndicator(BuildContext context) {
    return Column(
      children: [
        Icon(Icons.keyboard_arrow_down, color: context.movixPalette.accent, size: 22),
        SizedBox(height: 2),
        SizedBox(
          height: 20,
          width: double.infinity,
          child: CustomPaint(
            painter: _ScreenCurvePainter(color: context.movixPalette.accent),
          ),
        ),
        SizedBox(height: 6),
        Text(
          'SCREEN',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: context.movixPalette.textSecondary,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomCTA(BuildContext context) {
    final seatCount = _selectedSeats.length;
    final total = seatCount * _seatPrice;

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
          if (seatCount > 0) ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$seatCount seat${seatCount > 1 ? 's' : ''} selected',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.movixPalette.textSecondary,
                    fontSize: 12,
                  ),
                ),
                Text(
                  '₹${total.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: context.movixPalette.accent,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            SizedBox(width: AppSpacing.lg),
          ],
          Expanded(
            child: SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  if (_selectedSeats.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Please select at least one seat'),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  final matchingMovie = MockData.allMovies.firstWhere(
                    (m) => m.title == widget.movieTitle,
                    orElse: () => MockData.featuredMovies.firstWhere(
                      (m) => m.title == widget.movieTitle,
                      orElse: () => MockData.allMovies.isNotEmpty
                          ? MockData.allMovies.first
                          : MovieModel(
                              id: 'fallback',
                              title: widget.movieTitle,
                              description: '',
                              duration: '',
                              rating: 0.0,
                              certification: '',
                              posterUrl: '',
                              bannerUrl: '',
                            ),
                    ),
                  );

                  final seatsList = _selectedSeats.map((seatId) {
                    final parts = seatId.split('-');
                    return '${parts[0]}${parts[1]}';
                  }).toList()
                    ..sort();

                  final totalAmount = seatsList.length * _seatPrice;

                  final booking = BookingModel(
                    id: 'CP-${1000 + DateTime.now().millisecond}-X${100 + DateTime.now().second}',
                    movieId: matchingMovie.id,
                    movieTitle: widget.movieTitle,
                    moviePosterUrl: matchingMovie.posterUrl,
                    date: widget.date,
                    time: widget.showtime,
                    cinema: widget.format.isNotEmpty
                        ? '${widget.cinema} • ${widget.format}'
                        : widget.cinema,
                    screen: widget.screen,
                    seats: seatsList,
                    totalAmount: totalAmount,
                    experience: 'EXPERIENCE',
                    isConfirmed: true,
                  );

                  // Release reservations once heading to payment
                  // (payment completion should finalize the booking)

                  Navigator.pushNamed(context, '/payment', arguments: booking);
                },
                icon: Icon(Icons.confirmation_number_outlined, size: 20),
                label: Text('Book Tickets Now'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.movixPalette.accent,
                  foregroundColor: context.movixPalette.onAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom painter for the curved screen indicator line
class _ScreenCurvePainter extends CustomPainter {
  final Color color;

  const _ScreenCurvePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(size.width * 0.05, size.height * 0.9)
      ..quadraticBezierTo(
        size.width * 0.5,
        0,
        size.width * 0.95,
        size.height * 0.9,
      );

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
