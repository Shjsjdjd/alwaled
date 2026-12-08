import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../localization/app_language.dart';

class MainHeader extends StatelessWidget {
  final VoidCallback onProfileTap;
  final bool showLanguageButton;

  const MainHeader({
    super.key,
    required this.onProfileTap,
    this.showLanguageButton = true,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic =
        Localizations.localeOf(context).languageCode == 'ar';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: Row(
        children: [
          const Icon(
            Icons.account_balance,
            color: AppTheme.primaryGreen,
            size: 27,
          ),
          const SizedBox(width: 9),
          const Expanded(
            child: Text(
              'SYRIA DISCOVER',
              style: TextStyle(
                color: AppTheme.primaryGreen,
                fontSize: 17,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
              ),
            ),
          ),
          if (showLanguageButton)
            TextButton(
              onPressed: () {
                AppLanguage.changeLanguage(
                  isArabic ? 'en' : 'ar',
                );
              },
              child: Text(
                isArabic ? 'EN' : 'عربي',
                style: const TextStyle(
                  color: AppTheme.primaryGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onProfileTap,
            borderRadius: BorderRadius.circular(30),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withValues(alpha: 0.10),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.35),
                ),
              ),
              child: const Icon(
                Icons.person_outline,
                color: AppTheme.primaryGreen,
                size: 23,
              ),
            ),
          ),
        ],
      ),
    );
  }
}