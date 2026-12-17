import 'package:flutter/material.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/core/constants/app_constants.dart';
import 'package:booking/screens/owner/widgets/admin_app_bar.dart';
import 'package:booking/screens/owner/widgets/admin_dropdown.dart';
import 'package:booking/screens/owner/widgets/admin_text_field.dart';
import 'package:booking/screens/owner/widgets/admin_button.dart';
import 'package:booking/core/utils/ist_time_utils.dart';
import 'package:booking/data/mock_data.dart';
import 'package:booking/models/movie_model.dart';
import 'package:booking/screens/owner/schedule_management/edit_schedule_dialog.dart';
import 'package:booking/services/supabase_catalog_service.dart';

class OwnerScheduleScreen extends StatefulWidget {
  final String theaterName;
  const OwnerScheduleScreen({super.key, this.theaterName = 'Kairali'});

  @override
  State<OwnerScheduleScreen> createState() => _OwnerScheduleScreenState();
}

class _OwnerScheduleScreenState extends State<OwnerScheduleScreen> {
  late String _selectedMovie;
  late String _selectedTheater;
  String _selectedScreen = 'Screen 01';

  late final TextEditingController _dateCtrl;
  late DateTime _selectedDateObj;

  // Occupied slots per date and screen: DateLabel -> Screen -> Set of times
  final Map<String, Map<String, Set<String>>> _occupiedSlots = {};

  // Schedule preview state per date and screen: DateLabel -> Screen -> {movie, time}
  final Map<String, Map<String, Map<String, String>>> _schedulePreview = {};

  // Default time slots used for any theater not explicitly listed
  static const Map<String, List<String>> _defaultScreenSlots = {
    'Screen 01': ['10:00 AM', '01:30 PM', '04:30 PM', '07:30 PM', '09:30 PM'],
    'Screen 02': ['11:00 AM', '02:30 PM', '05:30 PM', '08:30 PM', '11:20 PM'],
  };

  static const Map<String, Map<String, List<String>>> _theaterData = {
    'Kairali': {
      'Screen 01': ['10:00 AM', '01:30 PM', '04:30 PM', '07:30 PM', '09:30 PM'],
      'Screen 02': ['11:00 AM', '02:30 PM', '05:30 PM', '08:30 PM', '11:20 PM'],
    },
    'Nila': {
      'Screen 01': ['11:00 AM', '02:30 PM', '05:30 PM', '08:30 PM', '11:20 PM'],
      'Screen 02': ['10:00 AM', '01:30 PM', '04:30 PM', '07:30 PM', '09:30 PM'],
    },
  };

  List<String> get _timeSlots {
    // Look up by theater name first; fall back to the default slots so any
    // theater always has times to display.
    return _theaterData[_selectedTheater]?[_selectedScreen] ??
        _defaultScreenSlots[_selectedScreen] ??
        ['10:00 AM', '01:30 PM', '04:30 PM', '07:30 PM', '09:30 PM'];
  }

  final Set<String> _selectedTimes = {};

  List<MovieModel> get _availableMovies {
    final forTheater = MockData.allMovies
        .where(
          (m) => m.theaters.any(
            (t) => MockData.theaterMatches(t, widget.theaterName),
          ),
        )
        .toList();
    if (forTheater.isNotEmpty) return forTheater;
    return MockData.allMovies;
  }

  @override
  void initState() {
    super.initState();
    SupabaseCatalogService.instance.dataVersion.addListener(
      _onMovieDataChanged,
    );
    final avail = _availableMovies;
    _selectedMovie = avail.isNotEmpty
        ? avail.first.title
        : (MockData.allMovies.isNotEmpty ? MockData.allMovies.first.title : '');
    // Lock the theater to the owner's own theater
    _selectedTheater = widget.theaterName;
    // Use IST-aligned date so the saved label matches the user module's date chips
    final now = IstTimeUtils.nowInIst();
    _selectedDateObj = DateTime.utc(now.year, now.month, now.day);
    _dateCtrl = TextEditingController(
      text:
          '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}',
    );
    _loadExistingSchedules();
  }

  void _onMovieDataChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    SupabaseCatalogService.instance.dataVersion.removeListener(
      _onMovieDataChanged,
    );
    _dateCtrl.dispose();
    super.dispose();
  }

  /// Loads existing schedules from MockData into local preview state so the
  /// timeline and occupied slot indicators reflect already-saved data.
  void _loadExistingSchedules() {
    final dateLabel = IstTimeUtils.formatDateLabel(_selectedDateObj);
    MockData.movieSchedules.forEach((movieTitle, dates) {
      final theaterMap = dates[dateLabel];
      if (theaterMap == null) return;
      final screenMap = theaterMap[_selectedTheater];
      if (screenMap == null) return;
      screenMap.forEach((screen, times) {
        if (times.isNotEmpty) {
          _schedulePreview.putIfAbsent(dateLabel, () => {})[screen] = {
            'movie': movieTitle,
            'time': times.first,
          };
          _occupiedSlots
              .putIfAbsent(dateLabel, () => {})
              .putIfAbsent(screen, () => {})
              .addAll(times);
        }
      });
    });
  }

  Set<String> get _allOccupiedTimes {
    final dateLabel = IstTimeUtils.formatDateLabel(_selectedDateObj);
    final Set<String> times = {};

    for (final movieEntry in MockData.movieSchedules.entries) {
      final theaterMap = movieEntry.value[dateLabel];
      if (theaterMap != null) {
        final screenMap = theaterMap[_selectedTheater];
        if (screenMap != null) {
          final scheduledTimes = screenMap[_selectedScreen];
          if (scheduledTimes != null) {
            times.addAll(scheduledTimes);
          }
        }
      }
    }

    times.addAll(_occupiedSlots[dateLabel]?[_selectedScreen] ?? {});
    return times;
  }

  bool _isOccupied(String time) {
    return _allOccupiedTimes.contains(time);
  }

  /// Returns true if any selected slot is adjacent to an occupied slot on the same screen
  bool get _hasOverlapRisk {
    final occupiedTimes = _allOccupiedTimes;
    for (final selectedTime in _selectedTimes) {
      final selectedIdx = _timeSlots.indexOf(selectedTime);
      for (final occ in occupiedTimes) {
        final occIdx = _timeSlots.indexOf(occ);
        if ((selectedIdx - occIdx).abs() == 1) return true;
      }
    }
    return false;
  }

  /// First selected time that has an overlap risk (for display in warning)
  String get _overlapRiskTime {
    final occupiedTimes = _allOccupiedTimes;
    for (final selectedTime in _selectedTimes) {
      final selectedIdx = _timeSlots.indexOf(selectedTime);
      for (final occ in occupiedTimes) {
        final occIdx = _timeSlots.indexOf(occ);
        if ((selectedIdx - occIdx).abs() == 1) return selectedTime;
      }
    }
    return _selectedTimes.isEmpty ? '' : _selectedTimes.first;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.movixPalette.background,
      appBar: AdminAppBar(title: widget.theaterName, showBackButton: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──
            Text(
              'Schedule a Show',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                color: context.movixPalette.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: AppSpacing.xs),
            Text(
              'Assign movies to screens and manage daily\ntime slots.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            SizedBox(height: AppSpacing.xl),

            // ── Form Card ──
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: context.movixPalette.background,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.shadowColor.withValues(alpha: 0.05),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
                border: Border.all(
                  color: context.movixPalette.divider.withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select Movie',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  SizedBox(height: AppSpacing.xs),
                  AdminDropdown<String>(
                    value:
                        _availableMovies.any((m) => m.title == _selectedMovie)
                        ? _selectedMovie
                        : null,
                    hintText: 'Select a movie',
                    prefixIcon: Icon(
                      Icons.movie_creation_outlined,
                      color: context.movixPalette.textSecondary,
                    ),
                    items: _availableMovies.map((movie) {
                      return DropdownMenuItem(
                        value: movie.title,
                        child: Text(movie.title),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedMovie = val);
                    },
                  ),
                  SizedBox(height: AppSpacing.md),

                  Text(
                    'Theater',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  SizedBox(height: AppSpacing.xs),
                  // Read-only: owner can only schedule for their own theater
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.md,
                    ),
                    decoration: BoxDecoration(
                      color: context.movixPalette.surface,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(
                        color: context.movixPalette.divider.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.location_city_outlined,
                          color: context.movixPalette.textSecondary,
                          size: 20,
                        ),
                        SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            _selectedTheater,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: context.movixPalette.textPrimary,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: context.movixPalette.accent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                          child: Text(
                            'YOUR THEATER',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: context.movixPalette.accent,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 9,
                                  letterSpacing: 0.5,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: AppSpacing.md),

                  Text(
                    'Select Screen',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  SizedBox(height: AppSpacing.xs),
                  AdminDropdown<String>(
                    value: _selectedScreen,
                    prefixIcon: Icon(
                      Icons.grid_view_outlined,
                      color: context.movixPalette.textSecondary,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Screen 01',
                        child: Text('Screen 01'),
                      ),
                      DropdownMenuItem(
                        value: 'Screen 02',
                        child: Text('Screen 02'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedScreen = val;
                          _selectedTimes.clear();
                        });
                      }
                    },
                  ),
                  SizedBox(height: AppSpacing.md),

                  Text('Date', style: Theme.of(context).textTheme.titleSmall),
                  SizedBox(height: AppSpacing.xs),
                  AdminTextField(
                    controller: _dateCtrl,
                    readOnly: true,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        setState(() {
                          // Normalize to UTC midnight to match generateAvailableDates labels
                          _selectedDateObj = DateTime.utc(
                            picked.year,
                            picked.month,
                            picked.day,
                          );
                          // Update the text field for visual confirmation
                          _dateCtrl.text =
                              '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
                        });
                      }
                    },
                    prefixIcon: Icon(
                      Icons.calendar_today_outlined,
                      color: context.movixPalette.textSecondary,
                    ),
                  ),
                  SizedBox(height: AppSpacing.md),

                  Row(
                    children: [
                      Text(
                        'Available Time Slots',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),

                      const Spacer(),
                      if (_selectedTimes.isNotEmpty)
                        Text(
                          '${_selectedTimes.length} selected',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: context.movixPalette.accent,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                    ],
                  ),
                  SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: _timeSlots.map((time) {
                      final bool isSelected = _selectedTimes.contains(time);
                      final bool isOccupied = _isOccupied(time);

                      return GestureDetector(
                        onTap: isOccupied
                            ? null
                            : () {
                                setState(() {
                                  // Toggle: tap to select, tap again to deselect
                                  if (isSelected) {
                                    _selectedTimes.remove(time);
                                  } else {
                                    _selectedTimes.add(time);
                                  }
                                });
                              },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 50),
                          width:
                              (MediaQuery.of(context).size.width -
                                  (AppSpacing.lg * 4) -
                                  AppSpacing.sm * 2) /
                              3,
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                            horizontal: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? context.movixPalette.accent
                                : isOccupied
                                ? context.movixPalette.surface
                                : context.movixPalette.background,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(
                              color: isSelected
                                  ? context.movixPalette.accent
                                  : isOccupied
                                  ? context.movixPalette.divider
                                  : context.movixPalette.divider,
                              width: isSelected ? 1.5 : 1,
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
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (isSelected || isOccupied) ...[
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: isSelected
                                        ? context.movixPalette.onAccent
                                        : context.movixPalette.textHint,
                                    size: 12,
                                  ),
                                  SizedBox(width: 3),
                                ],
                                Text(
                                  time,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: isSelected
                                            ? context.movixPalette.onAccent
                                            : isOccupied
                                            ? context.movixPalette.textHint
                                            : context.movixPalette.textPrimary,
                                        fontWeight: (isSelected || isOccupied)
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        fontSize: 12,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  SizedBox(height: AppSpacing.xl),

                  AdminButton(
                    text:
                        'Confirm Schedule (${_selectedTimes.length} slot${_selectedTimes.length > 1 ? 's' : ''})',
                    icon: Icons.event_available,
                    onPressed: _selectedTimes.isEmpty
                        ? null
                        : () async {
                            final sortedTimes = _selectedTimes.toList()
                              ..sort((a, b) {
                                return _timeSlots
                                    .indexOf(a)
                                    .compareTo(_timeSlots.indexOf(b));
                              });
                            final timeSummary = sortedTimes.join(', ');
                            final dateLabel = IstTimeUtils.formatDateLabel(
                              _selectedDateObj,
                            );

                            _schedulePreview.putIfAbsent(
                              dateLabel,
                              () => {},
                            )[_selectedScreen] = {
                              'movie': _selectedMovie,
                              'time': sortedTimes.first,
                            };
                            _occupiedSlots
                                .putIfAbsent(dateLabel, () => {})
                                .putIfAbsent(_selectedScreen, () => {})
                                .addAll(_selectedTimes);

                            // Save to global schedules so the user app sees it
                            MockData.movieSchedules.putIfAbsent(
                              _selectedMovie,
                              () => {},
                            );
                            MockData.movieSchedules[_selectedMovie]!
                                .putIfAbsent(dateLabel, () => {});
                            MockData.movieSchedules[_selectedMovie]![dateLabel]!
                                .putIfAbsent(_selectedTheater, () => {});

                            // Keep any existing times and add the newly selected ones
                            final existingTimes =
                                MockData
                                    .movieSchedules[_selectedMovie]![dateLabel]![_selectedTheater]![_selectedScreen] ??
                                [];
                            final newTimesSet = Set<String>.from(existingTimes)
                              ..addAll(_selectedTimes);

                            // Sort times chronologically
                            final sortedGlobalTimes = newTimesSet.toList()
                              ..sort((a, b) {
                                return _timeSlots
                                    .indexOf(a)
                                    .compareTo(_timeSlots.indexOf(b));
                              });
                            MockData.movieSchedules[_selectedMovie]![dateLabel]![_selectedTheater]![_selectedScreen] =
                                sortedGlobalTimes;

                            // Ensure this theater is recorded in the movie's theaters list
                            final movieIdx = MockData.allMovies.indexWhere(
                              (m) =>
                                  m.title.trim().toLowerCase() ==
                                  _selectedMovie.trim().toLowerCase(),
                            );
                            if (movieIdx != -1) {
                              final currentMovie = MockData.allMovies[movieIdx];
                              if (!currentMovie.theaters.any(
                                (t) => MockData.theaterMatches(
                                  t,
                                  _selectedTheater,
                                ),
                              )) {
                                final updatedTheaters = List<String>.from(
                                  currentMovie.theaters,
                                )..add(_selectedTheater);
                                final updatedMovie = currentMovie.copyWith(
                                  theaters: updatedTheaters,
                                );
                                MockData.allMovies[movieIdx] = updatedMovie;
                                final featIdx = MockData.featuredMovies
                                    .indexWhere(
                                      (m) =>
                                          m.id == currentMovie.id ||
                                          m.title.trim().toLowerCase() ==
                                              _selectedMovie
                                                  .trim()
                                                  .toLowerCase(),
                                    );
                                if (featIdx != -1) {
                                  MockData.featuredMovies[featIdx] =
                                      updatedMovie;
                                }
                              }
                            }

                            // Persist immediately
                            final messenger = ScaffoldMessenger.of(context);
                            try {
                              await SupabaseCatalogService.instance
                                  .saveTheaterSchedules(_selectedTheater);
                            } catch (error, stackTrace) {
                              debugPrint(
                                'Owner schedule sync failed: $error\n$stackTrace',
                              );
                              if (mounted) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Schedule could not be synchronized: $error',
                                    ),
                                  ),
                                );
                              }
                              return;
                            }

                            setState(() {
                              _selectedTimes.clear();
                              _selectedTimes.add(
                                _timeSlots.firstWhere(
                                  (t) => !_isOccupied(t),
                                  orElse: () => _timeSlots.first,
                                ),
                              );
                            });
                            messenger.showSnackBar(
                              SnackBar(
                                backgroundColor: context.movixPalette.accent,
                                behavior: SnackBarBehavior.floating,
                                duration: const Duration(seconds: 3),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.sm,
                                  ),
                                ),
                                content: Row(
                                  children: [
                                    Icon(
                                      Icons.check_circle_outline,
                                      color: context.movixPalette.onAccent,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '$_selectedMovie on $_selectedScreen\n$timeSummary',
                                        style: TextStyle(
                                          color: context.movixPalette.onAccent,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                  ),
                ],
              ),
            ),
            SizedBox(height: AppSpacing.xxl),

            // ── Daily Schedule Preview ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Daily Schedule Preview',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Row(
                  children: [
                    _buildLegendItem(context.movixPalette.accent, 'Occupied'),
                    SizedBox(width: AppSpacing.sm),
                    _buildLegendItem(context.movixPalette.textHint, 'Free'),
                  ],
                ),
              ],
            ),
            SizedBox(height: AppSpacing.lg),

            // Timeline Header
            Row(
              children: [
                SizedBox(
                  width: 80,
                  child: Text(
                    'Screen',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '08 AM',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      Text(
                        '10 AM',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      Text(
                        '12 PM',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: AppSpacing.md),

            // Timelines — driven by _schedulePreview and _selectedScreen
            _buildTimelineRow(
              'SCR 01',
              'Screen 01',
              _schedulePreview[IstTimeUtils.formatDateLabel(
                    _selectedDateObj,
                  )]?['Screen 01']?['movie'] ??
                  'No Show Scheduled',
              _schedulePreview[IstTimeUtils.formatDateLabel(
                    _selectedDateObj,
                  )]?['Screen 01']?['time'] ??
                  '--',
              0.3,
              0.4,
              _selectedScreen == 'Screen 01',
            ),
            SizedBox(height: AppSpacing.md),
            _buildTimelineRow(
              'SCR 02',
              'Screen 02',
              _schedulePreview[IstTimeUtils.formatDateLabel(
                    _selectedDateObj,
                  )]?['Screen 02']?['movie'] ??
                  'No Show Scheduled',
              _schedulePreview[IstTimeUtils.formatDateLabel(
                    _selectedDateObj,
                  )]?['Screen 02']?['time'] ??
                  '--',
              0.5,
              0.3,
              _selectedScreen == 'Screen 02',
            ),

            SizedBox(height: AppSpacing.xxl),

            // ── Warning Alert — only shown when there's an overlap risk ──
            if (_hasOverlapRisk)
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: context.movixPalette.accent.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: context.movixPalette.accent.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: context.movixPalette.accent,
                    ),
                    SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Schedule Overlap Risk',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  color: context.movixPalette.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          SizedBox(height: AppSpacing.xs),
                          Text(
                            'The selected time slot ($_overlapRiskTime) on '
                            '$_selectedScreen only leaves 15 minutes for '
                            'cleaning after the previous show.\n'
                            'Recommended buffer: 30 mins.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: context.movixPalette.textPrimary,
                                  height: 1.4,
                                ),
                          ),
                        ],
                      ),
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

  Widget _buildLegendItem(Color color, String text) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 4),
        Text(text, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }

  Widget _buildTimelineRow(
    String screen,
    String screenName,
    String movieTitle,
    String timeStr,
    double startPct,
    double widthPct,
    bool isSelected,
  ) {
    final hasSchedule = movieTitle != 'No Show Scheduled';
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Row(
            children: [
              Icon(
                isSelected ? Icons.tv : Icons.tv_outlined,
                size: 16,
                color: isSelected ? context.movixPalette.accent : context.movixPalette.textPrimary,
              ),
              SizedBox(width: 4),
              Text(
                screen,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: isSelected
                      ? context.movixPalette.textPrimary
                      : context.movixPalette.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: context.movixPalette.surface,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: MediaQuery.of(context).size.width * 0.6 * startPct,
                  width: MediaQuery.of(context).size.width * 0.6 * widthPct,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? context.movixPalette.accent.withValues(alpha: 0.2)
                          : context.movixPalette.divider,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          movieTitle,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? context.movixPalette.accent
                                : context.movixPalette.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          timeStr,
                          style: TextStyle(
                            fontSize: 9,
                            color: context.movixPalette.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Edit button — only visible when a movie is scheduled on this screen
        if (hasSchedule)
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.sm),
            child: GestureDetector(
              onTap: () async {
                // Find the times for this movie on this screen/date
                final dateLabel = IstTimeUtils.formatDateLabel(
                  _selectedDateObj,
                );
                List<String> currentTimes = [];
                MockData.movieSchedules.forEach((title, dates) {
                  if (title.trim().toLowerCase() ==
                      movieTitle.trim().toLowerCase()) {
                    final theaterMap = dates[dateLabel];
                    if (theaterMap != null) {
                      theaterMap.forEach((th, screens) {
                        if (MockData.theaterMatches(th, _selectedTheater)) {
                          final times = screens[screenName] ?? [];
                          if (times.isNotEmpty)
                            currentTimes = List<String>.from(times);
                        }
                      });
                    }
                  }
                });

                final saved = await EditScheduleDialog.show(
                  context,
                  theaterName: _selectedTheater,
                  movieTitle: movieTitle,
                  dateLabel: dateLabel,
                  currentScreen: screenName,
                  currentTimes: currentTimes,
                );
                if (saved == true && mounted) {
                  setState(() {
                    _schedulePreview.clear();
                    _occupiedSlots.clear();
                    _loadExistingSchedules();
                  });
                }
              },
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: context.movixPalette.accent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: context.movixPalette.accent.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(
                  Icons.edit_calendar_outlined,
                  size: 16,
                  color: context.movixPalette.accent,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
