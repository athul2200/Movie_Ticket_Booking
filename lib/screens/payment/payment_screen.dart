import 'package:flutter/material.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/core/constants/app_constants.dart';
import 'package:booking/models/booking_model.dart';
import 'package:booking/services/booking_service.dart';

/// ============================================================
/// Payment Screen — Checkout screen with:
/// - Header matching the theme
/// - Step indicator (Seats -> Payment -> Ticket)
/// - Interactive payment method cards (UPI vs Credit/Debit Card)
/// - Movie booking detail summary card with cinematic projection graphic
/// - Pay Securely action button which appends the ticket to mock data bookings
/// ============================================================

class PaymentScreen extends StatefulWidget {
  final BookingModel booking;

  const PaymentScreen({super.key, required this.booking});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  // Track the selected payment method: 0 = UPI, 1 = Credit/Debit Card
  int _selectedPaymentMethod = 0;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.movixPalette.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── App Bar ──
            _buildAppBar(context),

            // ── Main Content Area ──
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: AppSpacing.sm),

                    // ── Step Indicator ──
                    _buildStepIndicator(context),
                    SizedBox(height: AppSpacing.xl),

                    // ── Payment Methods Selector ──
                    _buildPaymentMethods(context),
                    SizedBox(height: AppSpacing.xl),

                    // ── Booking Summary Card ──
                    _buildBookingSummary(context),
                    SizedBox(height: AppSpacing.xl),

                    // ── Pay Securely Button ──
                    _buildPayButton(context),
                    SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// App Bar matching design: [Back] [Movix] [Location] [Search]
  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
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
              size: AppSizes.iconLg,
              color: context.movixPalette.textPrimary,
            ),
          ),
          const Spacer(),

          // Title
          Text(
            'Movix',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: context.movixPalette.accent,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          const Spacer(),

          // Location Pin
          Icon(
            Icons.location_on_outlined,
            size: AppSizes.iconLg,
            color: context.movixPalette.textPrimary,
          ),
          SizedBox(width: AppSpacing.md),

          // Search Icon
          Icon(
            Icons.search,
            size: AppSizes.iconLg,
            color: context.movixPalette.textPrimary,
          ),
        ],
      ),
    );
  }

  /// 3-Step Checkout Indicator: Seats (Checked) -> Payment (Active) -> Ticket (Inactive)
  Widget _buildStepIndicator(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Step 1: Seats (Completed)
        _buildStepCircle(
          context,
          icon: Icons.check,
          label: 'Seats',
          isActive: true,
          isCompleted: true,
        ),

        // Connecting Line 1 (Red)
        Expanded(
          child: Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            color: context.movixPalette.accent,
          ),
        ),

        // Step 2: Payment (Active)
        _buildStepCircle(
          context,
          icon: Icons.account_balance_wallet_outlined,
          label: 'Payment',
          isActive: true,
          isCompleted: false,
        ),

        // Connecting Line 2 (Grey)
        Expanded(
          child: Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            color: context.movixPalette.divider,
          ),
        ),

        // Step 3: Ticket (Inactive)
        _buildStepCircle(
          context,
          icon: Icons.confirmation_number_outlined,
          label: 'Ticket',
          isActive: false,
          isCompleted: false,
        ),
      ],
    );
  }

  Widget _buildStepCircle(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool isActive,
    required bool isCompleted,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isActive
                ? (isCompleted ? context.movixPalette.accent : context.movixPalette.accent)
                : context.movixPalette.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: isActive ? context.movixPalette.accent : context.movixPalette.divider,
              width: 1.5,
            ),
          ),
          child: Center(
            child: Icon(
              icon,
              size: 16,
              color: isActive ? context.movixPalette.onAccent : context.movixPalette.textSecondary,
            ),
          ),
        ),
        SizedBox(height: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
            color: isActive ? context.movixPalette.textPrimary : context.movixPalette.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  /// Payment Methods List Card
  Widget _buildPaymentMethods(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: const Color(0xFF7E7E7E), // Figma slate-grey card background
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payment Methods',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textWhite,
              fontSize: 14,
            ),
          ),
          SizedBox(height: AppSpacing.md),

          // Option 1: UPI
          _buildPaymentMethodOption(
            context,
            index: 0,
            icon: Icons.account_balance_wallet_outlined,
            title: 'UPI',
            subtitle: 'GPay, PhonePe, Paytm',
          ),
          SizedBox(height: AppSpacing.md),

          // Option 2: Card
          _buildPaymentMethodOption(
            context,
            index: 1,
            icon: Icons.credit_card_outlined,
            title: 'Credit / Debit Card',
            subtitle: 'Visa, Mastercard, AMEX',
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodOption(
    BuildContext context, {
    required int index,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final isSelected = _selectedPaymentMethod == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPaymentMethod = index;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFFEEBED).withValues(
                  alpha: 0.15,
                ) // Highlighted transparent red
              : context.movixPalette.background,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: isSelected ? context.movixPalette.accent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: isSelected
                    ? context.movixPalette.accent.withValues(alpha: 0.1)
                    : context.movixPalette.surface,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(
                icon,
                color: isSelected ? context.movixPalette.accent : context.movixPalette.textSecondary,
                size: 24,
              ),
            ),
            SizedBox(width: AppSpacing.md),

            // Text info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: isSelected
                          ? AppColors.textWhite
                          : context.movixPalette.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: isSelected
                          ? AppColors.textWhite.withValues(alpha: 0.8)
                          : context.movixPalette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // Custom radio button circle
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? context.movixPalette.accent : context.movixPalette.textHint,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: context.movixPalette.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  /// Movie booking summary card showing projector graphic + price details
  Widget _buildBookingSummary(BuildContext context) {
    final seatsCount = widget.booking.seats.length;
    final seatsJoined = widget.booking.seats.join(',');
    final formattedDetail =
        '${widget.booking.cinema} • $seatsJoined ($seatsCount Seats)';

    final double ticketAmount = widget.booking.totalAmount;
    final double convenienceFee = 20.00;
    final double totalAmountToPay = ticketAmount + convenienceFee;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF7E7E7E), // Figma slate-grey card background
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top projection image banner
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg),
            ),
            child: Image.network(
              widget.booking.moviePosterUrl,
              height: 120,
              width: double.infinity,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 120,
                color: Colors.black26,
                child: Center(
                  child: Icon(
                    Icons.videocam_outlined,
                    color: AppColors.textWhite,
                    size: 40,
                  ),
                ),
              ),
            ),
          ),

          // Detail Section
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.booking.movieTitle,
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: AppColors.textWhite,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            formattedDetail,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textWhite.withValues(alpha: 0.8),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                SizedBox(height: AppSpacing.lg),
                
                // Price Breakdown
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Ticket Price',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textWhite.withValues(alpha: 0.8),
                            ),
                          ),
                          Text(
                            '₹${ticketAmount.toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textWhite,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: AppSpacing.sm),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'GST & Convenience Fee',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textWhite.withValues(alpha: 0.8),
                            ),
                          ),
                          Text(
                            '₹${convenienceFee.toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textWhite,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: AppSpacing.sm),
                      Divider(color: Colors.white.withValues(alpha: 0.2)),
                      SizedBox(height: AppSpacing.xs),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'TOTAL AMOUNT',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textWhite.withValues(alpha: 0.8),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            '₹${totalAmountToPay.toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: context.movixPalette.accent,
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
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
        ],
      ),
    );
  }

  /// Secure action button which saves ticket and navigates to Booking Details
  Widget _buildPayButton(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: context.movixPalette.accent.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: () async {
          if (_saving) return;
          setState(() => _saving = true);
          // Update total amount on the booking model before saving
          final updatedBooking = widget.booking.copyWith(
            totalAmount: widget.booking.totalAmount + 20.00,
          );
          try {
            await BookingService.instance.createBooking(updatedBooking);
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Booking saved successfully.')),
            );
            Navigator.pushNamed(context, '/booking-detail', arguments: updatedBooking);
          } catch (error) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Could not save booking: $error')),
            );
          } finally {
            if (mounted) setState(() => _saving = false);
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: context.movixPalette.accent,
          foregroundColor: context.movixPalette.onAccent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        child: _saving
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text('Pay Securely'),
      ),
    );
  }
}
