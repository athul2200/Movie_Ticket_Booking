import 'dart:ui';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/core/constants/app_constants.dart';
import 'package:booking/data/mock_data.dart';
import 'package:booking/models/review_model.dart';
import 'package:booking/navigation/app_router.dart';
import 'package:booking/services/auth_service.dart';
import 'package:booking/services/supabase_catalog_service.dart';
import 'package:booking/widgets/bottom_nav_bar.dart';
import 'package:booking/screens/my_bookings/my_bookings_screen.dart';

/// ============================================================
/// Profile Screen — Complete profile settings view with:
/// - Header matching the Movix theme
/// - Profile photo (Alexander Sterling) with red pencil edit icon
/// - Interactive form fields (Name, Email, Phone) and Save button
/// - Custom dashed-border browse banner that routes back to Home tab
/// - History list items reusing the HistoryBookingCard
/// ============================================================

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Text editing controllers for the profile form
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;

  final ImagePicker _picker = ImagePicker();
  String? _profileImagePath;

  // ── Review state ──
  int _reviewStars = 0;
  String? _selectedReviewMovieTitle;
  final TextEditingController _reviewController = TextEditingController();
  bool _reviewSubmitted = false;

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null && mounted) {
        setState(() {
          _profileImagePath = image.path;
        });
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
    }
  }

  Future<void> _showProfilePhotoOptions() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: context.movixPalette.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.photo_library_outlined),
              title: Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheetContext, 'change'),
            ),
            if (_profileImagePath != null)
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                ),
                title: Text('Remove photo'),
                onTap: () => Navigator.pop(sheetContext, 'remove'),
              ),
            ListTile(
              leading: Icon(Icons.close),
              title: Text('Cancel'),
              onTap: () => Navigator.pop(sheetContext),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;
    if (action == 'change') {
      await _pickImage();
    } else if (action == 'remove') {
      setState(() => _profileImagePath = null);
    }
  }

  @override
  void initState() {
    super.initState();
    final profile = AuthService.instance.cachedProfile;
    _nameController = TextEditingController(text: profile?.displayName ?? '');
    _emailController = TextEditingController(text: profile?.email ?? '');
    _phoneController = TextEditingController(text: profile?.phoneNumber ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Filter history bookings for history card list
    final historyBookings = MockData.bookings
        .where((b) => b.isHistory)
        .toList();

    return Scaffold(
      backgroundColor: context.movixPalette.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── App Bar Header ──
            _buildAppBar(context),

            // ── Scrollable form and details ──
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  children: [
                    SizedBox(height: AppSpacing.md),

                    // ── Profile Photo with edit badge ──
                    _buildProfileAvatar(context),
                    SizedBox(height: AppSpacing.lg),

                    // ── Title Header ──
                    Text(
                      'Profile Settings',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: context.movixPalette.textPrimary,
                            fontSize: 20,
                          ),
                    ),
                    SizedBox(height: AppSpacing.xl),

                    // ── Profile Input Fields ──
                    _buildFormFields(context),
                    SizedBox(height: AppSpacing.xl),

                    // ── Save Changes Button ──
                    _buildSaveButton(context),
                    SizedBox(height: AppSpacing.xxl),

                    // ── Section: My Bookings ──
                    _buildMyBookingsHeader(context),
                    SizedBox(height: AppSpacing.md),

                    // ── History Bookings Cards ──
                    ...historyBookings.map(
                      (booking) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: BookingCard(booking: booking),
                      ),
                    ),
                    SizedBox(height: AppSpacing.sm),

                    // ── Dashed Browse Banner ──
                    _buildBrowseBanner(context),
                    SizedBox(height: AppSpacing.xxl),

                    // ── Review Section ──
                    _buildReviewSection(context),

                    SizedBox(height: AppSpacing.xxl),

                    _buildThemeSelector(context),
                    SizedBox(height: AppSpacing.lg),

                    // ── Log Out button ──
                    _buildLogoutButton(context),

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

  /// App Bar matching design: [Movix] [Search]
  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          // Red Location icon & Movix centered
          Icon(
            Icons.location_on,
            color: context.movixPalette.accent,
            size: AppSizes.iconLg,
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

          // Search icon
          Icon(
            Icons.search,
            color: context.movixPalette.textPrimary,
            size: AppSizes.iconLg,
          ),
        ],
      ),
    );
  }

  /// Profile Circle avatar picture with red pencil edit overlay badge
  Widget _buildProfileAvatar(BuildContext context) {
    return Center(
      child: Stack(
        children: [
          // Outer circular border/glow
          Container(
            padding: const EdgeInsets.all(3.0),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: context.movixPalette.accent.withValues(alpha: 0.15),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 54,
              backgroundColor: context.movixPalette.divider,
              backgroundImage: _profileImagePath == null
                  ? null
                  : FileImage(File(_profileImagePath!)),
              child: _profileImagePath != null
                  ? null
                  : Text(
                      _profileInitial,
                      style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: context.movixPalette.accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),

          // Red Edit icon badge
          Positioned(
            right: 0,
            bottom: 4,
            child: GestureDetector(
              onTap: _showProfilePhotoOptions,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: context.movixPalette.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.movixPalette.background, width: 2.0),
                ),
                child: Icon(
                  Icons.edit,
                  color: context.movixPalette.onAccent,
                  size: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String get _profileInitial {
    final name = _nameController.text.trim();
    if (name.isNotEmpty) {
      return String.fromCharCode(name.runes.first).toUpperCase();
    }
    final email = _emailController.text.trim();
    return email.isNotEmpty ? email[0].toUpperCase() : 'U';
  }

  Widget _buildThemeSelector(BuildContext context) {
    final isDark = ThemeController.instance.mode == ThemeMode.dark;
    return Container(
      decoration: BoxDecoration(
        color: context.movixPalette.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: context.movixPalette.divider),
      ),
      child: SwitchListTile.adaptive(
        value: isDark,
        onChanged: (dark) => ThemeController.instance.setMode(
          dark ? ThemeMode.dark : ThemeMode.light,
        ),
        secondary: Icon(
          isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
          color: context.movixPalette.accent,
        ),
        title: Text(
          'Dark Theme',
          style: TextStyle(color: context.movixPalette.textPrimary),
        ),
        subtitle: Text(
          isDark ? 'Dark Theme is enabled' : 'Light Theme is enabled',
          style: TextStyle(color: context.movixPalette.textSecondary),
        ),
        activeTrackColor: context.movixPalette.accent,
      ),
    );
  }

  /// Input fields: Full Name, Email Address, Phone Number
  Widget _buildFormFields(BuildContext context) {
    return Column(
      children: [
        _buildTextField(
          context,
          label: 'Full Name',
          controller: _nameController,
          keyboardType: TextInputType.name,
          onChanged: (_) => setState(() {}),
        ),
        SizedBox(height: AppSpacing.md),
        _buildTextField(
          context,
          label: 'Email Address',
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
        ),
        SizedBox(height: AppSpacing.md),
        _buildTextField(
          context,
          label: 'Phone Number',
          controller: _phoneController,
          keyboardType: TextInputType.phone,
        ),
      ],
    );
  }

  Widget _buildTextField(
    BuildContext context, {
    required String label,
    required TextEditingController controller,
    required TextInputType keyboardType,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: context.movixPalette.textSecondary,
            fontSize: 11,
          ),
        ),
        SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: context.movixPalette.textPrimary,
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: context.movixPalette.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 4,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  /// Save button widget
  Widget _buildSaveButton(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 50,
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: context.movixPalette.accent.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Changes saved successfully!'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.greenAccent,
            ),
          );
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
        child: Text('Save Changes'),
      ),
    );
  }

  /// Header row for bookings: "My Bookings" & "View History"
  Widget _buildMyBookingsHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'My Bookings',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: context.movixPalette.textPrimary,
            fontSize: 16,
          ),
        ),
        GestureDetector(
          onTap: () {
            // Route to My Bookings tab (index 2 of BottomNavBar)
            context.findAncestorStateOfType<BottomNavBarState>()?.setIndex(2);
          },
          child: Text(
            'View History',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: context.movixPalette.accent,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  /// Dashed border browse promo banner which navigates back to movie selection
  Widget _buildBrowseBanner(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(
        color: context.movixPalette.divider,
        strokeWidth: 1.0,
        gap: 4.0,
        dash: 6.0,
        radius: 12.0,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            Icon(
              Icons.confirmation_number_outlined,
              size: 32,
              color: context.movixPalette.textHint,
            ),
            SizedBox(height: AppSpacing.sm),
            Text(
              'No upcoming premieres? Time to find\nyour next movie.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.movixPalette.textSecondary,
                height: 1.4,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppSpacing.sm + 2),
            GestureDetector(
              onTap: () {
                // Navigate back to the Home/Discover Movies tab (index 0)
                context.findAncestorStateOfType<BottomNavBarState>()?.setIndex(
                  0,
                );
              },
              child: Text(
                'Browse Now',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: context.movixPalette.accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// ── Review Section ──
  Widget _buildReviewSection(BuildContext context) {
    final reviewableMovies = MockData.activeScheduledMovies;
    final selectedReviewMovieTitle = reviewableMovies.any(
      (movie) => movie.title == _selectedReviewMovieTitle,
    )
        ? _selectedReviewMovieTitle
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Title
        Text(
          'Leave a Review',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: context.movixPalette.textPrimary,
            fontSize: 16,
          ),
        ),
        SizedBox(height: AppSpacing.md),

        // Warning Banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 4,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3CD),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: const Color(0xFFFFD600), width: 1.2),
          ),
          child: Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: Color(0xFFB8860B),
                size: 20,
              ),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Please write a review only after watching the movie.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF7A5C00),
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.lg),

        if (_reviewSubmitted) ...[
          // Success State
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.greenAccent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.greenAccent, width: 1),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: AppColors.greenAccent,
                  size: 36,
                ),
                SizedBox(height: AppSpacing.sm),
                Text(
                  'Thank you for your review!',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.greenAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    5,
                    (i) => Icon(
                      i < _reviewStars ? Icons.star : Icons.star_border,
                      color: const Color(0xFFFFD600),
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: AppSpacing.md),
          Center(
            child: TextButton(
              onPressed: () => setState(() {
                _reviewSubmitted = false;
                _reviewStars = 0;
                _reviewController.clear();
              }),
              child: Text(
                'Write another review',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.movixPalette.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ] else ...[
          // Movie Selector Dropdown
          Text(
            'Select Movie',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: context.movixPalette.textSecondary,
              fontSize: 11,
            ),
          ),
          SizedBox(height: 6),
          DropdownButtonFormField<String>(
            // ignore: deprecated_member_use
            value: selectedReviewMovieTitle,
            isExpanded: true,
            decoration: InputDecoration(
              hintText: 'Select a movie to review',
              hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.movixPalette.textHint,
                fontSize: 13,
              ),
              filled: true,
              fillColor: context.movixPalette.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: BorderSide.none,
              ),
            ),
            items: reviewableMovies.map((movie) {
              return DropdownMenuItem<String>(
                value: movie.title,
                child: Text(
                  movie.title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.movixPalette.textPrimary,
                  ),
                ),
              );
            }).toList(),
            onChanged: (val) => setState(() => _selectedReviewMovieTitle = val),
          ),
          if (reviewableMovies.isEmpty) ...[
            SizedBox(height: AppSpacing.sm),
            Text(
              'Only movies with scheduled shows can be reviewed.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.movixPalette.textSecondary,
              ),
            ),
          ],
          SizedBox(height: AppSpacing.md),

          // Star Rating
          Text(
            'Your Rating',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: context.movixPalette.textSecondary,
              fontSize: 11,
            ),
          ),
          SizedBox(height: AppSpacing.sm),
          Row(
            children: List.generate(5, (index) {
              final starIndex = index + 1;
              return GestureDetector(
                onTap: () => setState(() => _reviewStars = starIndex),
                child: AnimatedScale(
                  scale: _reviewStars >= starIndex ? 1.15 : 1.0,
                  duration: const Duration(milliseconds: 150),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(
                      _reviewStars >= starIndex
                          ? Icons.star
                          : Icons.star_border,
                      color: _reviewStars >= starIndex
                          ? const Color(0xFFFFD600)
                          : context.movixPalette.textHint,
                      size: 34,
                    ),
                  ),
                ),
              );
            }),
          ),
          SizedBox(height: AppSpacing.lg),

          // Review Text Field
          Text(
            'Your Review',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: context.movixPalette.textSecondary,
              fontSize: 11,
            ),
          ),
          SizedBox(height: 6),
          TextField(
            controller: _reviewController,
            maxLines: 4,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.movixPalette.textPrimary,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              hintText: 'Share your experience about the movie...',
              hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.movixPalette.textHint,
                fontSize: 13,
              ),
              filled: true,
              fillColor: context.movixPalette.surface,
              contentPadding: const EdgeInsets.all(AppSpacing.md),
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
          SizedBox(height: AppSpacing.lg),

          // Submit Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () async {
                final selectedMovieIsReviewable = MockData.activeScheduledMovies
                    .any((movie) => movie.title == _selectedReviewMovieTitle);
                if (!selectedMovieIsReviewable) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Please select a movie to review.'),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                if (_reviewStars == 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Please select a star rating first.'),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                if (_reviewController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Please write a review before submitting.'),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                final newReview = ReviewModel(
                  id: 'rev_${DateTime.now().millisecondsSinceEpoch}',
                  movieTitle: _selectedReviewMovieTitle!,
                  userName: _nameController.text.trim().isNotEmpty
                      ? _nameController.text.trim()
                      : 'Alexander Sterling',
                  userInitials: 'AS',
                  rating: _reviewStars,
                  comment: _reviewController.text.trim(),
                  timeAgo: 'Just now',
                  isApproved: true,
                );

                MockData.reviews.insert(0, newReview);
                await SupabaseCatalogService.instance.saveMovieRating(
                  _selectedReviewMovieTitle!,
                  _reviewStars.toDouble(),
                );
                await MockData.saveAll();

                setState(() => _reviewSubmitted = true);
              },
              icon: Icon(Icons.send_rounded, size: 18),
              label: Text(
                'Submit Review',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.movixPalette.accent,
                foregroundColor: context.movixPalette.onAccent,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
          ),
        ],

        SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  /// Log Out button — signs out the current session and navigates to /login.
  Widget _buildLogoutButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        icon: Icon(Icons.logout, size: 18),
        label: Text('Log Out'),
        onPressed: () async {
          await AuthService.instance.logout();
          if (context.mounted) {
            Navigator.pushNamedAndRemoveUntil(
              context,
              AppRouter.login,
              (r) => false,
            );
          }
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: context.movixPalette.accent,
          side: BorderSide(color: context.movixPalette.accent),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// Custom painter to draw beautiful dashed borders around the promo card
class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;
  final double dash;
  final double radius;

  _DashedBorderPainter({
    this.color = Colors.grey,
    this.strokeWidth = 1.0,
    this.gap = 4.0,
    this.dash = 6.0,
    this.radius = 12.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          Radius.circular(radius),
        ),
      );

    final dashPath = _buildDashPath(path, dash, gap);
    canvas.drawPath(dashPath, paint);
  }

  Path _buildDashPath(Path source, double dash, double gap) {
    final Path dest = Path();
    for (final PathMetric metric in source.computeMetrics()) {
      double distance = 0.0;
      bool draw = true;
      while (distance < metric.length) {
        final double length = draw ? dash : gap;
        if (draw) {
          dest.addPath(
            metric.extractPath(distance, distance + length),
            Offset.zero,
          );
        }
        distance += length;
        draw = !draw;
      }
    }
    return dest;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
