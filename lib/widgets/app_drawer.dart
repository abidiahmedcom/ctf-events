import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:provider/provider.dart';
import '../providers/premium_provider.dart';
import '../providers/theme_provider.dart';
import 'dart:ui';

class AppDrawer extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onDestinationSelected;
  final VoidCallback onThemeToggle;
  final VoidCallback onPremiumOptionsPressed;

  const AppDrawer({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onThemeToggle,
    required this.onPremiumOptionsPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer2<PremiumProvider, ThemeProvider>(
      builder: (context, premiumProvider, themeProvider, _) {
        final isPremium = premiumProvider.isPremium;

        return Drawer(
          backgroundColor: Colors.transparent,
          child: ClipRRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
              child: Container(
                decoration: BoxDecoration(
                  color:
                      themeProvider.isDarkMode
                          ? Colors.black.withOpacity(0.6)
                          : Colors.white.withOpacity(0.6),
                  border: Border(
                    right: BorderSide(
                      color:
                          themeProvider.isDarkMode
                              ? Colors.white.withOpacity(0.1)
                              : Colors.black.withOpacity(0.1),
                      width: 0.5,
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    _buildHeader(context, themeProvider, isPremium),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          const SizedBox(height: 16),
                          _buildDrawerItem(
                            context: context,
                            themeProvider: themeProvider,
                            icon: Iconsax.home_25,
                            outlineIcon: Iconsax.home_2,
                            title: 'Events',
                            isSelected: selectedIndex == 0,
                            onTap: () {
                              onDestinationSelected(0);
                              Navigator.pop(context);
                            },
                          ),
                          _buildDrawerItem(
                            context: context,
                            themeProvider: themeProvider,
                            icon: Iconsax.bookmark5,
                            outlineIcon: Iconsax.bookmark,
                            title: 'Bookmarks',
                            isSelected: selectedIndex == 1,
                            onTap: () {
                              onDestinationSelected(1);
                              Navigator.pop(context);
                            },
                          ),
                          _buildDrawerItem(
                            context: context,
                            themeProvider: themeProvider,
                            icon: Iconsax.profile_circle5,
                            outlineIcon: Iconsax.profile_circle,
                            title: 'Profile',
                            isSelected: selectedIndex == 2,
                            onTap: () {
                              onDestinationSelected(2);
                              Navigator.pop(context);
                            },
                          ),
                          const SizedBox(height: 24),
                          _buildDivider(themeProvider),
                          const SizedBox(height: 16),
                          _buildDrawerItem(
                            context: context,
                            themeProvider: themeProvider,
                            icon:
                                themeProvider.isDarkMode
                                    ? Iconsax.sun_15
                                    : Iconsax.moon5,
                            outlineIcon:
                                themeProvider.isDarkMode
                                    ? Iconsax.sun_1
                                    : Iconsax.moon,
                            title:
                                themeProvider.isDarkMode
                                    ? 'Light Mode'
                                    : 'Dark Mode',
                            onTap: () {
                              onThemeToggle();
                              Navigator.pop(context);
                            },
                          ),
                          if (!isPremium)
                            _buildDrawerItem(
                              context: context,
                              themeProvider: themeProvider,
                              icon: Iconsax.crown5,
                              outlineIcon: Iconsax.crown5,
                              title: 'Go Premium',
                              iconColor: const Color(0xFFFFB800),
                              onTap: () {
                                Navigator.pop(context);
                                onPremiumOptionsPressed();
                              },
                            ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(
    BuildContext context,
    ThemeProvider themeProvider,
    bool isPremium,
  ) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors:
                themeProvider.isDarkMode
                    ? [
                      Colors.blue.withOpacity(0.3),
                      Colors.purple.withOpacity(0.3),
                    ]
                    : [
                      Colors.blue.withOpacity(0.2),
                      Colors.purple.withOpacity(0.2),
                    ],
          ),
          border: Border.all(
            color:
                themeProvider.isDarkMode
                    ? Colors.white.withOpacity(0.1)
                    : Colors.black.withOpacity(0.1),
            width: 0.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color:
                        themeProvider.isDarkMode
                            ? Colors.white.withOpacity(0.15)
                            : Colors.black.withOpacity(0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                          themeProvider.isDarkMode
                              ? Colors.white.withOpacity(0.2)
                              : Colors.black.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    Iconsax.flag5,
                    color:
                        themeProvider.isDarkMode
                            ? Colors.white
                            : Colors.black87,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'CTF Events',
                    style: TextStyle(
                      color:
                          themeProvider.isDarkMode
                              ? Colors.white
                              : Colors.black87,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color:
                    isPremium
                        ? const Color(0xFFFFB800).withOpacity(0.2)
                        : themeProvider.isDarkMode
                        ? Colors.white.withOpacity(0.1)
                        : Colors.black.withOpacity(0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color:
                      isPremium
                          ? const Color(0xFFFFB800).withOpacity(0.3)
                          : themeProvider.isDarkMode
                          ? Colors.white.withOpacity(0.1)
                          : Colors.black.withOpacity(0.1),
                  width: 0.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isPremium)
                    const Icon(
                      Iconsax.crown5,
                      color: Color(0xFFFFB800),
                      size: 16,
                    ),
                  if (isPremium) const SizedBox(width: 6),
                  Text(
                    isPremium ? 'Premium User' : 'Free User',
                    style: TextStyle(
                      color:
                          isPremium
                              ? const Color(0xFFFFB800)
                              : themeProvider.isDarkMode
                              ? Colors.white70
                              : Colors.black87,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider(ThemeProvider themeProvider) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            themeProvider.isDarkMode
                ? Colors.white.withOpacity(0.2)
                : Colors.black.withOpacity(0.1),
            Colors.transparent,
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required BuildContext context,
    required ThemeProvider themeProvider,
    required IconData icon,
    required IconData outlineIcon,
    required String title,
    bool isSelected = false,
    required VoidCallback onTap,
    Color? iconColor,
  }) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final effectiveIconColor =
        isSelected
            ? primaryColor
            : iconColor ??
                (themeProvider.isDarkMode ? Colors.white70 : Colors.black87);

    final textColor =
        isSelected
            ? primaryColor
            : (themeProvider.isDarkMode ? Colors.white : Colors.black87);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: isSelected ? primaryColor.withOpacity(0.1) : Colors.transparent,
        border:
            isSelected
                ? Border.all(color: primaryColor.withOpacity(0.2), width: 1)
                : null,
      ),
      child: ListTile(
        leading: Icon(
          isSelected ? icon : outlineIcon,
          color: effectiveIconColor,
          size: 24,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: textColor,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            fontSize: 16,
          ),
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      ),
    );
  }
}
