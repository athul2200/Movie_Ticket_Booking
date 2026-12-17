import 'package:flutter/material.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/navigation/app_router.dart';

class AdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool showBackButton;
  final bool noLeading;
  final List<Widget>? actions;

  const AdminAppBar({
    super.key,
    this.title = 'Movix',
    this.showBackButton = false,
    this.noLeading = false,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    Widget leadingWidget = IconButton(
      icon: Icon(Icons.arrow_back, color: context.movixPalette.textPrimary),
      onPressed: () {
        if (showBackButton && Navigator.canPop(context)) {
          Navigator.pop(context);
        } else if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else {
          Navigator.pushReplacementNamed(context, AppRouter.login);
        }
      },
    );

    return AppBar(
      backgroundColor: context.movixPalette.background,
      elevation: 0,
      centerTitle: true,
      automaticallyImplyLeading: false,
      leading: leadingWidget,
      actions: [
        ...?actions,
        PopupMenuButton<ThemeMode>(
          tooltip: 'Theme',
          icon: Icon(
            ThemeController.instance.mode == ThemeMode.dark
                ? Icons.dark_mode_outlined
                : Icons.light_mode_outlined,
            color: context.movixPalette.accent,
          ),
          onSelected: ThemeController.instance.setMode,
          itemBuilder: (context) => [
            CheckedPopupMenuItem(
              value: ThemeMode.light,
              checked: ThemeController.instance.mode == ThemeMode.light,
              child: Text('Light Theme'),
            ),
            CheckedPopupMenuItem(
              value: ThemeMode.dark,
              checked: ThemeController.instance.mode == ThemeMode.dark,
              child: Text('Dark Theme'),
            ),
          ],
        ),
      ],
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: context.movixPalette.accent,
          fontWeight: FontWeight.w800,
          fontSize: 20,
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
