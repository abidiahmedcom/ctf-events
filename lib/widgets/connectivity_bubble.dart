import 'dart:async';
import 'package:flutter/material.dart';
import '../services/connectivity_service.dart';
import 'package:iconsax/iconsax.dart';

class ConnectivityBubble extends StatefulWidget {
  final VoidCallback? onRetry;

  const ConnectivityBubble({super.key, this.onRetry});

  @override
  State<ConnectivityBubble> createState() => _ConnectivityBubbleState();
}

class _ConnectivityBubbleState extends State<ConnectivityBubble>
    with SingleTickerProviderStateMixin {
  final ConnectivityService _connectivityService = ConnectivityService();
  bool _isVisible = false;
  bool _isConnected = true;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _initializeConnectivity();

    // Show immediately if we're offline (will be updated by connectivity check)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkInitialConnectivity();
    });
  }

  Future<void> _checkInitialConnectivity() async {
    final isConnected = await _connectivityService.isConnected();
    print('Initial connectivity check: $isConnected'); // Debug log
    _updateConnectionStatus(isConnected);
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticOut),
    );
  }

  Future<void> _initializeConnectivity() async {
    // Check initial connectivity
    final isConnected = await _connectivityService.isConnected();
    _updateConnectionStatus(isConnected);

    // Listen for connectivity changes
    _connectivityService.connectionStatus.listen(_updateConnectionStatus);

    // Also periodically check connectivity every 3 seconds when bubble is visible
    _startPeriodicCheck();
  }

  void _startPeriodicCheck() {
    Timer.periodic(const Duration(seconds: 3), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }

      // Only check if we're currently showing as offline
      if (!_isConnected) {
        final isConnected = await _connectivityService.isConnected();
        _updateConnectionStatus(isConnected);
      }
    });
  }

  void _updateConnectionStatus(bool isConnected) {
    if (mounted) {
      setState(() {
        _isConnected = isConnected;
        _isVisible = !isConnected;
      });

      if (!isConnected) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    }
  }

  Future<void> _handleRetry() async {
    final isConnected = await _connectivityService.isConnected();
    _updateConnectionStatus(isConnected);

    if (widget.onRetry != null) {
      widget.onRetry!();
    }
  }

  void _hideBubble() {
    if (mounted) {
      setState(() {
        _isVisible = false;
      });
      _animationController.reverse();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isVisible) {
      return const SizedBox.shrink();
    }

    return Positioned(
      top: MediaQuery.of(context).padding.top + 20,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            elevation: 6,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  colors: [Colors.orange.shade600, Colors.red.shade600],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                children: [
                  Icon(Iconsax.global_refresh, color: Colors.white, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'No Internet Connection',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          'Please check your internet connection',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: _handleRetry,
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Retry',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: _hideBubble,
                    icon: Icon(
                      Iconsax.close_circle,
                      color: Colors.white,
                      size: 18,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(minWidth: 24, minHeight: 24),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
