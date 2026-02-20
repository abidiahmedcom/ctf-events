import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:iconsax/iconsax.dart';
import '../providers/theme_provider.dart';
import 'dart:ui';

class ExitDialog {
  static Future<bool> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.7),
      barrierDismissible: true,
      builder: (context) => const _ExitDialogContent(),
    );
    return result ?? false;
  }
}

class _ExitDialogContent extends StatelessWidget {
  const _ExitDialogContent();

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: _buildGlassmorphismContainer(context, themeProvider),
        );
      },
    );
  }

  Widget _buildGlassmorphismContainer(
    BuildContext context,
    ThemeProvider themeProvider,
  ) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: 320,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors:
                  themeProvider.isDarkMode
                      ? [
                        Colors.white.withOpacity(0.1),
                        Colors.white.withOpacity(0.05),
                      ]
                      : [
                        Colors.white.withOpacity(0.9),
                        Colors.white.withOpacity(0.7),
                      ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color:
                  themeProvider.isDarkMode
                      ? Colors.white.withOpacity(0.2)
                      : Colors.white.withOpacity(0.3),
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(context, themeProvider),
              _buildContent(context, themeProvider),
              _buildActions(context, themeProvider),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeProvider themeProvider) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.red.shade400, Colors.red.shade600],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withOpacity(0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Iconsax.logout_1, color: Colors.white, size: 32),
          ),
          const SizedBox(height: 16),
          Text(
            'Exit App',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color:
                  themeProvider.isDarkMode
                      ? Colors.white
                      : const Color(0xFF212121),
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, ThemeProvider themeProvider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Text(
            'Are you sure you want to exit CTF Events?',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color:
                  themeProvider.isDarkMode
                      ? Colors.white.withOpacity(0.8)
                      : const Color(0xFF757575),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You\'ll miss out on the latest CTF events!',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color:
                  themeProvider.isDarkMode
                      ? Colors.white.withOpacity(0.6)
                      : const Color(0xFF757575),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context, ThemeProvider themeProvider) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Expanded(child: _buildCancelButton(context, themeProvider)),
          const SizedBox(width: 12),
          Expanded(child: _buildExitButton(context, themeProvider)),
        ],
      ),
    );
  }

  Widget _buildCancelButton(BuildContext context, ThemeProvider themeProvider) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF5E35B1), width: 1.5),
        color: Colors.transparent,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Navigator.of(context).pop(false),
          borderRadius: BorderRadius.circular(12),
          child: Center(
            child: Text(
              'Stay',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: const Color(0xFF5E35B1),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExitButton(BuildContext context, ThemeProvider themeProvider) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.red.shade400, Colors.red.shade600],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.of(context).pop(true);
            // Exit the app
            SystemNavigator.pop();
          },
          borderRadius: BorderRadius.circular(12),
          child: Center(
            child: Text(
              'Exit',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
