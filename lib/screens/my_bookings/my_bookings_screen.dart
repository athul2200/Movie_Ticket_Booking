import 'dart:async';

import 'package:flutter/material.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/core/constants/app_constants.dart';
import 'package:booking/models/booking_model.dart';
import 'package:booking/services/booking_service.dart';

import 'package:booking/widgets/app_image.dart';

/// ============================================================
/// My Bookings Screen — Shows booking history only.
/// ============================================================

class MyBookingsScreen extends StatefulWidget {
  final int refreshRevision;

  const MyBookingsScreen({super.key, this.refreshRevision = 0});

  @override
  State<MyBookingsScreen> createState() => MyBookingsScreenState();
}

class MyBookingsScreenState extends State<MyBookingsScreen> {
  List<BookingModel> _bookings = const [];
  bool _isLoading = true;
  Object? _loadError;
  int _requestVersion = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadBookings(updateLoadingState: false));
  }

  @override
  void didUpdateWidget(covariant MyBookingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshRevision != widget.refreshRevision) {
      // Keep existing cards visible while a tab-reopen refresh is in flight.
      unawaited(_loadBookings(updateLoadingState: false));
    }
  }

  Future<void> _loadBookings({bool updateLoadingState = true}) async {
    final requestVersion = ++_requestVersion;
    if (mounted && updateLoadingState) {
      setState(() {
        _isLoading = _bookings.isEmpty;
        _loadError = null;
      });
    }
    try {
      final result = await BookingService.instance.getMyBookings();
      if (!mounted || requestVersion != _requestVersion) return;
      setState(() {
        _bookings = result;
        _isLoading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted || requestVersion != _requestVersion) return;
      setState(() {
        _isLoading = false;
        _loadError = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.movixPalette.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            Divider(color: context.movixPalette.divider, height: 1),
            Expanded(child: _buildBookingsBody(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingsBody(BuildContext context) {
    if (_bookings.isEmpty && _isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_bookings.isEmpty && _loadError != null) {
      return _buildErrorState(context, _loadError.toString());
    }
    if (_bookings.isEmpty) return _buildEmptyState(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: Text(
            'My Tickets (${_bookings.length})',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: context.movixPalette.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadBookings,
            child: ListView.builder(
              key: const PageStorageKey<String>('my-bookings-list'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: _bookings.length + (_loadError == null ? 0 : 1),
              itemBuilder: (context, index) {
                if (_loadError != null && index == 0) {
                  return _buildInlineRefreshError(context, _loadError.toString());
                }
                final bookingIndex = index - (_loadError == null ? 0 : 1);
                if (bookingIndex < 0 || bookingIndex >= _bookings.length) {
                  return const SizedBox.shrink();
                }
                final booking = _bookings[bookingIndex];
                return BookingTicketCard(booking: booking);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInlineRefreshError(BuildContext context, String error) => Card(
    color: context.movixPalette.card,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Refresh failed: $error', style: Theme.of(context).textTheme.bodyMedium),
        TextButton.icon(
          onPressed: _loadBookings,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
      ]),
    ),
  );

  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Icon(Icons.location_on, color: context.movixPalette.accent, size: AppSizes.iconLg),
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
          Icon(Icons.search, color: context.movixPalette.textPrimary, size: AppSizes.iconLg),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 64, color: context.movixPalette.textHint),
            SizedBox(height: 16),
            Text(
              'No bookings found',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: context.movixPalette.textSecondary,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              'Your bookings will be saved here',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.movixPalette.textHint,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/home'),
              icon: const Icon(Icons.movie_outlined),
              label: const Text('Browse Movies'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String error) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
        const SizedBox(height: 12),
        Text('Could not load bookings', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        SelectableText(error, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _loadBookings,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
      ]),
    ),
  );
}

class BookingTicketCard extends StatelessWidget {
  final BookingModel booking;

  const BookingTicketCard({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    final palette = context.movixPalette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: () => Navigator.pushNamed(
          context,
          '/booking-detail',
          arguments: booking,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.md),
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: palette.accent.withValues(alpha: 0.4)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: AppImage(
                      urlOrPath: booking.moviePosterUrl,
                      width: 76,
                      height: 108,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 76,
                        height: 108,
                        color: palette.surface,
                        child: Icon(Icons.movie_outlined, color: palette.textHint),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.confirmation_number, size: 16, color: palette.accent),
                        const SizedBox(width: 6),
                        Text('MOVIX TICKET', style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: palette.accent,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        )),
                      ]),
                      const SizedBox(height: AppSpacing.xs),
                      Text(booking.movieTitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w700,
                        )),
                      const SizedBox(height: AppSpacing.sm),
                      Text('${booking.date} • ${booking.time}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: palette.textSecondary)),
                      const SizedBox(height: AppSpacing.xs),
                      Text(booking.cinema, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: palette.textSecondary)),
                      const SizedBox(height: AppSpacing.xs),
                      Text('SEATS  ${booking.seatsFormatted.isEmpty ? '—' : booking.seatsFormatted}',
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w700,
                        )),
                    ],
                  )),
                ]),
              ),
              Divider(height: 1, thickness: 1, color: palette.divider),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                child: Row(children: [
                  Expanded(child: Text('ID  ${booking.id}', maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: palette.textSecondary))),
                  Text('VIEW TICKET', style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: palette.accent,
                    fontWeight: FontWeight.w800,
                  )),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_forward_ios, size: 12, color: palette.accent),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Booking card featuring the horizontal split layout and "Details" button
class BookingCard extends StatelessWidget {
  final BookingModel booking;

  const BookingCard({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 154,
      decoration: BoxDecoration(
        color: context.movixPalette.card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Section — Movie Poster
              SizedBox(
                width: 95,
                height: 154,
                child: AppImage(
                  urlOrPath: booking.moviePosterUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: Colors.black26,
                    child: Icon(Icons.movie, color: AppColors.textWhite),
                  ),
                ),
              ),

              // Right Section — Booking Info + CTA button
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: context.movixPalette.accent.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'STANDARD',
                                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: context.movixPalette.accent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 8,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.qr_code,
                                size: 14,
                                color: context.movixPalette.textPrimary,
                              ),
                            ],
                          ),
                          SizedBox(height: 6),
                          Text(
                            booking.movieTitle,
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: context.movixPalette.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_today,
                                size: 10,
                                color: context.movixPalette.textSecondary,
                              ),
                              SizedBox(width: 4),
                              Text(
                                '${booking.date} • ${booking.time}',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: context.movixPalette.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      SizedBox(height: AppSpacing.sm),

                      // Seats & Details button Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SEATS',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  fontSize: 8,
                                  color: context.movixPalette.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                booking.seatsFormatted,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: context.movixPalette.textPrimary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(
                            height: 28,
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.pushNamed(
                                  context,
                                  '/booking-detail',
                                  arguments: booking,
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: context.movixPalette.background.withValues(alpha: 0.2),
                                foregroundColor: context.movixPalette.textPrimary,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppRadius.sm),
                                ),
                              ),
                              child: Text(
                                'Details',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
      ),
    );
  }
}
