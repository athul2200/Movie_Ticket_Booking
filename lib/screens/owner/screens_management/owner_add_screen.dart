import 'package:flutter/material.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/core/constants/app_constants.dart';
import 'package:booking/screens/owner/widgets/admin_text_field.dart';
import 'package:booking/screens/owner/widgets/admin_dropdown.dart';
import 'package:booking/screens/owner/widgets/admin_button.dart';
import 'package:booking/data/mock_data.dart';
import 'package:booking/models/seat_row_model.dart';
import 'package:booking/services/supabase_catalog_service.dart';

class OwnerAddScreen extends StatefulWidget {
  final String theaterName;
  const OwnerAddScreen({super.key, this.theaterName = 'Kairali'});

  @override
  State<OwnerAddScreen> createState() => _OwnerAddScreenState();
}

class _OwnerAddScreenState extends State<OwnerAddScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _capacityCtrl = TextEditingController(
    text: '120',
  );

  final Map<String, TextEditingController> _rowControllers = {
    'A': TextEditingController(text: '12'),
    'B': TextEditingController(text: '12'),
    'C': TextEditingController(text: '12'),
    'D': TextEditingController(text: '12'),
  };

  String _selectedProjection = '2D';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _capacityCtrl.dispose();
    for (final ctrl in _rowControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.movixPalette.background,
      appBar: AppBar(
        backgroundColor: context.movixPalette.background,
        elevation: 0,
        centerTitle: true,
        title: Text(
          widget.theaterName,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: context.movixPalette.accent,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        leadingWidth: 200,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Row(
            children: [
              SizedBox(width: AppSpacing.md),
              Icon(
                Icons.arrow_back,
                color: context.movixPalette.textSecondary,
                size: 20,
              ),
              SizedBox(width: AppSpacing.xs),
              Text(
                'Back to Screens',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: context.movixPalette.textSecondary,
                ),
              ),
            ],
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: Row(
              children: [
                Icon(
                  Icons.notifications_none,
                  color: context.movixPalette.textPrimary,
                ),
                SizedBox(width: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: context.movixPalette.accent,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    'JD',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: context.movixPalette.onAccent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──
            Text(
              'Add New Screen',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            SizedBox(height: AppSpacing.xs),
            Text(
              'Merge room details and seating configuration\nin one view.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            SizedBox(height: AppSpacing.xl),

            // ── Screen Details Section ──
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: context.movixPalette.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: context.movixPalette.accent,
                        size: 20,
                      ),
                      SizedBox(width: AppSpacing.xs),
                      Text(
                        'Screen Details',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: AppSpacing.lg),

                  Text(
                    'Screen Name',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  SizedBox(height: AppSpacing.xs),
                  AdminTextField(
                    controller: _nameCtrl,
                    hintText: 'e.g., Screen 04',
                  ),
                  SizedBox(height: AppSpacing.md),

                  Text(
                    'Total Capacity',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  SizedBox(height: AppSpacing.xs),
                  AdminTextField(
                    controller: _capacityCtrl,
                    keyboardType: TextInputType.number,
                    suffixIcon: Icon(
                      Icons.chair_outlined,
                      color: context.movixPalette.textSecondary,
                      size: 20,
                    ),
                  ),
                  SizedBox(height: AppSpacing.md),

                  Text(
                    'Projection Type',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  SizedBox(height: AppSpacing.xs),
                  AdminDropdown<String>(
                    value: _selectedProjection,
                    items: const [
                      DropdownMenuItem(value: 'Laser', child: Text('Laser')),
                      DropdownMenuItem(value: '2D', child: Text('2D')),
                      DropdownMenuItem(
                        value: 'Dolby Cinema',
                        child: Text('Dolby Cinema'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedProjection = val);
                      }
                    },
                  ),
                ],
              ),
            ),
            SizedBox(height: AppSpacing.xl),

            // ── Seating Configuration Section ──
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: context.movixPalette.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      'SEATING CONFIGURATION',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(height: AppSpacing.lg),

                  // Screen visual
                  Center(
                    child: Container(
                      width: 120,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.movixPalette.accent,
                        boxShadow: [
                          BoxShadow(
                            color: context.movixPalette.accent.withValues(alpha: 0.3),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: AppSpacing.xs),
                  Center(
                    child: Text(
                      'SCREEN',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.movixPalette.accent,
                        letterSpacing: 2.0,
                      ),
                    ),
                  ),
                  SizedBox(height: AppSpacing.xl),

                  // Rows
                  _buildRowConfig('A', 12),
                  SizedBox(height: AppSpacing.lg),
                  _buildRowConfig('B', 12),
                  SizedBox(height: AppSpacing.lg),
                  _buildRowConfig('C', 12),
                  SizedBox(height: AppSpacing.lg),
                  _buildRowConfig('D', 12),
                  SizedBox(height: AppSpacing.xl),

                  // Add Row Button
                  OutlinedButton(
                    onPressed: () {},
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                      side: BorderSide(
                        color: context.movixPalette.divider,
                        style: BorderStyle.solid,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    child: Text(
                      '+ Add Row',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: context.movixPalette.textSecondary,
                      ),
                    ),
                  ),
                  SizedBox(height: AppSpacing.xl),

                  // Create Screen Button
                  AdminButton(
                    text: 'Create Screen',
                    icon: Icons.add_circle_outline,
                    onPressed: () async {
                      final name = _nameCtrl.text.trim();
                      final capacity = int.tryParse(_capacityCtrl.text.trim());
                      if (name.isEmpty || capacity == null || capacity < 1) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Enter a screen name and valid capacity.',
                            ),
                          ),
                        );
                        return;
                      }
                      final screenNames =
                          MockData.screenPrices[widget.theaterName]?.keys ??
                          const <String>[];
                      if (screenNames.any(
                        (screen) => screen.toLowerCase() == name.toLowerCase(),
                      )) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'A screen with this name already exists.',
                            ),
                          ),
                        );
                        return;
                      }
                      final rows = _rowControllers.entries
                          .map(
                            (entry) => SeatRow(
                              rowName: entry.key,
                              seatCount: int.tryParse(entry.value.text) ?? 0,
                            ),
                          )
                          .where((row) => row.seatCount > 0)
                          .toList();
                      MockData.screenPrices.putIfAbsent(
                        widget.theaterName,
                        () => {},
                      )[name] = 140;
                      MockData.screenCapacities.putIfAbsent(
                        widget.theaterName,
                        () => {},
                      )[name] = capacity;
                      MockData.screenLayouts.putIfAbsent(
                        widget.theaterName,
                        () => {},
                      )[name] = rows;
                      final navigator = Navigator.of(context);
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        await SupabaseCatalogService.instance
                            .saveTheaterScreens(widget.theaterName);
                        if (mounted) navigator.pop(true);
                      } catch (error, stackTrace) {
                        debugPrint(
                          'Screen creation failed: $error\n$stackTrace',
                        );
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'Screen could not be saved: $error',
                              ),
                            ),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRowConfig(String letter, int seats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.movixPalette.accent,
                shape: BoxShape.circle,
              ),
              child: Text(
                letter,
                style: TextStyle(
                  color: context.movixPalette.onAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SizedBox(width: AppSpacing.md),
            Text('SEATS', style: Theme.of(context).textTheme.labelSmall),
            SizedBox(width: AppSpacing.sm),
            SizedBox(
              width: 60,
              height: 32,
              child: TextField(
                controller: _rowControllers[letter],
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  contentPadding: EdgeInsets.zero,
                  filled: true,
                  fillColor: context.movixPalette.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide: BorderSide(color: context.movixPalette.divider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide: BorderSide(color: context.movixPalette.divider),
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: Row(
                children: List.generate(
                  10, // Mock showing 10 small boxes
                  (index) => Container(
                    margin: const EdgeInsets.only(right: 4),
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: context.movixPalette.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
