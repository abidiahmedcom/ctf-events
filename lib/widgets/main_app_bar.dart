import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/premium_provider.dart';
import 'dart:async';
import 'animated_theme_switch.dart';

class MainAppBar extends StatelessWidget implements PreferredSizeWidget {
  final int currentIndex;

  const MainAppBar({super.key, required this.currentIndex});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return AppBar(
          title: _getTitle(themeProvider),
          elevation: 0,
          backgroundColor:
              themeProvider.isDarkMode ? Colors.grey[900] : Colors.white,
          foregroundColor:
              themeProvider.isDarkMode ? Colors.white : Colors.black,
          iconTheme: IconThemeData(
            color: themeProvider.isDarkMode ? Colors.white : Colors.black,
          ),
          actions: [
            const PremiumCountdownWidget(),
            const AnimatedThemeSwitch(),
          ],
        );
      },
    );
  }

  Widget _getTitle(ThemeProvider themeProvider) {
    final textColor = themeProvider.isDarkMode ? Colors.white : Colors.black;

    switch (currentIndex) {
      case 0:
        return Text(
          'CTF Events',
          style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
        );
      case 1:
        return Text(
          'Bookmarks',
          style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
        );
      case 2:
        return Text(
          'Profile',
          style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
        );
      default:
        return Text(
          'CTF Events',
          style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
        );
    }
  }
}

/// Widget to display premium countdown timer in the app bar
class PremiumCountdownWidget extends StatefulWidget {
  const PremiumCountdownWidget({super.key});

  @override
  State<PremiumCountdownWidget> createState() => _PremiumCountdownWidgetState();
}

class _PremiumCountdownWidgetState extends State<PremiumCountdownWidget> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Update every second
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<PremiumProvider, ThemeProvider>(
      builder: (context, premiumProvider, themeProvider, _) {
        // Only show if user has temporary premium
        if (!premiumProvider.isPremium ||
            premiumProvider.isPermanentPremium ||
            premiumProvider.tempPremiumUntil == null) {
          return const SizedBox.shrink();
        }

        final now = DateTime.now();
        final timeLeft = premiumProvider.tempPremiumUntil!.difference(now);

        // Don't show if expired
        if (timeLeft.isNegative) {
          return const SizedBox.shrink();
        }

        final minutes = timeLeft.inMinutes;
        final seconds = timeLeft.inSeconds % 60;

        return Container(
          margin: const EdgeInsets.only(right: 8.0),
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.1),
            border: Border.all(color: Colors.green, width: 1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.timer, size: 16, color: Colors.green),
              const SizedBox(width: 4),
              Text(
                '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
                style: TextStyle(
                  color: Colors.green,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
