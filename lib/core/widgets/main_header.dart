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
          // Kazdura brand mark.
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.primaryGreen,
                  Color(0xFF376F5C),
                ],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.18),
                  blurRadius: 9,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.account_balance_outlined,
              color: AppTheme.gold,
              size: 25,
            ),
          ),

          const SizedBox(width: 11),

          // Kazdura wordmark and tagline.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                RichText(
                  text: const TextSpan(
                    children: [
                      TextSpan(
                        text: 'kaz',
                        style: TextStyle(
                          color: AppTheme.primaryGreen,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                        ),
                      ),
                      TextSpan(
                        text: 'dura',
                        style: TextStyle(
                          color: AppTheme.gold,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isArabic ? 'رحلة سورية' : 'A SYRIAN JOURNEY',
                  style: const TextStyle(
                    color: AppTheme.labelSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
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
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

          const SizedBox(width: 4),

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