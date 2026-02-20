import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/premium_provider.dart';
import '../services/ad_service.dart';

class AdBannerWidget extends StatelessWidget {
  const AdBannerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PremiumProvider>(
      builder: (context, premiumProvider, _) {
        final isPremium = premiumProvider.isPremium;

        if (isPremium) {
          return const SizedBox.shrink(); // Don't show ads for premium users
        }

        final adService = AdService();
        final bannerAd = adService.getBannerAdWidget();

        if (bannerAd == null) {
          return const SizedBox.shrink(); // Don't show anything if ad fails to load
        }

        return bannerAd;
      },
    );
  }
}
