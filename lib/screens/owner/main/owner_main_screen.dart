import 'package:flutter/material.dart';
import 'package:booking/core/theme/app_theme.dart';
import 'package:booking/screens/owner/dashboard/owner_dashboard_screen.dart';
import 'package:booking/screens/owner/screens_management/owner_screens_list_screen.dart';
import 'package:booking/screens/owner/movies_management/owner_movies_screen.dart';
import 'package:booking/services/auth_service.dart';
import 'package:booking/services/supabase_catalog_service.dart';

class OwnerMainScreen extends StatefulWidget {
  final String theaterName;
  const OwnerMainScreen({super.key, this.theaterName = 'Kairali'});

  @override
  State<OwnerMainScreen> createState() => _OwnerMainScreenState();
}

class _OwnerMainScreenState extends State<OwnerMainScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    SupabaseCatalogService.instance.dataVersion.addListener(
      _onMovieDataChanged,
    );
    final profile = AuthService.instance.cachedProfile;
    if (profile != null) {
      SupabaseCatalogService.instance.loadForProfile(profile).catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        debugPrint('Owner movie catalog load failed: $error\n$stackTrace');
      });
    }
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

  void setIndex(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.movixPalette.surface,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          OwnerDashboardScreen(
            theaterName: widget.theaterName,
            onNavigateToMovies: () => setIndex(1),
          ),
          OwnerMoviesScreen(theaterName: widget.theaterName),
          OwnerScreensListScreen(theaterName: widget.theaterName),
        ],
      ),
      bottomNavigationBar: Container(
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
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: setIndex,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: context.movixPalette.accent,
          unselectedItemColor: context.movixPalette.navInactive,
          showUnselectedLabels: true,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.movie_creation_outlined),
              activeIcon: Icon(Icons.movie_creation),
              label: 'Movies',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.grid_view),
              activeIcon: Icon(Icons.grid_view_rounded),
              label: 'Screens',
            ),
          ],
        ),
      ),
    );
  }
}
