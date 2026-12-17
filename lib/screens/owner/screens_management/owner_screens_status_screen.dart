import 'package:flutter/material.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/core/constants/app_constants.dart';
import 'package:booking/data/mock_data.dart';
import 'package:booking/screens/owner/widgets/admin_app_bar.dart';
import 'package:booking/screens/owner/screens_management/owner_screen_details_screen.dart';

// ── Data model for a screen's current schedule ──
class _ScreenSchedule {
  final String screenName;
  final String movieTitle;
  final String genre;
  final String currentShowTime;   // The show time that is "NOW PLAYING"
  final List<String> allShowTimes;
  final double occupancy;          // 0.0 – 1.0
  final bool isActive;

  const _ScreenSchedule({
    required this.screenName,
    required this.movieTitle,
    required this.genre,
    required this.currentShowTime,
    required this.allShowTimes,
    required this.occupancy,
    this.isActive = true,
  });
}

class OwnerScreensStatusScreen extends StatefulWidget {
  final String theaterName;
  const OwnerScreensStatusScreen({super.key, this.theaterName = 'Kairali'});

  @override
  State<OwnerScreensStatusScreen> createState() =>
      _OwnerScreensStatusScreenState();
}

class _OwnerScreensStatusScreenState extends State<OwnerScreensStatusScreen> {
  List<_ScreenSchedule> get _schedules {
    final prices = MockData.screenPrices[widget.theaterName];
    final screenNames = (prices != null && prices.isNotEmpty)
        ? (prices.keys.toList()..sort())
        : ['Screen 01', 'Screen 02'];

    return screenNames.map((screenName) {
      final scheduled = MockData.getScheduledMoviesForScreen(widget.theaterName, screenName);
      final hasScheduled = scheduled.isNotEmpty;
      final movieTitle = hasScheduled
          ? scheduled.map((s) => s.movie.title).join(', ')
          : 'No Movie Scheduled';
      final genre = hasScheduled
          ? (scheduled.first.movie.genres.isNotEmpty
              ? scheduled.first.movie.genres.join(', ')
              : 'Active Listing')
          : 'No Movie Scheduled';
      final allTimes = hasScheduled
          ? scheduled.expand((s) => s.showtimes).toSet().toList()
          : <String>[];
      final currentTime = allTimes.isNotEmpty ? allTimes.first : '--';

      return _ScreenSchedule(
        screenName: screenName,
        movieTitle: movieTitle,
        genre: genre,
        currentShowTime: currentTime,
        allShowTimes: allTimes,
        occupancy: hasScheduled ? 0.73 : 0.0,
        isActive: hasScheduled,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _schedules.where((s) => s.isActive).length;

    return Scaffold(
      backgroundColor: context.movixPalette.surface,
      appBar: AdminAppBar(
        title: widget.theaterName,
        showBackButton: Navigator.canPop(context),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Sub-header ──
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL SCREENS',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.movixPalette.textSecondary,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: AppSpacing.xs),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '$activeCount',
                          style: Theme.of(context)
                              .textTheme
                              .headlineLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: context.movixPalette.textPrimary,
                                height: 1,
                              ),
                        ),
                        SizedBox(width: AppSpacing.xs),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            'active',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: context.movixPalette.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    _buildIconBtn(Icons.filter_list, filled: true),
                    SizedBox(width: AppSpacing.sm),
                    _buildIconBtn(Icons.search),
                  ],
                ),
              ],
            ),
          ),

          // ── Legend ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                _buildLegend(context.movixPalette.accent, 'Now Playing'),
                SizedBox(width: AppSpacing.lg),
                _buildLegend(context.movixPalette.textHint, 'Upcoming'),
              ],
            ),
          ),
          SizedBox(height: AppSpacing.md),

          // ── Screen Cards List ──
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              itemCount: _schedules.length,
              separatorBuilder: (_, _) =>
                  SizedBox(height: AppSpacing.lg),
              itemBuilder: (context, index) =>
                  _buildScreenCard(_schedules[index]),
            ),
          ),
        ],
      ),
    );
  }

  // ── Screen card ──
  Widget _buildScreenCard(_ScreenSchedule schedule) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                OwnerScreenDetailsScreen(
                  theaterName: widget.theaterName,
                  screenName: schedule.screenName,
                ),
          ),
        );
      },
      onLongPress: () => _showDeleteDialog(schedule.screenName),
      child: Container(
        decoration: BoxDecoration(
          color: context.movixPalette.background,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: context.movixPalette.divider.withValues(alpha: 0.5),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadowColor.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Card header (screen name + badges) ──
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Screen icon
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: context.movixPalette.accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(
                      Icons.live_tv_outlined,
                      color: context.movixPalette.accent,
                      size: 20,
                    ),
                  ),
                  SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          schedule.screenName,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: context.movixPalette.textPrimary,
                              ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          schedule.genre,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: context.movixPalette.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  // ACTIVE badge
                  if (schedule.isActive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: context.movixPalette.accent.withValues(alpha: 0.1),
                        borderRadius:
                            BorderRadius.circular(AppRadius.full),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: context.movixPalette.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'ACTIVE',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: context.movixPalette.accent,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10,
                                ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            Divider(
              height: 1,
              color: context.movixPalette.divider.withValues(alpha: 0.5),
            ),

            // ── Now Playing movie ──
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Movie poster placeholder
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: Container(
                      width: 44,
                      height: 60,
                      color: context.movixPalette.accent.withValues(alpha: 0.15),
                      child: Icon(
                        Icons.movie_creation_outlined,
                        color: context.movixPalette.accent,
                        size: 22,
                      ),
                    ),
                  ),
                  SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: context.movixPalette.accent,
                            borderRadius:
                                BorderRadius.circular(AppRadius.full),
                          ),
                          child: Text(
                            'NOW PLAYING',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: context.movixPalette.onAccent,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 9,
                                  letterSpacing: 0.8,
                                ),
                          ),
                        ),
                        SizedBox(height: AppSpacing.xs),
                        Text(
                          schedule.movieTitle,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: context.movixPalette.textPrimary,
                              ),
                        ),
                        SizedBox(height: AppSpacing.xs),
                        // Occupancy bar
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: schedule.occupancy,
                                  backgroundColor: context.movixPalette.surface,
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(
                                    context.movixPalette.accent,
                                  ),
                                  minHeight: 5,
                                ),
                              ),
                            ),
                            SizedBox(width: AppSpacing.sm),
                            Text(
                              '${(schedule.occupancy * 100).toInt()}% full',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: context.movixPalette.accent,
                                    fontSize: 10,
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

            SizedBox(height: AppSpacing.md),

            // ── Show Times ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Text(
                'TODAY\'S SHOW TIMES',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.movixPalette.textSecondary,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w700,
                  fontSize: 10,
                ),
              ),
            ),
            SizedBox(height: AppSpacing.sm),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: schedule.allShowTimes.map((time) {
                  final bool isNow = time == schedule.currentShowTime;
                  return _buildTimeChip(time, isNow);
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Time chip ──
  Widget _buildTimeChip(String time, bool isNow) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: isNow
            ? context.movixPalette.accent
            : context.movixPalette.surface,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(
          color: isNow
              ? context.movixPalette.accent
              : context.movixPalette.divider.withValues(alpha: 0.7),
          width: isNow ? 1.5 : 1,
        ),
        boxShadow: isNow
            ? [
                BoxShadow(
                  color: context.movixPalette.accent.withValues(alpha: 0.25),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isNow) ...[
            Icon(
              Icons.play_circle_filled,
              color: context.movixPalette.onAccent,
              size: 11,
            ),
            SizedBox(width: 3),
          ],
          Text(
            time,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isNow ? context.movixPalette.onAccent : context.movixPalette.textSecondary,
              fontWeight: isNow ? FontWeight.w700 : FontWeight.w500,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // ── Icon button helper ──
  Widget _buildIconBtn(IconData icon, {bool filled = false}) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: filled ? context.movixPalette.accent : context.movixPalette.background,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: filled ? null : Border.all(color: context.movixPalette.divider),
      ),
      child: Icon(
        icon,
        color: filled ? context.movixPalette.onAccent : context.movixPalette.textPrimary,
        size: 20,
      ),
    );
  }

  // ── Legend item ──
  Widget _buildLegend(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: context.movixPalette.textSecondary),
        ),
      ],
    );
  }

  // ── Delete confirmation dialog ──
  void _showDeleteDialog(String screenName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.movixPalette.background,
        title: Text('Remove Screen'),
        content: Text('Are you sure you want to remove $screenName?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(color: context.movixPalette.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Remove',
              style: TextStyle(color: context.movixPalette.accent),
            ),
          ),
        ],
      ),
    );
  }
}
