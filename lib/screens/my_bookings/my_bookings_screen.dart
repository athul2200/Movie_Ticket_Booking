import 'package:flutter/material.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/core/constants/app_constants.dart';
import 'package:booking/data/mock_data.dart';
import 'package:booking/models/booking_model.dart';

import 'package:booking/widgets/app_image.dart';

/// ============================================================
/// My Bookings Screen — Shows booking history only.
/// ============================================================

class MyBookingsScreen extends StatelessWidget {
  const MyBookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final allBookings = MockData.bookings.toList();

    return Scaffold(
      backgroundColor: context.movixPalette.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            Divider(color: context.movixPalette.divider, height: 1),
            Expanded(
              child: allBookings.isEmpty
                  ? _buildEmptyState(context)
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      itemCount: allBookings.length,
                      separatorBuilder: (_, _) => SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) =>
                          BookingCard(booking: allBookings[index]),
                    ),
            ),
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
          ],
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
      decoration: BoxDecoration(
        color: context.movixPalette.card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Section — Movie Poster
              SizedBox(
                width: 95,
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
      ),
    );
  }
}
