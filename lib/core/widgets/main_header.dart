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
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        children: [
          // Official Kazdura emblem.
          Image.asset(
            'assets/branding/kazdura_emblem.png',
            width: 46,
            height: 46,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const SizedBox(
                width: 46,
                height: 46,
                child: Icon(
                  Icons.account_balance_outlined,
                  color: AppTheme.primaryGreen,
                  size: 34,
                ),
              );
            },
          ),

          const SizedBox(width: 11),

          // Brand wordmark and descriptor.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: const Text(
                    'KAZDURA',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      color: AppTheme.primaryGreen,
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.4,
                      height: 1.0,
                    ),
                  ),
                ),

                const SizedBox(height: 4),

                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    isArabic
                        ? 'السياحة والتراث السوري'
                        : 'SYRIAN HERITAGE TOURISM',
                    style: const TextStyle(
                      color: AppTheme.labelSecondary,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                      height: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Language switch.
          if (showLanguageButton)
            TextButton(
              onPressed: () {
                AppLanguage.changeLanguage(
                  isArabic ? 'en' : 'ar',
                );
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                isArabic ? 'EN' : 'عربي',
                style: const TextStyle(
                  color: AppTheme.primaryGreen,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

          const SizedBox(width: 5),

          // Profile button.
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