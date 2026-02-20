import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'bookmarks_screen.dart';
import '../widgets/app_drawer.dart';
import '../widgets/premium_dialog.dart';
import '../widgets/main_app_bar.dart';
import '../widgets/ad_banner_widget.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/exit_dialog.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const HomeScreen(),
    // Bookmarks screen will be handled with a placeholder
    const ProfileScreen(),
  ];

  Widget get _bookmarksScreen {
    return BookmarksScreen(
      onNavigateToEvents: () {
        setState(() {
          _currentIndex = 0;
        });
      },
    );
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          final shouldExit = await ExitDialog.show(context);
          if (shouldExit) {
            // The dialog handles the actual exit
          }
        }
      },
      child: Scaffold(
        appBar: MainAppBar(currentIndex: _currentIndex),
        drawer: AppDrawer(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          onThemeToggle: () {
            final themeProvider = Provider.of<ThemeProvider>(
              context,
              listen: false,
            );
            themeProvider.toggleTheme();
          },
          onPremiumOptionsPressed: () {
            PremiumDialog.show(context, onPremiumActivated: _onPremiumActivated);
          },
        ),
        drawerScrimColor: Colors.transparent,
        body: SafeArea(bottom: false, child: _getBodyForIndex(_currentIndex)),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AdBannerWidget(),
            MainBottomNavigation(
              selectedIndex: _currentIndex,
              onDestinationSelected: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to get the correct body widget based on the current index
  Widget _getBodyForIndex(int index) {
    switch (index) {
      case 0:
        return _screens[0]; // Home/Events screen
      case 1:
        return _bookmarksScreen; // Bookmarks screen
      case 2:
        return _screens[1]; // Profile screen
      default:
        return _screens[0]; // Default to home screen
    }
  }

  void _onPremiumActivated() {
    // Force UI refresh immediately to remove ads
    setState(() {});

    // Redirect to Events screen if currently on Profile
    if (_currentIndex == 2) {
      // Add a small delay to allow snackbar to be visible first
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          setState(() {
            _currentIndex = 0;
          });
        }
      });
    }
  }
}
