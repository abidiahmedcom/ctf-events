import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../providers/ctf_provider.dart';
import '../providers/premium_provider.dart';
import '../providers/theme_provider.dart';
import '../services/ad_service.dart';

class MainBottomNavigation extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onDestinationSelected;

  const MainBottomNavigation({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer2<PremiumProvider, ThemeProvider>(
      builder: (context, premiumProvider, themeProvider, _) {
        final isPremium = premiumProvider.isPremium;

        return SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              color: themeProvider.isDarkMode ? Colors.grey[900] : Colors.white,
              border: Border(
                top: BorderSide(
                  color:
                      themeProvider.isDarkMode
                          ? Colors.white.withOpacity(0.1)
                          : Colors.black.withOpacity(0.1),
                  width: 0.5,
                ),
              ),
            ),
            child: NavigationBar(
              selectedIndex: selectedIndex,
              backgroundColor: Colors.transparent,
              elevation: 0,
              indicatorColor:
                  themeProvider.isDarkMode
                      ? Colors.white.withOpacity(0.2)
                      : Colors.black.withOpacity(0.1),
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              onDestinationSelected: (index) {
                onDestinationSelected(index);
                _handleTabSwitch(context, index, isPremium);
              },
              destinations: [
                NavigationDestination(
                  icon: Icon(
                    Icons.home_outlined,
                    color:
                        themeProvider.isDarkMode
                            ? Colors.white70
                            : Colors.black87,
                  ),
                  selectedIcon: Icon(
                    Icons.home,
                    color:
                        themeProvider.isDarkMode ? Colors.white : Colors.black,
                  ),
                  label: 'Events',
                ),
                NavigationDestination(
                  icon: Icon(
                    Icons.bookmark_border,
                    color:
                        themeProvider.isDarkMode
                            ? Colors.white70
                            : Colors.black87,
                  ),
                  selectedIcon: Icon(
                    Icons.bookmark,
                    color:
                        themeProvider.isDarkMode ? Colors.white : Colors.black,
                  ),
                  label: 'Bookmarks',
                ),
                NavigationDestination(
                  icon: Icon(
                    Icons.person_outline,
                    color:
                        themeProvider.isDarkMode
                            ? Colors.white70
                            : Colors.black87,
                  ),
                  selectedIcon: Icon(
                    Icons.person,
                    color:
                        themeProvider.isDarkMode ? Colors.white : Colors.black,
                  ),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleTabSwitch(BuildContext context, int index, bool isPremium) {
    // If switching to the HomeScreen (index 0), check if we need to refresh events
    if (index == 0) {
      final ctfProvider = Provider.of<CTFProvider>(context, listen: false);
      // Only refresh if needed based on time or error status
      if (ctfProvider.needsRefresh()) {
        ctfProvider.fetchEvents();
      }
    }

    // Show interstitial ad occasionally when switching tabs, if not premium
    if (index != selectedIndex && !isPremium) {
      _showInterstitialAd();
    }
  }

  void _showInterstitialAd() {
    final adService = AdService();

    // Add error handling around ad display
    try {
      adService
          .showInterstitialAd()
          .then((shown) {
            if (kDebugMode && !shown) {
              debugPrint(
                'Interstitial ad not shown - might be missing inventory (Error 3)',
              );
            }
          })
          .catchError((error) {
            debugPrint('Error showing interstitial ad: $error');
          });
    } catch (e) {
      debugPrint('Exception in interstitial ad display: $e');
    }
  }
}
