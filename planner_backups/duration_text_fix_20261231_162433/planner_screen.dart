import 'dart:convert';
import 'dart:math';

import '../hotels/hotel_details_screen.dart';
import '../restaurants/restaurant_details_screen.dart';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/main_header.dart';
import '../../core/services/hotel_api_service.dart';

const String _storageKey = 'kazdura_saved_trips';

// Activity prices are editable per-person estimates in USD.
// They are estimates, not verified admission or ticket prices.
double _defaultActivityPrice(dynamic activity) {
  final category = activity is Map ? activity['category']?.toString() : null;

  final tier = activity is Map ? activity['cost']?.toString() : null;

  final base = switch (category) {
    'History' => 8.0,
    'Architecture' => 7.0,
    'Nature' => 6.0,
    'Food' => 15.0,
    'Culture' => 10.0,
    'Adventure' => 18.0,
    _ => 10.0,
  };

  final multiplier = switch (tier) {
    'Budget' => 0.6,
    'Luxury' => 1.8,
    _ => 1.0,
  };

  return double.parse((base * multiplier).toStringAsFixed(2));
}

double _activityPrice(dynamic activity) {
  if (activity is Map) {
    final raw = activity['price'];

    if (raw is num && raw.isFinite && raw >= 0) {
      return raw.toDouble();
    }

    final parsed = double.tryParse(raw?.toString() ?? '');

    if (parsed != null && parsed.isFinite && parsed >= 0) {
      return parsed;
    }
  }

  // Backward compatibility for trips saved before activity pricing.
  return _defaultActivityPrice(activity);
}

class _Destination {
  final String name;
  final String ar;
  final String description;
  final String arDescription;
  final IconData icon;

  const _Destination(
    this.name,
    this.ar,
    this.description,
    this.arDescription,
    this.icon,
  );
}

const _destinations = <_Destination>[
  _Destination(
    'Damascus',
    'Ã˜Â¯Ã™â€¦Ã˜Â´Ã™â€š',
    'Explore one of the oldest continuously inhabited cities.',
    'Ã˜Â§Ã™Æ’Ã˜ÂªÃ˜Â´Ã™Â Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯Ã˜Â© Ã™â€¦Ã™â€  Ã˜Â£Ã™â€šÃ˜Â¯Ã™â€¦ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¯Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â£Ã™â€¡Ã™Ë†Ã™â€žÃ˜Â© Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â§Ã™â€žÃ™â€¦.',
    Icons.account_balance,
  ),
  _Destination(
    'Palmyra',
    'Ã˜ÂªÃ˜Â¯Ã™â€¦Ã˜Â±',
    'Discover the remarkable ruins of an ancient desert city.',
    'Ã˜Â§Ã™Æ’Ã˜ÂªÃ˜Â´Ã™Â Ã˜Â¢Ã˜Â«Ã˜Â§Ã˜Â± Ã™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â© Ã˜ÂµÃ˜Â­Ã˜Â±Ã˜Â§Ã™Ë†Ã™Å Ã˜Â© Ã˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®Ã™Å Ã˜Â© Ã™â€¦Ã˜Â°Ã™â€¡Ã™â€žÃ˜Â©.',
    Icons.temple_buddhist,
  ),
  _Destination(
    'Aleppo',
    'Ã˜Â­Ã™â€žÃ˜Â¨',
    'Experience historic markets, architecture and cuisine.',
    'Ã˜Â§Ã˜Â³Ã˜ÂªÃ™Æ’Ã˜Â´Ã™Â Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â³Ã™Ë†Ã˜Â§Ã™â€š Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®Ã™Å Ã˜Â© Ã™Ë†Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã˜Â§Ã˜Â±Ã˜Â© Ã™Ë†Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â·Ã˜Â¨Ã˜Â® Ã˜Â§Ã™â€žÃ˜Â­Ã™â€žÃ˜Â¨Ã™Å .',
    Icons.castle,
  ),
  _Destination(
    'Latakia',
    'Ã˜Â§Ã™â€žÃ™â€žÃ˜Â§Ã˜Â°Ã™â€šÃ™Å Ã˜Â©',
    'Enjoy the Mediterranean coastline and surrounding nature.',
    'Ã˜Â§Ã˜Â³Ã˜ÂªÃ™â€¦Ã˜ÂªÃ˜Â¹ Ã˜Â¨Ã˜Â³Ã˜Â§Ã˜Â­Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â­Ã˜Â± Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ™Ë†Ã˜Â³Ã˜Â· Ã™Ë†Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â¨Ã™Å Ã˜Â¹Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™Å Ã˜Â·Ã˜Â©.',
    Icons.beach_access,
  ),
  _Destination(
    'Homs',
    'Ã˜Â­Ã™â€¦Ã˜Âµ',
    'Explore historic landmarks and traditional city life.',
    'Ã˜Â§Ã™Æ’Ã˜ÂªÃ˜Â´Ã™Â Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¹Ã˜Â§Ã™â€žÃ™â€¦ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®Ã™Å Ã˜Â© Ã™Ë†Ã˜Â§Ã™â€žÃ˜Â­Ã™Å Ã˜Â§Ã˜Â© Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™â€žÃ™Å Ã˜Â¯Ã™Å Ã˜Â©.',
    Icons.mosque,
  ),
  _Destination(
    'Hama',
    'Ã˜Â­Ã™â€¦Ã˜Â§Ã˜Â©',
    'Discover the famous ancient water wheels and old city.',
    'Ã˜Â§Ã™Æ’Ã˜ÂªÃ˜Â´Ã™Â Ã˜Â§Ã™â€žÃ™â€ Ã™Ë†Ã˜Â§Ã˜Â¹Ã™Å Ã˜Â± Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®Ã™Å Ã˜Â© Ã™Ë†Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â© Ã˜Â§Ã™â€žÃ™â€šÃ˜Â¯Ã™Å Ã™â€¦Ã˜Â©.',
    Icons.water,
  ),
  _Destination(
    'Bosra',
    'Ã˜Â¨Ã˜ÂµÃ˜Â±Ã™â€°',
    'Visit an extraordinary ancient Roman city.',
    'Ã˜Â²Ã˜Â± Ã™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â© Ã˜Â±Ã™Ë†Ã™â€¦Ã˜Â§Ã™â€ Ã™Å Ã˜Â© Ã˜Â£Ã˜Â«Ã˜Â±Ã™Å Ã˜Â© Ã˜Â§Ã˜Â³Ã˜ÂªÃ˜Â«Ã™â€ Ã˜Â§Ã˜Â¦Ã™Å Ã˜Â©.',
    Icons.account_balance_outlined,
  ),
  _Destination(
    'Crac des Chevaliers',
    'Ã™â€šÃ™â€žÃ˜Â¹Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â­Ã˜ÂµÃ™â€ ',
    'Explore one of the most impressive medieval castles.',
    'Ã˜Â§Ã˜Â³Ã˜ÂªÃ™Æ’Ã˜Â´Ã™Â Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯Ã˜Â© Ã™â€¦Ã™â€  Ã˜Â£Ã˜Â±Ã™Ë†Ã˜Â¹ Ã˜Â§Ã™â€žÃ™â€šÃ™â€žÃ˜Â§Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®Ã™Å Ã˜Â©.',
    Icons.shield,
  ),
];

const _interestNames = [
  'History',
  'Architecture',
  'Nature',
  'Food',
  'Culture',
  'Adventure',
];

const Map<String, List<Map<String, String>>> _activities = {
  'Damascus': [
    {
      'name': 'Umayyad Mosque',
      'ar': 'Ã˜Â§Ã™â€žÃ˜Â¬Ã˜Â§Ã™â€¦Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜Â£Ã™â€¦Ã™Ë†Ã™Å ',
      'category': 'History',
      'time': '09:00',
      'cost': 'Budget',
    },
    {
      'name': 'Al-Hamidiyah Souq',
      'ar': 'Ã˜Â³Ã™Ë†Ã™â€š Ã˜Â§Ã™â€žÃ˜Â­Ã™â€¦Ã™Å Ã˜Â¯Ã™Å Ã˜Â©',
      'category': 'Culture',
      'time': '10:00',
      'cost': 'Budget',
    },
    {
      'name': 'Azem Palace',
      'ar': 'Ã™â€šÃ˜ÂµÃ˜Â± Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â¸Ã™â€¦',
      'category': 'Architecture',
      'time': '11:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Traditional Syrian Breakfast',
      'ar': 'Ã™ÂÃ˜Â·Ã™Ë†Ã˜Â± Ã˜Â³Ã™Ë†Ã˜Â±Ã™Å  Ã˜ÂªÃ™â€šÃ™â€žÃ™Å Ã˜Â¯Ã™Å ',
      'category': 'Food',
      'time': '08:00',
      'cost': 'Budget',
    },
    {
      'name': 'Straight Street',
      'ar': 'Ã˜Â§Ã™â€žÃ˜Â´Ã˜Â§Ã˜Â±Ã˜Â¹ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â³Ã˜ÂªÃ™â€šÃ™Å Ã™â€¦',
      'category': 'History',
      'time': '12:00',
      'cost': 'Budget',
    },
    {
      'name': 'Bab Touma Quarter',
      'ar': 'Ã˜Â­Ã™Å  Ã˜Â¨Ã˜Â§Ã˜Â¨ Ã˜ÂªÃ™Ë†Ã™â€¦Ã˜Â§',
      'category': 'Culture',
      'time': '16:00',
      'cost': 'Budget',
    },
    {
      'name': 'Damascus Old City Walk',
      'ar': 'Ã˜Â¬Ã™Ë†Ã™â€žÃ˜Â© Ã™ÂÃ™Å  Ã˜Â¯Ã™â€¦Ã˜Â´Ã™â€š Ã˜Â§Ã™â€žÃ™â€šÃ˜Â¯Ã™Å Ã™â€¦Ã˜Â©',
      'category': 'Culture',
      'time': '17:00',
      'cost': 'Budget',
    },
    {
      'name': 'National Museum of Damascus',
      'ar': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â­Ã™Â Ã˜Â§Ã™â€žÃ™Ë†Ã˜Â·Ã™â€ Ã™Å  Ã˜Â¨Ã˜Â¯Ã™â€¦Ã˜Â´Ã™â€š',
      'category': 'History',
      'time': '13:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Khan Asaad Pasha',
      'ar': 'Ã˜Â®Ã˜Â§Ã™â€  Ã˜Â£Ã˜Â³Ã˜Â¹Ã˜Â¯ Ã˜Â¨Ã˜Â§Ã˜Â´Ã˜Â§',
      'category': 'Architecture',
      'time': '14:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Traditional Damascene Dinner',
      'ar':
          'Ã˜Â¹Ã˜Â´Ã˜Â§Ã˜Â¡ Ã˜Â¯Ã™â€¦Ã˜Â´Ã™â€šÃ™Å  Ã˜ÂªÃ™â€šÃ™â€žÃ™Å Ã˜Â¯Ã™Å ',
      'category': 'Food',
      'time': '19:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Mount Qasioun Viewpoint',
      'ar':
          'Ã˜Â¥Ã˜Â·Ã™â€žÃ˜Â§Ã™â€žÃ˜Â© Ã˜Â¬Ã˜Â¨Ã™â€ž Ã™â€šÃ˜Â§Ã˜Â³Ã™Å Ã™Ë†Ã™â€ ',
      'category': 'Nature',
      'time': '18:00',
      'cost': 'Budget',
    },
    {
      'name': 'Damascene Handicraft Workshop',
      'ar': 'Ã™Ë†Ã˜Â±Ã˜Â´Ã˜Â© Ã˜Â­Ã˜Â±Ã™Â Ã™Å Ã˜Â¯Ã™Ë†Ã™Å Ã˜Â© Ã˜Â¯Ã™â€¦Ã˜Â´Ã™â€šÃ™Å Ã˜Â©',
      'category': 'Culture',
      'time': '15:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Local Food Tasting',
      'ar': 'Ã˜ÂªÃ˜Â°Ã™Ë†Ã™â€š Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â£Ã™Æ’Ã™Ë†Ã™â€žÃ˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™â€žÃ™Å Ã˜Â©',
      'category': 'Food',
      'time': '20:00',
      'cost': 'Luxury',
    },
  ],
  'Palmyra': [
    {
      'name': 'Temple of Bel Site',
      'ar': 'Ã™â€¦Ã™Ë†Ã™â€šÃ˜Â¹ Ã™â€¦Ã˜Â¹Ã˜Â¨Ã˜Â¯ Ã˜Â¨Ã™â€ž',
      'category': 'History',
      'time': '09:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Colonnaded Street',
      'ar': 'Ã˜Â§Ã™â€žÃ˜Â´Ã˜Â§Ã˜Â±Ã˜Â¹ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¹Ã™â€¦Ã˜Â¯',
      'category': 'Architecture',
      'time': '10:00',
      'cost': 'Budget',
    },
    {
      'name': 'Roman Theatre',
      'ar': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â³Ã˜Â±Ã˜Â­ Ã˜Â§Ã™â€žÃ˜Â±Ã™Ë†Ã™â€¦Ã˜Â§Ã™â€ Ã™Å ',
      'category': 'History',
      'time': '11:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Ancient City Exploration',
      'ar': 'Ã˜Â¬Ã™Ë†Ã™â€žÃ˜Â© Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â«Ã˜Â±Ã™Å Ã˜Â©',
      'category': 'Adventure',
      'time': '12:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Palmyra Museum Visit',
      'ar': 'Ã˜Â²Ã™Å Ã˜Â§Ã˜Â±Ã˜Â© Ã™â€¦Ã˜ÂªÃ˜Â­Ã™Â Ã˜ÂªÃ˜Â¯Ã™â€¦Ã˜Â±',
      'category': 'History',
      'time': '13:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Desert Landscape Walk',
      'ar': 'Ã˜Â¬Ã™Ë†Ã™â€žÃ˜Â© Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â´Ã™â€¡Ã˜Â¯ Ã˜Â§Ã™â€žÃ˜ÂµÃ˜Â­Ã˜Â±Ã˜Â§Ã™Ë†Ã™Å ',
      'category': 'Nature',
      'time': '16:00',
      'cost': 'Budget',
    },
    {
      'name': 'Oasis and Palm Groves',
      'ar': 'Ã˜Â§Ã™â€žÃ™Ë†Ã˜Â§Ã˜Â­Ã˜Â© Ã™Ë†Ã˜Â¨Ã˜Â³Ã˜Â§Ã˜ÂªÃ™Å Ã™â€  Ã˜Â§Ã™â€žÃ™â€ Ã˜Â®Ã™Å Ã™â€ž',
      'category': 'Nature',
      'time': '15:00',
      'cost': 'Budget',
    },
    {
      'name': 'Local Bedouin Cuisine',
      'ar': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â·Ã˜Â¨Ã˜Â® Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â¯Ã™Ë†Ã™Å  Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™â€žÃ™Å ',
      'category': 'Food',
      'time': '18:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Ancient Tombs Area',
      'ar': 'Ã™â€¦Ã™â€ Ã˜Â·Ã™â€šÃ˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¯Ã˜Â§Ã™ÂÃ™â€  Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â«Ã˜Â±Ã™Å Ã˜Â©',
      'category': 'Architecture',
      'time': '14:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Desert Photography Stop',
      'ar': 'Ã˜Â§Ã˜Â³Ã˜ÂªÃ˜Â±Ã˜Â§Ã˜Â­Ã˜Â© Ã™â€žÃ™â€žÃ˜ÂªÃ˜ÂµÃ™Ë†Ã™Å Ã˜Â± Ã˜Â§Ã™â€žÃ˜ÂµÃ˜Â­Ã˜Â±Ã˜Â§Ã™Ë†Ã™Å ',
      'category': 'Adventure',
      'time': '17:00',
      'cost': 'Budget',
    },
  ],
  'Aleppo': [
    {
      'name': 'Aleppo Citadel',
      'ar': 'Ã™â€šÃ™â€žÃ˜Â¹Ã˜Â© Ã˜Â­Ã™â€žÃ˜Â¨',
      'category': 'History',
      'time': '09:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Al-Madina Souq',
      'ar': 'Ã˜Â³Ã™Ë†Ã™â€š Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â©',
      'category': 'Culture',
      'time': '10:00',
      'cost': 'Budget',
    },
    {
      'name': 'Great Mosque of Aleppo',
      'ar': 'Ã˜Â§Ã™â€žÃ˜Â¬Ã˜Â§Ã™â€¦Ã˜Â¹ Ã˜Â§Ã™â€žÃ™Æ’Ã˜Â¨Ã™Å Ã˜Â± Ã™ÂÃ™Å  Ã˜Â­Ã™â€žÃ˜Â¨',
      'category': 'Architecture',
      'time': '11:00',
      'cost': 'Budget',
    },
    {
      'name': 'Traditional Aleppian Breakfast',
      'ar': 'Ã™ÂÃ˜Â·Ã™Ë†Ã˜Â± Ã˜Â­Ã™â€žÃ˜Â¨Ã™Å  Ã˜ÂªÃ™â€šÃ™â€žÃ™Å Ã˜Â¯Ã™Å ',
      'category': 'Food',
      'time': '08:00',
      'cost': 'Budget',
    },
    {
      'name': 'Historic Aleppo Streets',
      'ar': 'Ã˜Â£Ã˜Â²Ã™â€šÃ˜Â© Ã˜Â­Ã™â€žÃ˜Â¨ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®Ã™Å Ã˜Â©',
      'category': 'Culture',
      'time': '15:00',
      'cost': 'Budget',
    },
    {
      'name': 'Khan al-Wazir',
      'ar': 'Ã˜Â®Ã˜Â§Ã™â€  Ã˜Â§Ã™â€žÃ™Ë†Ã˜Â²Ã™Å Ã˜Â±',
      'category': 'Architecture',
      'time': '12:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Aleppo Soap and Crafts',
      'ar': 'Ã˜ÂµÃ˜Â§Ã˜Â¨Ã™Ë†Ã™â€  Ã˜Â­Ã™â€žÃ˜Â¨ Ã™Ë†Ã˜Â§Ã™â€žÃ˜Â­Ã˜Â±Ã™Â Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™â€žÃ™Å Ã˜Â¯Ã™Å Ã˜Â©',
      'category': 'Culture',
      'time': '13:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Aleppian Cuisine Tasting',
      'ar': 'Ã˜ÂªÃ˜Â°Ã™Ë†Ã™â€š Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â·Ã˜Â¨Ã˜Â® Ã˜Â§Ã™â€žÃ˜Â­Ã™â€žÃ˜Â¨Ã™Å ',
      'category': 'Food',
      'time': '14:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Historic Hammam Visit',
      'ar': 'Ã˜Â²Ã™Å Ã˜Â§Ã˜Â±Ã˜Â© Ã˜Â­Ã™â€¦Ã˜Â§Ã™â€¦ Ã˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®Ã™Å ',
      'category': 'Culture',
      'time': '17:00',
      'cost': 'Luxury',
    },
    {
      'name': 'Traditional Sweets Tasting',
      'ar': 'Ã˜ÂªÃ˜Â°Ã™Ë†Ã™â€š Ã˜Â§Ã™â€žÃ˜Â­Ã™â€žÃ™Ë†Ã™Å Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™â€žÃ™Å Ã˜Â¯Ã™Å Ã˜Â©',
      'category': 'Food',
      'time': '16:00',
      'cost': 'Budget',
    },
    {
      'name': 'Old City Architecture Walk',
      'ar': 'Ã˜Â¬Ã™Ë†Ã™â€žÃ˜Â© Ã™ÂÃ™Å  Ã˜Â¹Ã™â€¦Ã˜Â§Ã˜Â±Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â© Ã˜Â§Ã™â€žÃ™â€šÃ˜Â¯Ã™Å Ã™â€¦Ã˜Â©',
      'category': 'Architecture',
      'time': '18:00',
      'cost': 'Budget',
    },
    {
      'name': 'Local Market Exploration',
      'ar': 'Ã˜Â§Ã˜Â³Ã˜ÂªÃ™Æ’Ã˜Â´Ã˜Â§Ã™Â Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â³Ã™Ë†Ã˜Â§Ã™â€š Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™â€žÃ™Å Ã˜Â©',
      'category': 'Adventure',
      'time': '19:00',
      'cost': 'Budget',
    },
  ],
  'Latakia': [
    {
      'name': 'Latakia Corniche',
      'ar': 'Ã™Æ’Ã™Ë†Ã˜Â±Ã™â€ Ã™Å Ã˜Â´ Ã˜Â§Ã™â€žÃ™â€žÃ˜Â§Ã˜Â°Ã™â€šÃ™Å Ã˜Â©',
      'category': 'Nature',
      'time': '09:00',
      'cost': 'Budget',
    },
    {
      'name': 'Mediterranean Beach',
      'ar': 'Ã˜Â´Ã˜Â§Ã˜Â·Ã˜Â¦ Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â­Ã˜Â± Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ™Ë†Ã˜Â³Ã˜Â·',
      'category': 'Adventure',
      'time': '10:00',
      'cost': 'Budget',
    },
    {
      'name': 'Seafood Lunch',
      'ar': 'Ã˜ÂºÃ˜Â¯Ã˜Â§Ã˜Â¡ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â£Ã™Æ’Ã™Ë†Ã™â€žÃ˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â­Ã˜Â±Ã™Å Ã˜Â©',
      'category': 'Food',
      'time': '13:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Coastal Sunset',
      'ar': 'Ã˜ÂºÃ˜Â±Ã™Ë†Ã˜Â¨ Ã˜Â§Ã™â€žÃ˜Â´Ã™â€¦Ã˜Â³ Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â³Ã˜Â§Ã˜Â­Ã™â€ž',
      'category': 'Nature',
      'time': '18:00',
      'cost': 'Budget',
    },
    {
      'name': 'Old City Market',
      'ar': 'Ã˜Â³Ã™Ë†Ã™â€š Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â© Ã˜Â§Ã™â€žÃ™â€šÃ˜Â¯Ã™Å Ã™â€¦Ã˜Â©',
      'category': 'Culture',
      'time': '11:00',
      'cost': 'Budget',
    },
    {
      'name': 'Local Fish Market',
      'ar': 'Ã˜Â³Ã™Ë†Ã™â€š Ã˜Â§Ã™â€žÃ˜Â³Ã™â€¦Ã™Æ’ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™â€žÃ™Å ',
      'category': 'Culture',
      'time': '08:00',
      'cost': 'Budget',
    },
    {
      'name': 'Coastal Boat Excursion',
      'ar': 'Ã˜Â±Ã˜Â­Ã™â€žÃ˜Â© Ã˜Â¨Ã˜Â­Ã˜Â±Ã™Å Ã˜Â© Ã˜Â³Ã˜Â§Ã˜Â­Ã™â€žÃ™Å Ã˜Â©',
      'category': 'Adventure',
      'time': '15:00',
      'cost': 'Luxury',
    },
    {
      'name': 'Mediterranean Food Tasting',
      'ar': 'Ã˜ÂªÃ˜Â°Ã™Ë†Ã™â€š Ã™â€¦Ã˜Â£Ã™Æ’Ã™Ë†Ã™â€žÃ˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â­Ã˜Â± Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ™Ë†Ã˜Â³Ã˜Â·',
      'category': 'Food',
      'time': '19:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Nearby Countryside Drive',
      'ar': 'Ã˜Â¬Ã™Ë†Ã™â€žÃ˜Â© Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ˜Â±Ã™Å Ã™Â Ã˜Â§Ã™â€žÃ™â€šÃ˜Â±Ã™Å Ã˜Â¨',
      'category': 'Nature',
      'time': '16:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Seaside CafÃƒÂ© Break',
      'ar': 'Ã˜Â§Ã˜Â³Ã˜ÂªÃ˜Â±Ã˜Â§Ã˜Â­Ã˜Â© Ã™ÂÃ™Å  Ã™â€¦Ã™â€šÃ™â€¡Ã™â€° Ã™â€¦Ã˜Â·Ã™â€ž Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â­Ã˜Â±',
      'category': 'Food',
      'time': '17:00',
      'cost': 'Luxury',
    },
  ],
  'Homs': [
    {
      'name': 'Khalid ibn al-Walid Mosque',
      'ar': 'Ã™â€¦Ã˜Â³Ã˜Â¬Ã˜Â¯ Ã˜Â®Ã˜Â§Ã™â€žÃ˜Â¯ Ã˜Â¨Ã™â€  Ã˜Â§Ã™â€žÃ™Ë†Ã™â€žÃ™Å Ã˜Â¯',
      'category': 'History',
      'time': '09:00',
      'cost': 'Budget',
    },
    {
      'name': 'Historic Homs Centre',
      'ar': 'Ã™Ë†Ã˜Â³Ã˜Â· Ã˜Â­Ã™â€¦Ã˜Âµ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®Ã™Å ',
      'category': 'Culture',
      'time': '10:00',
      'cost': 'Budget',
    },
    {
      'name': 'Traditional Local Lunch',
      'ar': 'Ã˜ÂºÃ˜Â¯Ã˜Â§Ã˜Â¡ Ã™â€¦Ã˜Â­Ã™â€žÃ™Å  Ã˜ÂªÃ™â€šÃ™â€žÃ™Å Ã˜Â¯Ã™Å ',
      'category': 'Food',
      'time': '13:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Historic Architecture Walk',
      'ar': 'Ã˜Â¬Ã™Ë†Ã™â€žÃ˜Â© Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã˜Â§Ã˜Â±Ã˜Â© Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®Ã™Å Ã˜Â©',
      'category': 'Architecture',
      'time': '15:00',
      'cost': 'Budget',
    },
    {
      'name': 'Old City Streets',
      'ar': 'Ã˜Â´Ã™Ë†Ã˜Â§Ã˜Â±Ã˜Â¹ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â© Ã˜Â§Ã™â€žÃ™â€šÃ˜Â¯Ã™Å Ã™â€¦Ã˜Â©',
      'category': 'Culture',
      'time': '11:00',
      'cost': 'Budget',
    },
    {
      'name': 'Local Sweets Tasting',
      'ar': 'Ã˜ÂªÃ˜Â°Ã™Ë†Ã™â€š Ã˜Â§Ã™â€žÃ˜Â­Ã™â€žÃ™Ë†Ã™Å Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™â€žÃ™Å Ã˜Â©',
      'category': 'Food',
      'time': '16:00',
      'cost': 'Budget',
    },
    {
      'name': 'Traditional Market Visit',
      'ar': 'Ã˜Â²Ã™Å Ã˜Â§Ã˜Â±Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â³Ã™Ë†Ã™â€š Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™â€žÃ™Å Ã˜Â¯Ã™Å ',
      'category': 'Culture',
      'time': '12:00',
      'cost': 'Budget',
    },
    {
      'name': 'Churches and Historic Sites',
      'ar': 'Ã˜Â§Ã™â€žÃ™Æ’Ã™â€ Ã˜Â§Ã˜Â¦Ã˜Â³ Ã™Ë†Ã˜Â§Ã™â€žÃ™â€¦Ã™Ë†Ã˜Â§Ã™â€šÃ˜Â¹ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®Ã™Å Ã˜Â©',
      'category': 'History',
      'time': '14:00',
      'cost': 'Budget',
    },
    {
      'name': 'Orontes Riverside Walk',
      'ar': 'Ã™â€ Ã˜Â²Ã™â€¡Ã˜Â© Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â¶Ã™ÂÃ˜Â§Ã™Â Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â§Ã˜ÂµÃ™Å ',
      'category': 'Nature',
      'time': '17:00',
      'cost': 'Budget',
    },
    {
      'name': 'Regional Cuisine Dinner',
      'ar': 'Ã˜Â¹Ã˜Â´Ã˜Â§Ã˜Â¡ Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â·Ã˜Â¨Ã˜Â® Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™â€žÃ™Å ',
      'category': 'Food',
      'time': '19:00',
      'cost': 'Luxury',
    },
  ],
  'Hama': [
    {
      'name': 'Norias of Hama',
      'ar': 'Ã™â€ Ã™Ë†Ã˜Â§Ã˜Â¹Ã™Å Ã˜Â± Ã˜Â­Ã™â€¦Ã˜Â§Ã˜Â©',
      'category': 'History',
      'time': '09:00',
      'cost': 'Budget',
    },
    {
      'name': 'Orontes River Walk',
      'ar': 'Ã™â€ Ã˜Â²Ã™â€¡Ã˜Â© Ã˜Â¹Ã™â€žÃ™â€° Ã™â€ Ã™â€¡Ã˜Â± Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â§Ã˜ÂµÃ™Å ',
      'category': 'Nature',
      'time': '10:00',
      'cost': 'Budget',
    },
    {
      'name': 'Old City of Hama',
      'ar': 'Ã™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â© Ã˜Â­Ã™â€¦Ã˜Â§Ã˜Â© Ã˜Â§Ã™â€žÃ™â€šÃ˜Â¯Ã™Å Ã™â€¦Ã˜Â©',
      'category': 'Culture',
      'time': '11:00',
      'cost': 'Budget',
    },
    {
      'name': 'Traditional Syrian Food',
      'ar': 'Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â¹Ã˜Â§Ã™â€¦ Ã˜Â§Ã™â€žÃ˜Â³Ã™Ë†Ã˜Â±Ã™Å  Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™â€žÃ™Å Ã˜Â¯Ã™Å ',
      'category': 'Food',
      'time': '13:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Historic Waterwheel Bridges',
      'ar': 'Ã˜Â¬Ã˜Â³Ã™Ë†Ã˜Â± Ã˜Â§Ã™â€žÃ™â€ Ã™Ë†Ã˜Â§Ã˜Â¹Ã™Å Ã˜Â± Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®Ã™Å Ã˜Â©',
      'category': 'Architecture',
      'time': '12:00',
      'cost': 'Budget',
    },
    {
      'name': 'Old Neighbourhood Walk',
      'ar': 'Ã˜Â¬Ã™Ë†Ã™â€žÃ˜Â© Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â­Ã™Å Ã˜Â§Ã˜Â¡ Ã˜Â§Ã™â€žÃ™â€šÃ˜Â¯Ã™Å Ã™â€¦Ã˜Â©',
      'category': 'Culture',
      'time': '15:00',
      'cost': 'Budget',
    },
    {
      'name': 'Local Market Visit',
      'ar': 'Ã˜Â²Ã™Å Ã˜Â§Ã˜Â±Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â³Ã™Ë†Ã™â€š Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™â€žÃ™Å ',
      'category': 'Culture',
      'time': '16:00',
      'cost': 'Budget',
    },
    {
      'name': 'Riverside CafÃƒÂ© Stop',
      'ar': 'Ã˜Â§Ã˜Â³Ã˜ÂªÃ˜Â±Ã˜Â§Ã˜Â­Ã˜Â© Ã™ÂÃ™Å  Ã™â€¦Ã™â€šÃ™â€¡Ã™â€° Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™â€ Ã™â€¡Ã˜Â±',
      'category': 'Food',
      'time': '17:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Hama Heritage Photography',
      'ar': 'Ã˜ÂªÃ˜ÂµÃ™Ë†Ã™Å Ã˜Â± Ã™â€¦Ã˜Â¹Ã˜Â§Ã™â€žÃ™â€¦ Ã˜Â­Ã™â€¦Ã˜Â§Ã˜Â© Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜Â§Ã˜Â«Ã™Å Ã˜Â©',
      'category': 'Adventure',
      'time': '18:00',
      'cost': 'Budget',
    },
    {
      'name': 'Regional Breakfast',
      'ar': 'Ã™ÂÃ˜Â·Ã™Ë†Ã˜Â± Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â·Ã˜Â¨Ã˜Â® Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™â€žÃ™Å ',
      'category': 'Food',
      'time': '08:00',
      'cost': 'Budget',
    },
  ],
  'Bosra': [
    {
      'name': 'Bosra Roman Theatre',
      'ar': 'Ã™â€¦Ã˜Â³Ã˜Â±Ã˜Â­ Ã˜Â¨Ã˜ÂµÃ˜Â±Ã™â€° Ã˜Â§Ã™â€žÃ˜Â±Ã™Ë†Ã™â€¦Ã˜Â§Ã™â€ Ã™Å ',
      'category': 'History',
      'time': '09:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Ancient Roman Ruins',
      'ar': 'Ã˜Â§Ã™â€žÃ˜Â¢Ã˜Â«Ã˜Â§Ã˜Â± Ã˜Â§Ã™â€žÃ˜Â±Ã™Ë†Ã™â€¦Ã˜Â§Ã™â€ Ã™Å Ã˜Â© Ã˜Â§Ã™â€žÃ™â€šÃ˜Â¯Ã™Å Ã™â€¦Ã˜Â©',
      'category': 'Architecture',
      'time': '10:00',
      'cost': 'Budget',
    },
    {
      'name': 'Historic Old Town',
      'ar': 'Ã˜Â§Ã™â€žÃ˜Â¨Ã™â€žÃ˜Â¯Ã˜Â© Ã˜Â§Ã™â€žÃ™â€šÃ˜Â¯Ã™Å Ã™â€¦Ã˜Â© Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®Ã™Å Ã˜Â©',
      'category': 'Culture',
      'time': '12:00',
      'cost': 'Budget',
    },
    {
      'name': 'Black Basalt Architecture Walk',
      'ar': 'Ã˜Â¬Ã™Ë†Ã™â€žÃ˜Â© Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã˜Â§Ã˜Â±Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Â²Ã™â€žÃ˜ÂªÃ™Å Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â³Ã™Ë†Ã˜Â¯Ã˜Â§Ã˜Â¡',
      'category': 'Architecture',
      'time': '11:00',
      'cost': 'Budget',
    },
    {
      'name': 'Ancient City Exploration',
      'ar': 'Ã˜Â§Ã˜Â³Ã˜ÂªÃ™Æ’Ã˜Â´Ã˜Â§Ã™Â Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â«Ã˜Â±Ã™Å Ã˜Â©',
      'category': 'Adventure',
      'time': '13:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Local Southern Cuisine',
      'ar': 'Ã™â€¦Ã˜Â£Ã™Æ’Ã™Ë†Ã™â€žÃ˜Â§Ã˜Âª Ã˜Â¬Ã™â€ Ã™Ë†Ã˜Â¨Ã™Å Ã˜Â© Ã™â€¦Ã˜Â­Ã™â€žÃ™Å Ã˜Â©',
      'category': 'Food',
      'time': '14:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Historic Streets Photography',
      'ar': 'Ã˜ÂªÃ˜ÂµÃ™Ë†Ã™Å Ã˜Â± Ã˜Â§Ã™â€žÃ˜Â´Ã™Ë†Ã˜Â§Ã˜Â±Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®Ã™Å Ã˜Â©',
      'category': 'Culture',
      'time': '15:00',
      'cost': 'Budget',
    },
    {
      'name': 'Traditional Market Stop',
      'ar': 'Ã˜Â²Ã™Å Ã˜Â§Ã˜Â±Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â³Ã™Ë†Ã™â€š Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™â€žÃ™Å Ã˜Â¯Ã™Å ',
      'category': 'Culture',
      'time': '16:00',
      'cost': 'Budget',
    },
  ],
  'Crac des Chevaliers': [
    {
      'name': 'Crac des Chevaliers Castle',
      'ar': 'Ã™â€šÃ™â€žÃ˜Â¹Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â­Ã˜ÂµÃ™â€ ',
      'category': 'History',
      'time': '09:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Medieval Castle Walk',
      'ar': 'Ã˜Â¬Ã™Ë†Ã™â€žÃ˜Â© Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ™â€šÃ™â€žÃ˜Â¹Ã˜Â© Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®Ã™Å Ã˜Â©',
      'category': 'Architecture',
      'time': '10:00',
      'cost': 'Budget',
    },
    {
      'name': 'Surrounding Countryside',
      'ar': 'Ã˜Â§Ã™â€žÃ˜Â±Ã™Å Ã™Â Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™Å Ã˜Â·',
      'category': 'Nature',
      'time': '13:00',
      'cost': 'Budget',
    },
    {
      'name': 'Castle Interior Exploration',
      'ar': 'Ã˜Â§Ã˜Â³Ã˜ÂªÃ™Æ’Ã˜Â´Ã˜Â§Ã™Â Ã˜Â£Ã˜Â±Ã™Ë†Ã™â€šÃ˜Â© Ã˜Â§Ã™â€žÃ™â€šÃ™â€žÃ˜Â¹Ã˜Â©',
      'category': 'Adventure',
      'time': '11:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Historic Fortifications Study',
      'ar': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¹Ã˜Â±Ã™Â Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã˜ÂµÃ™Å Ã™â€ Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®Ã™Å Ã˜Â©',
      'category': 'History',
      'time': '12:00',
      'cost': 'Budget',
    },
    {
      'name': 'Village Food Experience',
      'ar': 'Ã˜ÂªÃ˜Â¬Ã˜Â±Ã˜Â¨Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â¹Ã˜Â§Ã™â€¦ Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ™â€šÃ˜Â±Ã™Å Ã˜Â©',
      'category': 'Food',
      'time': '14:00',
      'cost': 'Moderate',
    },
    {
      'name': 'Scenic Viewpoint Stop',
      'ar': 'Ã˜Â§Ã˜Â³Ã˜ÂªÃ˜Â±Ã˜Â§Ã˜Â­Ã˜Â© Ã˜Â¹Ã™â€ Ã˜Â¯ Ã™â€ Ã™â€šÃ˜Â·Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â·Ã™â€žÃ˜Â§Ã™â€žÃ˜Â©',
      'category': 'Nature',
      'time': '16:00',
      'cost': 'Budget',
    },
    {
      'name': 'Local Heritage Walk',
      'ar': 'Ã˜Â¬Ã™Ë†Ã™â€žÃ˜Â© Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜Â§Ã˜Â« Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™â€žÃ™Å ',
      'category': 'Culture',
      'time': '15:00',
      'cost': 'Budget',
    },
  ],
};

String? _destinationImagePath(String area) => switch (area) {
  'Damascus' => 'assets/images/planner/umayyad_mosque_damascus.jpg',
  'Palmyra' => 'assets/images/planner/palmyra_colonnade.jpg',
  'Aleppo' => 'assets/images/planner/aleppo_citadel.jpg',
  'Latakia' => 'assets/images/planner/latakia_harbour.jpg',
  'Homs' => 'assets/images/planner/homs_khalid_mosque.jpg',
  'Hama' => 'assets/images/planner/hama_norias.jpg',
  'Bosra' => 'assets/images/planner/bosra_theatre.jpg',
  'Crac des Chevaliers' => 'assets/images/planner/krak_des_chevaliers.jpg',
  _ => null,
};

String? _activityImagePath(String area, dynamic activity) {
  final name = activity is Map
      ? (activity['name'] ?? '').toString().toLowerCase()
      : '';

  final destination = area.toLowerCase();

  bool has(List<String> terms) => terms.any((term) => name.contains(term));

  // Food and dining activities.
  if (has([
    'breakfast',
    'traditional food',
    'syrian cuisine',
    'local cuisine',
    'food tasting',
    'culinary',
    'restaurant',
    'street food',
    'sweets',
    'dessert',
  ])) {
    return 'assets/images/planner/activities/syrian_breakfast.jpg';
  }

  // Damascus.
  if (has(['umayyad mosque'])) {
    return 'assets/images/planner/umayyad_mosque_damascus.jpg';
  }
  if (has([
    'old damascus',
    'damascus old city',
    'straight street',
    'bab touma',
    'khan',
    'souq',
    'souk',
    'azem palace',
    'historic quarter',
  ])) {
    return 'assets/images/planner/activities/damascus_old_city.jpg';
  }

  // Palmyra.
  if (has(['temple of bel', 'bel temple'])) {
    return 'assets/images/planner/activities/palmyra_temple.jpg';
  }
  if (has(['roman theatre', 'roman theater'])) {
    return 'assets/images/planner/activities/palmyra_theatre.jpg';
  }
  if (has(['palmyra', 'colonnaded street', 'colonnade'])) {
    return 'assets/images/planner/palmyra_colonnade.jpg';
  }

  // Aleppo.
  if (has(['aleppo citadel', 'citadel of aleppo'])) {
    return 'assets/images/planner/aleppo_citadel.jpg';
  }
  if (has(['great mosque of aleppo', 'aleppo mosque'])) {
    return 'assets/images/planner/activities/aleppo_mosque.jpg';
  }
  if (has([
    'aleppo old city',
    'aleppo souq',
    'aleppo souk',
    'aleppo bazaar',
    'historic aleppo',
  ])) {
    return 'assets/images/planner/activities/aleppo_old_city.jpg';
  }

  // Latakia.
  if (has([
    'latakia',
    'mediterranean beach',
    'seafood',
    'coastal',
    'corniche',
    'beach',
    'harbour',
    'harbor',
  ])) {
    return 'assets/images/planner/activities/latakia_coast.jpg';
  }

  // Homs.
  if (has(['khalid ibn al-walid', 'khalid mosque'])) {
    return 'assets/images/planner/homs_khalid_mosque.jpg';
  }
  if (has(['homs old city', 'historic homs'])) {
    return 'assets/images/planner/activities/homs_old_city.jpg';
  }

  // Hama.
  if (has(['norias', 'waterwheel', 'water wheel', 'water wheels'])) {
    return 'assets/images/planner/activities/hama_norias_detail.jpg';
  }

  // Bosra.
  if (has(['bosra', 'bostra', 'roman theatre', 'roman theater'])) {
    return 'assets/images/planner/bosra_theatre.jpg';
  }
  if (has(['ancient streets', 'old streets', 'bosra streets'])) {
    return 'assets/images/planner/activities/bosra_streets.jpg';
  }

  // Crac des Chevaliers.
  if (has([
    'crac des chevaliers',
    'medieval castle',
    'castle interior',
    'castle halls',
    'castle rooms',
  ])) {
    return 'assets/images/planner/activities/krak_interior.jpg';
  }

  // Destination-specific visual fallback.
  if (destination == 'damascus' &&
      has(['walk', 'old city', 'historic', 'market', 'architecture'])) {
    return 'assets/images/planner/activities/damascus_old_city.jpg';
  }

  if (destination == 'aleppo' &&
      has(['walk', 'historic', 'market', 'architecture'])) {
    return 'assets/images/planner/activities/aleppo_old_city.jpg';
  }

  if (destination == 'homs' &&
      has(['walk', 'historic', 'market', 'architecture'])) {
    return 'assets/images/planner/activities/homs_old_city.jpg';
  }

  if (destination == 'bosra' && has(['walk', 'historic', 'streets', 'ruins'])) {
    return 'assets/images/planner/activities/bosra_streets.jpg';
  }

  if (destination == 'crac des chevaliers' &&
      has(['walk', 'interior', 'explore', 'castle'])) {
    return 'assets/images/planner/activities/krak_interior.jpg';
  }

  return _destinationImagePath(area);
}

Widget _activityThumbnail(String area, dynamic activity, {double size = 58}) {
  final path = _activityImagePath(area, activity);

  return ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: SizedBox(
      width: size,
      height: size,
      child: path == null
          ? _destinationFallback(
              _categoryIcon(
                activity is Map ? activity['category']?.toString() : null,
              ),
            )
          : Image.asset(
              path,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  _destinationFallback(
                    _categoryIcon(
                      activity is Map ? activity['category']?.toString() : null,
                    ),
                  ),
            ),
    ),
  );
}

IconData _categoryIcon(String? category) => switch (category) {
  'History' => Icons.history_edu,
  'Architecture' => Icons.account_balance,
  'Nature' => Icons.landscape_outlined,
  'Food' => Icons.restaurant_outlined,
  'Culture' => Icons.theater_comedy_outlined,
  'Adventure' => Icons.explore_outlined,
  _ => Icons.place_outlined,
};

String _categoryArabic(String? category) => switch (category) {
  'History' => 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®',
  'Architecture' => 'Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã˜Â§Ã˜Â±Ã˜Â©',
  'Nature' => 'Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â¨Ã™Å Ã˜Â¹Ã˜Â©',
  'Food' => 'Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â¹Ã˜Â§Ã™â€¦',
  'Culture' => 'Ã˜Â§Ã™â€žÃ˜Â«Ã™â€šÃ˜Â§Ã™ÂÃ˜Â©',
  'Adventure' => 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂºÃ˜Â§Ã™â€¦Ã˜Â±Ã˜Â©',
  _ => 'Ã˜Â§Ã™â€žÃ˜Â«Ã™â€šÃ˜Â§Ã™ÂÃ˜Â©',
};

Widget _destinationFallback(IconData icon) => Container(
  decoration: const BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [AppTheme.primaryGreen, AppTheme.darkGreen],
    ),
  ),
  child: Icon(icon, color: AppTheme.gold, size: 42),
);

Widget _destinationImage(
  String area,
  IconData icon, {
  BoxFit fit = BoxFit.cover,
}) {
  final path = _destinationImagePath(area);
  if (path == null) return _destinationFallback(icon);

  return Image.asset(
    path,
    fit: fit,
    errorBuilder: (context, error, stackTrace) => _destinationFallback(icon),
  );
}

class PlannerScreen extends StatefulWidget {
  final VoidCallback onProfileTap;
  const PlannerScreen({super.key, required this.onProfileTap});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  String? _selectedArea;
  String _duration = '2Ã¢â‚¬â€œ3 days';
  String _budget = 'Moderate';
  final Set<String> _interests = {};
  List<Map<String, dynamic>> _savedTrips = [];
  bool _loading = true;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';
  String _t(String en, String ar) => _isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  Future<void> _loadTrips() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as List;
        _savedTrips = decoded
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      } catch (_) {
        _savedTrips = [];
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _persistTrips() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_savedTrips));
  }

  int get _dayCount => switch (_duration) {
    '1 day' => 1,
    '2Ã¢â‚¬â€œ3 days' => 3,
    '4Ã¢â‚¬â€œ5 days' => 5,
    '1 week' => 7,
    _ => 3,
  };

  String _destinationName(String name) {
    final d = _destinations.firstWhere((x) => x.name == name);
    return _isArabic ? d.ar : d.name;
  }

  String _durationName(String value) => switch (value) {
    '1 day' => _t('1 day', 'Ã™Å Ã™Ë†Ã™â€¦ Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯'),
    '2Ã¢â‚¬â€œ3 days' => _t(
      '2Ã¢â‚¬â€œ3 days',
      'Ã™Å Ã™Ë†Ã™â€¦Ã˜Â§Ã™â€  Ã˜Â¥Ã™â€žÃ™â€° 3 Ã˜Â£Ã™Å Ã˜Â§Ã™â€¦',
    ),
    '4Ã¢â‚¬â€œ5 days' => _t(
      '4Ã¢â‚¬â€œ5 days',
      '4 Ã˜Â¥Ã™â€žÃ™â€° 5 Ã˜Â£Ã™Å Ã˜Â§Ã™â€¦',
    ),
    '1 week' => _t('1 week', 'Ã˜Â£Ã˜Â³Ã˜Â¨Ã™Ë†Ã˜Â¹ Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯'),
    _ => value,
  };

  String _budgetName(String value) => switch (value) {
    'Budget' => _t('Budget', 'Ã˜Â§Ã™â€šÃ˜ÂªÃ˜ÂµÃ˜Â§Ã˜Â¯Ã™Å '),
    'Moderate' => _t('Moderate', 'Ã™â€¦Ã˜ÂªÃ™Ë†Ã˜Â³Ã˜Â·'),
    'Luxury' => _t('Luxury', 'Ã™ÂÃ˜Â§Ã˜Â®Ã˜Â±'),
    _ => value,
  };

  String _interestName(String value) {
    const ar = {
      'History': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®',
      'Architecture': 'Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã˜Â§Ã˜Â±Ã˜Â©',
      'Nature': 'Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â¨Ã™Å Ã˜Â¹Ã˜Â©',
      'Food': 'Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â¹Ã˜Â§Ã™â€¦',
      'Culture': 'Ã˜Â§Ã™â€žÃ˜Â«Ã™â€šÃ˜Â§Ã™ÂÃ˜Â©',
      'Adventure': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂºÃ˜Â§Ã™â€¦Ã˜Â±Ã˜Â©',
    };
    return _isArabic ? (ar[value] ?? value) : value;
  }

  List<Map<String, dynamic>> _generateItinerary(String area) {
    final source = (_activities[area] ?? [])
        .map((e) => Map<String, String>.from(e))
        .toList();

    if (source.isEmpty) {
      return List.generate(
        _dayCount,
        (i) => {'day': i + 1, 'activities': <Map<String, dynamic>>[]},
      );
    }

    int score(Map<String, String> a) {
      var value = 0;
      if (_interests.contains(a['category'])) value += 10;
      final cost = a['cost'] ?? 'Moderate';
      if (_budget == 'Budget' && cost == 'Budget') value += 5;
      if (_budget == 'Luxury' && cost == 'Luxury') value += 5;
      if (_budget == 'Moderate' && cost == 'Moderate') value += 5;
      if (_budget == 'Moderate' && cost == 'Budget') value += 2;
      return value;
    }

    final random = Random(DateTime.now().microsecondsSinceEpoch);
    source.shuffle(random);
    source.sort((a, b) => score(b).compareTo(score(a)));

    final grouped = <int, List<Map<String, String>>>{};
    for (final item in source) {
      grouped.putIfAbsent(score(item), () => []).add(item);
    }

    final ordered = <Map<String, String>>[];
    final scores = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    for (final s in scores) {
      final group = grouped[s]!..shuffle(random);
      ordered.addAll(group);
    }

    final result = <Map<String, dynamic>>[];
    var cursor = 0;

    for (var day = 0; day < _dayCount; day++) {
      final daily = <Map<String, dynamic>>[];
      final remaining = ordered.length - cursor;
      final daysLeft = _dayCount - day;
      final count = min(4, (remaining / daysLeft).ceil());

      for (var i = 0; i < count && cursor < ordered.length; i++, cursor++) {
        final item = ordered[cursor];
        daily.add({
          'id': '${DateTime.now().microsecondsSinceEpoch}_${day}_$i',
          'name': item['name'],
          'ar': item['ar'],
          'category': item['category'],
          'time': item['time'],
          'cost': item['cost'],
          'price': _defaultActivityPrice(item),
        });
      }
      result.add({'day': day + 1, 'activities': daily});
    }
    return result;
  }

  Future<void> _createTrip() async {
    if (_selectedArea == null || _interests.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _t(
              'Choose a destination and at least one interest.',
              'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â± Ã™Ë†Ã˜Â¬Ã™â€¡Ã˜Â© Ã™Ë†Ã˜Â§Ã™â€¡Ã˜ÂªÃ™â€¦Ã˜Â§Ã™â€¦Ã˜Â§Ã™â€¹ Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯Ã˜Â§Ã™â€¹ Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â£Ã™â€šÃ™â€ž.',
            ),
          ),
        ),
      );
      return;
    }

    final trip = <String, dynamic>{
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'area': _selectedArea,
      'duration': _duration,
      'budget': _budget,
      'interests': _interests.toList(),
      'createdAt': DateTime.now().toIso8601String(),
      'days': _generateItinerary(_selectedArea!),
    };

    setState(() => _savedTrips.insert(0, trip));
    await _persistTrips();
    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            _TripDetailsScreen(trip: trip, onChanged: _persistTrips),
      ),
    );

    if (mounted) setState(() {});
  }

  Future<void> _openTrip(Map<String, dynamic> trip) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            _TripDetailsScreen(trip: trip, onChanged: _persistTrips),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _deleteTrip(Map<String, dynamic> trip) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          _t('Delete trip?', 'Ã˜Â­Ã˜Â°Ã™Â Ã˜Â§Ã™â€žÃ˜Â±Ã˜Â­Ã™â€žÃ˜Â©Ã˜Å¸'),
        ),
        content: Text(
          _t(
            'This trip will be permanently deleted.',
            'Ã˜Â³Ã™Å Ã˜ÂªÃ™â€¦ Ã˜Â­Ã˜Â°Ã™Â Ã™â€¡Ã˜Â°Ã™â€¡ Ã˜Â§Ã™â€žÃ˜Â±Ã˜Â­Ã™â€žÃ˜Â© Ã™â€ Ã™â€¡Ã˜Â§Ã˜Â¦Ã™Å Ã˜Â§Ã™â€¹.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_t('Cancel', 'Ã˜Â¥Ã™â€žÃ˜ÂºÃ˜Â§Ã˜Â¡')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              _t('Delete', 'Ã˜Â­Ã˜Â°Ã™Â'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    setState(() => _savedTrips.removeWhere((t) => t['id'] == trip['id']));
    await _persistTrips();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.ivory,
    body: SafeArea(
      child: Column(
        children: [
          MainHeader(onProfileTap: widget.onProfileTap),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _t('Your Journey', 'Ã˜Â±Ã˜Â­Ã™â€žÃ˜ÂªÃ™Æ’'),
                          style: const TextStyle(
                            fontSize: 29,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryGreen,
                            fontFamily: 'Georgia',
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _t(
                            'Build your own Syrian adventure.',
                            'Ã˜Â®Ã˜Â·Ã˜Â· Ã™â€žÃ™â€¦Ã˜ÂºÃ˜Â§Ã™â€¦Ã˜Â±Ã˜ÂªÃ™Æ’ Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â§Ã˜ÂµÃ˜Â© Ã™ÂÃ™Å  Ã˜Â³Ã™Ë†Ã˜Â±Ã™Å Ã˜Â§.',
                          ),
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 22),
                        _hero(),
                        const SizedBox(height: 28),
                        _section(
                          _t(
                            'Create your trip',
                            'Ã˜Â£Ã™â€ Ã˜Â´Ã˜Â¦ Ã˜Â±Ã˜Â­Ã™â€žÃ˜ÂªÃ™Æ’',
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          _t(
                            'Choose the destination you want to explore.',
                            'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â± Ã˜Â§Ã™â€žÃ™Ë†Ã˜Â¬Ã™â€¡Ã˜Â© Ã˜Â§Ã™â€žÃ˜ÂªÃ™Å  Ã˜ÂªÃ˜Â±Ã™Å Ã˜Â¯ Ã˜Â§Ã˜Â³Ã˜ÂªÃ™Æ’Ã˜Â´Ã˜Â§Ã™ÂÃ™â€¡Ã˜Â§.',
                          ),
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _destinationGrid(),
                        const SizedBox(height: 25),
                        _section(
                          _t(
                            'Trip duration',
                            'Ã™â€¦Ã˜Â¯Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â±Ã˜Â­Ã™â€žÃ˜Â©',
                          ),
                        ),
                        const SizedBox(height: 12),
                        _choiceGroup(
                          [
                            '1 day',
                            '2Ã¢â‚¬â€œ3 days',
                            '4Ã¢â‚¬â€œ5 days',
                            '1 week',
                          ],
                          _duration,
                          (v) => setState(() => _duration = v),
                          _durationName,
                        ),
                        const SizedBox(height: 24),
                        _section(
                          _t(
                            'Your budget',
                            'Ã™â€¦Ã™Å Ã˜Â²Ã˜Â§Ã™â€ Ã™Å Ã˜ÂªÃ™Æ’',
                          ),
                        ),
                        const SizedBox(height: 12),
                        _choiceGroup(
                          ['Budget', 'Moderate', 'Luxury'],
                          _budget,
                          (v) => setState(() => _budget = v),
                          _budgetName,
                        ),
                        const SizedBox(height: 24),
                        _section(
                          _t(
                            'What interests you?',
                            'Ã™â€¦Ã˜Â§ Ã˜Â§Ã™â€žÃ˜Â°Ã™Å  Ã™Å Ã™â€¡Ã™â€¦Ã™Æ’Ã˜Å¸',
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _t(
                            'Select one or more interests.',
                            'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â± Ã˜Â§Ã™â€¡Ã˜ÂªÃ™â€¦Ã˜Â§Ã™â€¦Ã˜Â§Ã™â€¹ Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯Ã˜Â§Ã™â€¹ Ã˜Â£Ã™Ë† Ã˜Â£Ã™Æ’Ã˜Â«Ã˜Â±.',
                          ),
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _interestChips(),
                        const SizedBox(height: 28),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton.icon(
                            onPressed: _createTrip,
                            icon: const Icon(Icons.auto_awesome),
                            label: Text(
                              _t(
                                'Create My Itinerary',
                                'Ã˜Â£Ã™â€ Ã˜Â´Ã˜Â¦ Ã˜Â¨Ã˜Â±Ã™â€ Ã˜Â§Ã™â€¦Ã˜Â¬ Ã˜Â±Ã˜Â­Ã™â€žÃ˜ÂªÃ™Å ',
                              ),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryGreen,
                              foregroundColor: Colors.white,
                              elevation: 3,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 35),
                        _savedTripsSection(),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    ),
  );

  Widget _hero() => Container(
    width: double.infinity,
    height: 215,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: AppTheme.darkGreen.withValues(alpha: .15),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
      image: const DecorationImage(
        image: AssetImage('assets/images/damascus-courtyard-ai-concept.png'),
        fit: BoxFit.cover,
      ),
    ),
    child: Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            AppTheme.darkGreen.withValues(alpha: .94),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.gold,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              _t(
                'YOUR NEXT ADVENTURE',
                'Ã™â€¦Ã˜ÂºÃ˜Â§Ã™â€¦Ã˜Â±Ã˜ÂªÃ™Æ’ Ã˜Â§Ã™â€žÃ™â€šÃ˜Â§Ã˜Â¯Ã™â€¦Ã˜Â©',
              ),
              style: const TextStyle(
                color: AppTheme.darkGreen,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ),
          const SizedBox(height: 11),
          Text(
            _t(
              'Discover Syria, Your Way',
              'Ã˜Â§Ã™Æ’Ã˜ÂªÃ˜Â´Ã™Â Ã˜Â³Ã™Ë†Ã˜Â±Ã™Å Ã˜Â§ Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â·Ã˜Â±Ã™Å Ã™â€šÃ˜ÂªÃ™Æ’',
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _t(
              'Create a journey around what you love.',
              'Ã˜Â£Ã™â€ Ã˜Â´Ã˜Â¦ Ã˜Â±Ã˜Â­Ã™â€žÃ˜Â© Ã˜ÂªÃ™â€ Ã˜Â§Ã˜Â³Ã˜Â¨ Ã˜Â§Ã™â€¡Ã˜ÂªÃ™â€¦Ã˜Â§Ã™â€¦Ã˜Â§Ã˜ÂªÃ™Æ’.',
            ),
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    ),
  );

  Widget _section(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: AppTheme.textDark,
    ),
  );

  Widget _destinationGrid() => GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemCount: _destinations.length,
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.18,
    ),
    itemBuilder: (_, i) {
      final d = _destinations[i];
      final selected = _selectedArea == d.name;

      return GestureDetector(
        onTap: () => setState(() => _selectedArea = d.name),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: selected ? AppTheme.gold : AppTheme.border,
              width: selected ? 2.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .05),
                blurRadius: 9,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _destinationImage(d.name, d.icon),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: .03),
                        Colors.black.withValues(alpha: .76),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppTheme.gold
                          : Colors.black.withValues(alpha: .4),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white70),
                    ),
                    child: Icon(
                      selected ? Icons.check : Icons.add,
                      size: 16,
                      color: selected ? AppTheme.darkGreen : Colors.white,
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 13,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(d.icon, color: AppTheme.gold, size: 20),
                      const SizedBox(height: 6),
                      Text(
                        _isArabic ? d.ar : d.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _t(
                          'Explore destination',
                          'Ã˜Â§Ã˜Â³Ã˜ÂªÃ™Æ’Ã˜Â´Ã™Â Ã˜Â§Ã™â€žÃ™Ë†Ã˜Â¬Ã™â€¡Ã˜Â©',
                        ),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  const Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: SizedBox(
                      height: 4,
                      child: ColoredBox(color: AppTheme.gold),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _choiceGroup(
    List<String> values,
    String selected,
    ValueChanged<String> onSelected,
    String Function(String) label,
  ) => Wrap(
    spacing: 9,
    runSpacing: 9,
    children: values.map((v) {
      final active = selected == v;
      return ChoiceChip(
        label: Text(label(v)),
        selected: active,
        onSelected: (_) => onSelected(v),
        selectedColor: AppTheme.primaryGreen,
        backgroundColor: Colors.white,
        side: BorderSide(
          color: active ? AppTheme.primaryGreen : AppTheme.border,
        ),
        labelStyle: TextStyle(
          color: active ? Colors.white : AppTheme.textDark,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      );
    }).toList(),
  );

  Widget _interestChips() => Wrap(
    spacing: 9,
    runSpacing: 9,
    children: _interestNames.map((v) {
      final selected = _interests.contains(v);
      return FilterChip(
        avatar: Icon(
          _interestIcon(v),
          size: 17,
          color: selected ? Colors.white : AppTheme.primaryGreen,
        ),
        label: Text(_interestName(v)),
        selected: selected,
        onSelected: (yes) => setState(() {
          yes ? _interests.add(v) : _interests.remove(v);
        }),
        selectedColor: AppTheme.primaryGreen,
        backgroundColor: Colors.white,
        side: BorderSide(
          color: selected ? AppTheme.primaryGreen : AppTheme.border,
        ),
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppTheme.textDark,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      );
    }).toList(),
  );

  IconData _interestIcon(String v) => switch (v) {
    'History' => Icons.history_edu,
    'Architecture' => Icons.account_balance,
    'Nature' => Icons.nature,
    'Food' => Icons.restaurant,
    'Culture' => Icons.theater_comedy,
    _ => Icons.hiking,
  };

  Widget _savedTripsSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: _section(
              _t(
                'Your saved trips',
                'Ã˜Â±Ã˜Â­Ã™â€žÃ˜Â§Ã˜ÂªÃ™Æ’ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™ÂÃ™Ë†Ã˜Â¸Ã˜Â©',
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.surfaceOlive,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${_savedTrips.length}',
              style: const TextStyle(
                color: AppTheme.primaryGreen,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      if (_savedTrips.isEmpty)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            children: [
              Icon(
                Icons.luggage_outlined,
                size: 42,
                color: AppTheme.primaryGreen.withValues(alpha: .6),
              ),
              const SizedBox(height: 11),
              Text(
                _t(
                  'No trips saved yet',
                  'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã˜Â±Ã˜Â­Ã™â€žÃ˜Â§Ã˜Âª Ã™â€¦Ã˜Â­Ã™ÂÃ™Ë†Ã˜Â¸Ã˜Â©',
                ),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _t(
                  'Your created trips will appear here.',
                  'Ã˜Â³Ã˜ÂªÃ˜Â¸Ã™â€¡Ã˜Â± Ã˜Â±Ã˜Â­Ã™â€žÃ˜Â§Ã˜ÂªÃ™Æ’ Ã˜Â§Ã™â€žÃ˜ÂªÃ™Å  Ã˜ÂªÃ™â€ Ã˜Â´Ã˜Â¦Ã™â€¡Ã˜Â§ Ã™â€¡Ã™â€ Ã˜Â§.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
              ),
            ],
          ),
        )
      else
        ..._savedTrips.map(_savedTripCard),
    ],
  );

  Widget _savedTripCard(Map<String, dynamic> trip) {
    final area = trip['area'] as String;
    final duration = trip['duration'] as String;
    final destination = _destinations.firstWhere((x) => x.name == area);

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: () => _openTrip(trip),
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: _destinationImage(area, destination.icon),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _destinationName(area),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_outlined,
                          size: 14,
                          color: AppTheme.primaryGreen,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _durationName(duration),
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      _t(
                        'View itinerary',
                        'Ã˜Â¹Ã˜Â±Ã˜Â¶ Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â±Ã™â€ Ã˜Â§Ã™â€¦Ã˜Â¬',
                      ),
                      style: const TextStyle(
                        color: AppTheme.primaryGreen,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'delete') _deleteTrip(trip);
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      _t(
                        'Delete trip',
                        'Ã˜Â­Ã˜Â°Ã™Â Ã˜Â§Ã™â€žÃ˜Â±Ã˜Â­Ã™â€žÃ˜Â©',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> trip;
  final Future<void> Function() onChanged;

  const _TripDetailsScreen({required this.trip, required this.onChanged});

  @override
  State<_TripDetailsScreen> createState() => _TripDetailsScreenState();
}

class _TripDetailsScreenState extends State<_TripDetailsScreen> {
  late Future<Map<String, List<Map<String, dynamic>>>> _recommendationsFuture;

  @override
  void initState() {
    super.initState();
    _recommendationsFuture = _loadRecommendations();
  }

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';
  String _t(String en, String ar) => _isArabic ? ar : en;
  List<dynamic> get _days => widget.trip['days'] as List<dynamic>;

  String _areaName(String area) {
    final d = _destinations.firstWhere((x) => x.name == area);
    return _isArabic ? d.ar : d.name;
  }

  String _durationName(String value) => switch (value) {
    '1 day' => _t('1 day', 'Ã™Å Ã™Ë†Ã™â€¦ Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯'),
    '2Ã¢â‚¬â€œ3 days' => _t(
      '2Ã¢â‚¬â€œ3 days',
      'Ã™Å Ã™Ë†Ã™â€¦Ã˜Â§Ã™â€  Ã˜Â¥Ã™â€žÃ™â€° 3 Ã˜Â£Ã™Å Ã˜Â§Ã™â€¦',
    ),
    '4Ã¢â‚¬â€œ5 days' => _t(
      '4Ã¢â‚¬â€œ5 days',
      '4 Ã˜Â¥Ã™â€žÃ™â€° 5 Ã˜Â£Ã™Å Ã˜Â§Ã™â€¦',
    ),
    _ => _t('1 week', 'Ã˜Â£Ã˜Â³Ã˜Â¨Ã™Ë†Ã˜Â¹ Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯'),
  };

  String _budgetName(String value) => switch (value) {
    'Budget' => _t('Budget', 'Ã˜Â§Ã™â€šÃ˜ÂªÃ˜ÂµÃ˜Â§Ã˜Â¯Ã™Å '),
    'Luxury' => _t('Luxury', 'Ã™ÂÃ˜Â§Ã˜Â®Ã˜Â±'),
    _ => _t('Moderate', 'Ã™â€¦Ã˜ÂªÃ™Ë†Ã˜Â³Ã˜Â·'),
  };

  String _interestName(String value) {
    const ar = {
      'History': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®',
      'Architecture': 'Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã˜Â§Ã˜Â±Ã˜Â©',
      'Nature': 'Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â¨Ã™Å Ã˜Â¹Ã˜Â©',
      'Food': 'Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â¹Ã˜Â§Ã™â€¦',
      'Culture': 'Ã˜Â§Ã™â€žÃ˜Â«Ã™â€šÃ˜Â§Ã™ÂÃ˜Â©',
      'Adventure': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂºÃ˜Â§Ã™â€¦Ã˜Â±Ã˜Â©',
    };
    return _isArabic ? (ar[value] ?? value) : value;
  }

  Future<void> _save() => widget.onChanged();

  Future<void> _editActivity(Map<String, dynamic> activity) async {
    final nameController = TextEditingController(
      text: activity['name']?.toString() ?? '',
    );
    final priceController = TextEditingController(
      text: _activityPrice(activity).toStringAsFixed(2),
    );

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          _t(
            'Edit activity',
            'Ã˜ÂªÃ˜Â¹Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™â€ Ã˜Â´Ã˜Â§Ã˜Â·',
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: _t(
                  'Activity name',
                  'Ã˜Â§Ã˜Â³Ã™â€¦ Ã˜Â§Ã™â€žÃ™â€ Ã˜Â´Ã˜Â§Ã˜Â·',
                ),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: priceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Estimated price per person (USD)',
                prefixText: '\$ ',
                helperText: 'Enter 0 for a free activity.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_t('Cancel', 'Ã˜Â¥Ã™â€žÃ˜ÂºÃ˜Â§Ã˜Â¡')),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              final price = double.tryParse(priceController.text.trim());

              if (name.isEmpty ||
                  price == null ||
                  !price.isFinite ||
                  price < 0) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('Enter a valid name and non-negative price.'),
                  ),
                );
                return;
              }

              Navigator.pop(ctx, {'name': name, 'price': price});
            },
            child: Text(_t('Save', 'Ã˜Â­Ã™ÂÃ˜Â¸')),
          ),
        ],
      ),
    );

    nameController.dispose();
    priceController.dispose();

    if (result == null) return;

    setState(() {
      activity['name'] = result['name'];
      activity['ar'] = result['name'];
      activity['price'] = result['price'];
    });

    await _save();
  }

  Future<void> _removeActivity(List<dynamic> list, int index) async {
    setState(() => list.removeAt(index));
    await _save();
  }

  Future<void> _addActivity(List<dynamic> list) async {
    final nameController = TextEditingController();
    final priceController = TextEditingController(text: '10.00');

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          _t('Add activity', 'Ã˜Â¥Ã˜Â¶Ã˜Â§Ã™ÂÃ˜Â© Ã™â€ Ã˜Â´Ã˜Â§Ã˜Â·'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: _t(
                  'Activity name',
                  'Ã˜Â§Ã˜Â³Ã™â€¦ Ã˜Â§Ã™â€žÃ™â€ Ã˜Â´Ã˜Â§Ã˜Â·',
                ),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: priceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Estimated price per person (USD)',
                prefixText: '\$ ',
                helperText: 'Enter 0 for a free activity.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_t('Cancel', 'Ã˜Â¥Ã™â€žÃ˜ÂºÃ˜Â§Ã˜Â¡')),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              final price = double.tryParse(priceController.text.trim());

              if (name.isEmpty ||
                  price == null ||
                  !price.isFinite ||
                  price < 0) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('Enter a valid name and non-negative price.'),
                  ),
                );
                return;
              }

              Navigator.pop(ctx, {'name': name, 'price': price});
            },
            child: Text(_t('Add', 'Ã˜Â¥Ã˜Â¶Ã˜Â§Ã™ÂÃ˜Â©')),
          ),
        ],
      ),
    );

    nameController.dispose();
    priceController.dispose();

    if (result == null) return;

    setState(() {
      list.add({
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'name': result['name'],
        'ar': result['name'],
        'category': 'Culture',
        'time': '--:--',
        'cost': 'Moderate',
        'price': result['price'],
      });
    });

    await _save();
  }

  void _reorderActivities(List<dynamic> list, int oldIndex, int newIndex) {
    setState(() {
      final item = list.removeAt(oldIndex);
      list.insert(newIndex, item);
    });
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final area = widget.trip['area'] as String;

    return Scaffold(
      backgroundColor: AppTheme.ivory,
      appBar: AppBar(
        backgroundColor: AppTheme.ivory,
        foregroundColor: AppTheme.primaryGreen,
        elevation: 0,
        title: Text(
          _t(
            'Your itinerary',
            'Ã˜Â¨Ã˜Â±Ã™â€ Ã˜Â§Ã™â€¦Ã˜Â¬ Ã˜Â±Ã˜Â­Ã™â€žÃ˜ÂªÃ™Æ’',
          ),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _banner(area),
            const SizedBox(height: 22),
            _summary(),
            const SizedBox(height: 26),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _t(
                      'Daily schedule',
                      'Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â±Ã™â€ Ã˜Â§Ã™â€¦Ã˜Â¬ Ã˜Â§Ã™â€žÃ™Å Ã™Ë†Ã™â€¦Ã™Å ',
                    ),
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                ),
                const Icon(Icons.edit_note, color: AppTheme.primaryGreen),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              _t(
                'Edit activities or drag them to change their order.',
                'Ã˜Â¹Ã˜Â¯Ã™â€˜Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â£Ã™â€ Ã˜Â´Ã˜Â·Ã˜Â© Ã˜Â£Ã™Ë† Ã˜Â§Ã˜Â³Ã˜Â­Ã˜Â¨Ã™â€¡Ã˜Â§ Ã™â€žÃ˜ÂªÃ˜ÂºÃ™Å Ã™Å Ã˜Â± Ã˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨Ã™â€¡Ã˜Â§.',
              ),
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 18),
            ..._days.map(
              (day) => _dayCard(
                day['day'] as int,
                day['activities'] as List<dynamic>,
              ),
            ),
            const SizedBox(height: 18),
            _recommendationsSection(area),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed:
                    widget.trip['hotelBookingId'] != null &&
                        widget.trip['restaurantBookingId'] != null
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => _TripPassScreen(trip: widget.trip),
                          ),
                        );
                      }
                    : null,
                icon: Icon(
                  widget.trip['hotelBookingId'] != null &&
                          widget.trip['restaurantBookingId'] != null
                      ? Icons.qr_code_2
                      : Icons.lock_outline,
                ),
                label: Text(
                  widget.trip['hotelBookingId'] != null &&
                          widget.trip['restaurantBookingId'] != null
                      ? _t(
                          'View Trip Pass',
                          'Ã˜Â¹Ã˜Â±Ã˜Â¶ Ã˜Â¨Ã˜Â·Ã˜Â§Ã™â€šÃ˜Â© Ã˜Â§Ã™â€žÃ˜Â±Ã˜Â­Ã™â€žÃ˜Â©',
                        )
                      : _t(
                          'Complete hotel and restaurant bookings to unlock',
                          'Ã˜Â£Ã™Æ’Ã™â€¦Ã™â€ž Ã˜Â­Ã˜Â¬Ã˜Â² Ã˜Â§Ã™â€žÃ™ÂÃ™â€ Ã˜Â¯Ã™â€š Ã™Ë†Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â·Ã˜Â¹Ã™â€¦ Ã™â€žÃ™ÂÃ˜ÂªÃ˜Â­ Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â·Ã˜Â§Ã™â€šÃ˜Â©',
                        ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<Map<String, List<Map<String, dynamic>>>> _loadRecommendations() async {
    final results = await Future.wait([
      HotelApiService.fetchHotels(),
      HotelApiService.fetchRestaurants(),
    ]);
    return {'hotels': results[0], 'restaurants': results[1]};
  }

  String _localized(dynamic value) {
    if (value is Map) {
      return (value[_isArabic ? 'ar' : 'en'] ??
              value['en'] ??
              value['ar'] ??
              '')
          .toString();
    }
    return value?.toString() ?? '';
  }

  Widget _recommendationsSection(String area) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _t(
            'Stay & Dine',
            'Ã˜Â§Ã™â€žÃ˜Â¥Ã™â€šÃ˜Â§Ã™â€¦Ã˜Â© Ã™Ë†Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â·Ã˜Â§Ã˜Â¹Ã™â€¦',
          ),
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryGreen,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          _t(
            'Hotels and restaurants from Kazdura for this destination.',
            'Ã˜Â§Ã™â€žÃ™ÂÃ™â€ Ã˜Â§Ã˜Â¯Ã™â€š Ã™Ë†Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â·Ã˜Â§Ã˜Â¹Ã™â€¦ Ã™â€¦Ã™â€  Ã™Æ’Ã˜Â²Ã˜Â¯Ã™Ë†Ã˜Â±Ã˜Â© Ã™â€žÃ™â€¡Ã˜Â°Ã™â€¡ Ã˜Â§Ã™â€žÃ™Ë†Ã˜Â¬Ã™â€¡Ã˜Â©.',
          ),
          style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 14),
        FutureBuilder<Map<String, List<Map<String, dynamic>>>>(
          future: _recommendationsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(22),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            if (snapshot.hasError) {
              return _recommendationMessage(
                _t(
                  'Could not load Kazdura listings. Check your connection and sign in again if needed.',
                  'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã™â€šÃ™Ë†Ã˜Â§Ã˜Â¦Ã™â€¦ Ã™Æ’Ã˜Â²Ã˜Â¯Ã™Ë†Ã˜Â±Ã˜Â©. Ã˜ÂªÃ˜Â­Ã™â€šÃ™â€š Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ˜Â§Ã˜ÂªÃ˜ÂµÃ˜Â§Ã™â€ž Ã™Ë†Ã˜Â³Ã˜Â¬Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã™â€¦Ã˜Â¬Ã˜Â¯Ã˜Â¯Ã˜Â§Ã™â€¹ Ã˜Â¹Ã™â€ Ã˜Â¯ Ã˜Â§Ã™â€žÃ˜Â­Ã˜Â§Ã˜Â¬Ã˜Â©.',
                ),
              );
            }

            final data = snapshot.data ?? {};
            final hotels = data['hotels'] ?? [];
            final restaurants = data['restaurants'] ?? [];

            bool belongsToDestination(Map<String, dynamic> item) {
              final values = [
                item['City'],
                item['city'],
                item['Area'],
                item['area'],
                item['address'],
                item['location'],
              ].map(_localized).join(' ').toLowerCase();
              return values.contains(area.toLowerCase());
            }

            final matchingHotels = hotels.where(belongsToDestination).toList();
            final matchingRestaurants = restaurants
                .where(belongsToDestination)
                .toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _recommendationGroup(
                  title: _t('Hotels', 'Ã˜Â§Ã™â€žÃ™ÂÃ™â€ Ã˜Â§Ã˜Â¯Ã™â€š'),
                  icon: Icons.hotel_outlined,
                  items: matchingHotels,
                  emptyText: _t(
                    'No listed hotels matched this destination.',
                    'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã™ÂÃ™â€ Ã˜Â§Ã˜Â¯Ã™â€š Ã™â€¦Ã˜Â¯Ã˜Â±Ã˜Â¬Ã˜Â© Ã™â€žÃ™â€¡Ã˜Â°Ã™â€¡ Ã˜Â§Ã™â€žÃ™Ë†Ã˜Â¬Ã™â€¡Ã˜Â©.',
                  ),
                  isHotel: true,
                ),
                const SizedBox(height: 14),
                _recommendationGroup(
                  title: _t('Restaurants', 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â·Ã˜Â§Ã˜Â¹Ã™â€¦'),
                  icon: Icons.restaurant_outlined,
                  items: matchingRestaurants,
                  emptyText: _t(
                    'No listed restaurants matched this destination.',
                    'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã™â€¦Ã˜Â·Ã˜Â§Ã˜Â¹Ã™â€¦ Ã™â€¦Ã˜Â¯Ã˜Â±Ã˜Â¬Ã˜Â© Ã™â€žÃ™â€¡Ã˜Â°Ã™â€¡ Ã˜Â§Ã™â€žÃ™Ë†Ã˜Â¬Ã™â€¡Ã˜Â©.',
                  ),
                  isHotel: false,
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _recommendationMessage(String message) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppTheme.border),
    ),
    child: Text(message, style: const TextStyle(color: AppTheme.textMuted)),
  );

  Widget _recommendationGroup({
    required String title,
    required IconData icon,
    required List<Map<String, dynamic>> items,
    required String emptyText,
    required bool isHotel,
  }) {
    String getImageUrl(Map<String, dynamic> item) {
      final images = item['images'];

      if (images is List && images.isNotEmpty) {
        final first = images.first;
        if (first is Map) {
          return (first['url'] ?? first['image_url'] ?? first['path'] ?? '')
              .toString();
        }
        return first.toString();
      }

      if (images is String && images.isNotEmpty) {
        return images;
      }

      return (item['image_url'] ?? item['imageUrl'] ?? item['image'] ?? '')
          .toString();
    }

    int getId(Map<String, dynamic> item) {
      final value =
          item['id'] ?? (isHotel ? item['hotel_id'] : item['restaurant_id']);

      if (value is int) return value;
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    double getDouble(dynamic value) {
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '') ?? 0.0;
    }

    Future<void> openListing(Map<String, dynamic> item) async {
      final id = getId(item);

      if (id <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t(
                'This listing cannot be opened because its ID is missing.',
                'Ã™â€žÃ˜Â§ Ã™Å Ã™â€¦Ã™Æ’Ã™â€  Ã™ÂÃ˜ÂªÃ˜Â­ Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€ Ã˜ÂµÃ˜Â± Ã™â€žÃ˜Â£Ã™â€  Ã˜Â±Ã™â€šÃ™â€¦Ã™â€¡ Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜ÂªÃ™Ë†Ã™ÂÃ˜Â±.',
              ),
            ),
          ),
        );
        return;
      }

      final name = _localized(item['name']);
      final description = _localized(item['description']);
      final address = _localized(item['address']);
      final imageUrl = getImageUrl(item);
      final rating = item['rating']?.toString() ?? '0';

      String? bookingId;

      if (isHotel) {
        bookingId = await Navigator.push<String>(
          context,
          MaterialPageRoute(
            builder: (_) => HotelDetailsScreen(
              hotelId: id,
              hotelName: name,
              description: description,
              rating: rating,
              imageUrl: imageUrl.isEmpty ? null : imageUrl,
            ),
          ),
        );
      } else {
        final cuisine = _localized(
          item['cuisine'] ?? item['category'] ?? item['cuisine_type'],
        );

        final openingHours = _localized(
          item['opening_hours'] ?? item['openingHours'],
        );

        bookingId = await Navigator.push<String>(
          context,
          MaterialPageRoute(
            builder: (_) => RestaurantDetailsScreen(
              restaurantId: id,
              name: name,
              description: description,
              address: address,
              imageUrl: imageUrl,
              rating: getDouble(item['rating']),
              averagePrice: getDouble(
                item['average_price'] ?? item['averagePrice'],
              ),
              openingHours: openingHours,
              cuisine: cuisine.isEmpty
                  ? _t('Not specified', 'Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜Â­Ã˜Â¯Ã˜Â¯')
                  : cuisine,
            ),
          ),
        );
      }

      if (!mounted) return;

      if (bookingId != null && bookingId.trim().isNotEmpty) {
        widget.trip[isHotel ? 'hotelBookingId' : 'restaurantBookingId'] =
            bookingId;

        await widget.onChanged();

        if (mounted) {
          setState(() {});
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: AppTheme.primaryGreen),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        if (items.isEmpty)
          _recommendationMessage(emptyText)
        else
          ...items.take(5).map((item) {
            final name = _localized(item['name']);
            final description = _localized(
              item['description'] ?? item['address'],
            );
            final rating = item['rating'];
            final price = item['average_price'] ?? item['averagePrice'];
            final imageUrl = getImageUrl(item);

            return Container(
              margin: const EdgeInsets.only(bottom: 9),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.border),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => openListing(item),
                  child: Padding(
                    padding: const EdgeInsets.all(11),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: imageUrl.isEmpty
                              ? Container(
                                  width: 68,
                                  height: 68,
                                  color: AppTheme.surfaceOlive,
                                  child: Icon(
                                    isHotel ? Icons.hotel : Icons.restaurant,
                                    color: AppTheme.primaryGreen,
                                  ),
                                )
                              : Image.network(
                                  imageUrl,
                                  width: 68,
                                  height: 68,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    width: 68,
                                    height: 68,
                                    color: AppTheme.surfaceOlive,
                                    child: Icon(
                                      isHotel ? Icons.hotel : Icons.restaurant,
                                      color: AppTheme.primaryGreen,
                                    ),
                                  ),
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name.isEmpty
                                    ? _t(
                                        'Unnamed listing',
                                        'Ã˜Â¹Ã™â€ Ã˜ÂµÃ˜Â± Ã˜Â¨Ã™â€žÃ˜Â§ Ã˜Â§Ã˜Â³Ã™â€¦',
                                      )
                                    : name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textDark,
                                ),
                              ),
                              if (description.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 5),
                              Wrap(
                                spacing: 12,
                                children: [
                                  if (rating != null)
                                    Text(
                                      'Ã¢Ëœâ€¦ ${rating.toString()}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  if (!isHotel && price != null)
                                    Text(
                                      '${_t('Average', 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ™Ë†Ã˜Â³Ã˜Â·')}: $price',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.primaryGreen,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Icon(
                          Icons.arrow_forward_ios,
                          size: 15,
                          color: AppTheme.primaryGreen,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _banner(String area) {
    final destination = _destinations.firstWhere((x) => x.name == area);

    return Container(
      height: 195,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppTheme.darkGreen.withValues(alpha: .15),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _destinationImage(area, destination.icon),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppTheme.darkGreen.withValues(alpha: .94),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 19,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.explore_outlined,
                    color: AppTheme.gold,
                    size: 27,
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _areaName(area),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _t(
                      'Your personal Syrian adventure',
                      'Ã™â€¦Ã˜ÂºÃ˜Â§Ã™â€¦Ã˜Â±Ã˜ÂªÃ™Æ’ Ã˜Â§Ã™â€žÃ˜Â³Ã™Ë†Ã˜Â±Ã™Å Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â§Ã˜ÂµÃ˜Â©',
                    ),
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summary() {
    final interests = (widget.trip['interests'] as List? ?? []).cast<String>();

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          _summaryRow(
            Icons.calendar_month,
            _t('Duration', 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¯Ã˜Â©'),
            _durationName(
              widget.trip['duration'] as String? ?? '2Ã¢â‚¬â€œ3 days',
            ),
          ),
          const Divider(height: 22),
          _summaryRow(
            Icons.account_balance_wallet_outlined,
            _t('Budget', 'Ã˜Â§Ã™â€žÃ™â€¦Ã™Å Ã˜Â²Ã˜Â§Ã™â€ Ã™Å Ã˜Â©'),
            _budgetName(widget.trip['budget'] as String? ?? 'Moderate'),
          ),
          const Divider(height: 22),
          _summaryRow(
            Icons.favorite_border,
            _t('Interests', 'Ã˜Â§Ã™â€žÃ˜Â§Ã™â€¡Ã˜ÂªÃ™â€¦Ã˜Â§Ã™â€¦Ã˜Â§Ã˜Âª'),
            interests.map(_interestName).join('Ã˜Å’ '),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(IconData icon, String label, String value) => Row(
    children: [
      Icon(icon, color: AppTheme.primaryGreen, size: 20),
      const SizedBox(width: 11),
      Text(
        label,
        style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
      ),
      const Spacer(),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: const TextStyle(
            color: AppTheme.textDark,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    ],
  );

  Widget _dayCard(int day, List<dynamic> activities) => Container(
    margin: const EdgeInsets.only(bottom: 17),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: AppTheme.border),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .025),
          blurRadius: 7,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
          decoration: const BoxDecoration(
            color: AppTheme.surfaceOlive,
            borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
          ),
          child: Row(
            children: [
              Container(
                width: 35,
                height: 35,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppTheme.primaryGreen,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$day',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Text(
                _t('Day $day', 'Ã˜Â§Ã™â€žÃ™Å Ã™Ë†Ã™â€¦ $day'),
                style: const TextStyle(
                  color: AppTheme.primaryGreen,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                '${activities.length} ${_t('activities', 'Ã˜Â£Ã™â€ Ã˜Â´Ã˜Â·Ã˜Â©')}',
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        if (activities.isEmpty)
          Padding(
            padding: const EdgeInsets.all(18),
            child: Text(
              _t(
                'No activities yet. Add one below.',
                'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã˜Â£Ã™â€ Ã˜Â´Ã˜Â·Ã˜Â©. Ã˜Â£Ã˜Â¶Ã™Â Ã™â€ Ã˜Â´Ã˜Â§Ã˜Â·Ã˜Â§Ã™â€¹ Ã˜Â£Ã˜Â¯Ã™â€ Ã˜Â§Ã™â€¡.',
              ),
              style: const TextStyle(color: AppTheme.textMuted),
            ),
          )
        else
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: activities.length,
            onReorderItem: (oldIndex, newIndex) =>
                _reorderActivities(activities, oldIndex, newIndex),
            itemBuilder: (context, index) {
              final activity = activities[index] as Map<String, dynamic>;
              return _activityTile(
                activity,
                activities,
                index,
                key: ValueKey(activity['id'] ?? '${day}_$index'),
              );
            },
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 5, 14, 14),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _addActivity(activities),
              icon: const Icon(Icons.add, size: 18),
              label: Text(
                _t('Add activity', 'Ã˜Â¥Ã˜Â¶Ã˜Â§Ã™ÂÃ˜Â© Ã™â€ Ã˜Â´Ã˜Â§Ã˜Â·'),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryGreen,
                side: const BorderSide(color: AppTheme.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _activityTile(
    Map<String, dynamic> activity,
    List<dynamic> activities,
    int index, {
    required Key key,
  }) => Container(
    key: key,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppTheme.border)),
    ),
    child: Row(
      children: [
        ReorderableDragStartListener(
          index: index,
          child: const Padding(
            padding: EdgeInsets.all(6),
            child: Icon(
              Icons.drag_indicator,
              color: AppTheme.labelSecondary,
              size: 21,
            ),
          ),
        ),
        _activityThumbnail(
          widget.trip['area']?.toString() ?? '',
          activity,
          size: 58,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isArabic
                    ? (activity['ar'] ?? activity['name']).toString()
                    : (activity['name'] ?? '').toString(),
                style: const TextStyle(
                  color: AppTheme.textDark,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 9,
                runSpacing: 4,
                children: [
                  _activityMeta(
                    Icons.access_time,
                    activity['time']?.toString() ?? '--:--',
                  ),
                  _activityMeta(
                    _categoryIcon(activity['category']?.toString()),
                    _isArabic
                        ? _categoryArabic(activity['category']?.toString())
                        : activity['category']?.toString() ?? 'Culture',
                  ),
                  _activityMeta(
                    Icons.payments_outlined,
                    'Est. USD ${_activityPrice(activity).toStringAsFixed(2)}',
                  ),
                ],
              ),
            ],
          ),
        ),
        PopupMenuButton<String>(
          onSelected: (v) {
            if (v == 'edit') {
              _editActivity(activity);
            } else if (v == 'delete') {
              _removeActivity(activities, index);
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'edit',
              child: Text(_t('Edit', 'Ã˜ÂªÃ˜Â¹Ã˜Â¯Ã™Å Ã™â€ž')),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Text(_t('Remove', 'Ã˜Â­Ã˜Â°Ã™Â')),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _activityMeta(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 12, color: AppTheme.textMuted),
      const SizedBox(width: 4),
      Text(
        text,
        style: const TextStyle(color: AppTheme.textMuted, fontSize: 10),
      ),
    ],
  );
}

class _TripPassScreen extends StatefulWidget {
  final Map<String, dynamic> trip;

  const _TripPassScreen({required this.trip});

  @override
  State<_TripPassScreen> createState() => _TripPassScreenState();
}

class _TripPassScreenState extends State<_TripPassScreen> {
  late Future<Map<String, dynamic>> _bookingsFuture;

  @override
  void initState() {
    super.initState();
    _bookingsFuture = _loadBookings();
  }

  Future<Map<String, dynamic>> _loadBookings() async {
    List<Map<String, dynamic>> hotels = [];
    List<Map<String, dynamic>> restaurants = [];
    String? hotelError;
    String? restaurantError;

    try {
      hotels = await HotelApiService.fetchMyHotelBookings();
    } catch (e) {
      hotelError = e.toString();
    }

    try {
      restaurants = await HotelApiService.fetchMyRestaurantBookings();
    } catch (e) {
      restaurantError = e.toString();
    }

    return {
      'hotels': hotels,
      'restaurants': restaurants,
      'hotelError': hotelError,
      'restaurantError': restaurantError,
    };
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _paymentStatus(Map<String, dynamic> booking) {
    final payment = booking['payment'] is Map
        ? Map<String, dynamic>.from(booking['payment'])
        : <String, dynamic>{};

    return (payment['status'] ?? booking['payment_status'] ?? 'Unknown')
        .toString()
        .toLowerCase();
  }

  bool _isPaid(Map<String, dynamic> booking) {
    return const {
      'success',
      'succeeded',
      'paid',
    }.contains(_paymentStatus(booking));
  }

  bool _isCancelled(Map<String, dynamic> booking) {
    final status = booking['status']?.toString().toLowerCase() ?? '';
    return status == 'cancelled' ||
        status == 'canceled' ||
        status == 'rejected';
  }

  String _currency(Map<String, dynamic> booking) {
    return booking['currency']?.toString() ?? 'USD';
  }

  String _money(double value, String currency) {
    return '$currency ${value.toStringAsFixed(2)}';
  }

  String _tripReference() {
    return 'KAZ-${widget.trip['id'] ?? 'UNKNOWN'}';
  }

  List<dynamic> get _days => widget.trip['days'] as List<dynamic>? ?? [];

  Map<String, dynamic> _qrPayload(
    List<Map<String, dynamic>> hotels,
    List<Map<String, dynamic>> restaurants,
    Map<String, double> confirmedTotalsByCurrency,
  ) {
    final itinerary = _days.map((day) {
      final activities = day['activities'] as List<dynamic>? ?? [];

      return {
        'd': day['day'],
        'a': activities
            .map(
              (activity) => [
                activity['name'],
                activity['time'],
                _activityPrice(activity),
              ],
            )
            .toList(),
      };
    }).toList();

    final hotelReferences = hotels
        .where((booking) => !_isCancelled(booking))
        .map(
          (booking) => {
            'r': booking['booking_reference'] ?? 'H-${booking['id'] ?? '-'}',
            's': booking['status'] ?? '?',
            'p': _paymentStatus(booking),
          },
        )
        .toList();

    final restaurantReferences = restaurants
        .where((booking) => !_isCancelled(booking))
        .map(
          (booking) => {
            'r': booking['booking_reference'] ?? 'R-${booking['id'] ?? '-'}',
            's': booking['status'] ?? '?',
          },
        )
        .toList();

    return {
      't': 'KAZDURA_TRIP_PASS',
      'r': _tripReference(),
      'd': widget.trip['area'],
      'u': widget.trip['duration'],
      'i': itinerary,
      'h': hotelReferences,
      'rsv': restaurantReferences,
      'paid': confirmedTotalsByCurrency,
    };
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 20),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryGreen),
          const SizedBox(width: 9),
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryGreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bookingCard({
    required String name,
    required String reference,
    required String date,
    required String status,
    required String paymentStatus,
    required String price,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.primaryGreen),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text('Reference: $reference'),
          if (date.isNotEmpty) Text('Date: $date'),
          Text('Booking status: $status'),
          Text('Payment: $paymentStatus'),
          const SizedBox(height: 5),
          Text(
            price,
            style: const TextStyle(
              color: AppTheme.primaryGreen,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic>? _findBookingById(
    List<Map<String, dynamic>> bookings,
    String bookingId,
  ) {
    for (final booking in bookings) {
      if (booking['id']?.toString() == bookingId) {
        return booking;
      }
    }

    return null;
  }

  Widget _lockedPass(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.lock_outline,
              size: 65,
              color: AppTheme.primaryGreen,
            ),
            const SizedBox(height: 18),
            const Text(
              'Trip Pass Locked',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryGreen,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                color: AppTheme.textDark,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPass(Map<String, dynamic> data) {
    final allHotels = (data['hotels'] as List<Map<String, dynamic>>?) ?? [];
    final allRestaurants =
        (data['restaurants'] as List<Map<String, dynamic>>?) ?? [];

    final hotelBookingId = widget.trip['hotelBookingId']?.toString() ?? '';
    final restaurantBookingId =
        widget.trip['restaurantBookingId']?.toString() ?? '';

    if (hotelBookingId.isEmpty || restaurantBookingId.isEmpty) {
      return _lockedPass('This itinerary does not have both linked bookings.');
    }

    if (data['hotelError'] != null || data['restaurantError'] != null) {
      return _lockedPass(
        'Bookings could not be verified. Check your connection and try again.',
      );
    }

    final hotelBooking = _findBookingById(allHotels, hotelBookingId);

    final restaurantBooking = _findBookingById(
      allRestaurants,
      restaurantBookingId,
    );

    if (hotelBooking == null || restaurantBooking == null) {
      return _lockedPass(
        'One or both bookings could not be found in your account. The Trip Pass cannot be issued.',
      );
    }

    if (!_isPaid(hotelBooking)) {
      return _lockedPass(
        'The linked hotel booking does not have a verified successful payment.',
      );
    }

    if (_isCancelled(hotelBooking) || _isCancelled(restaurantBooking)) {
      return _lockedPass(
        'A linked booking has been cancelled or rejected. The Trip Pass is unavailable.',
      );
    }

    // Only the two bookings linked to this itinerary enter the pass.
    final hotels = <Map<String, dynamic>>[hotelBooking];
    final restaurants = <Map<String, dynamic>>[restaurantBooking];

    final paidHotels = hotels.where(
      (booking) => _isPaid(booking) && !_isCancelled(booking),
    );

    final totalsByCurrency = <String, double>{};

    for (final booking in paidHotels) {
      final currency = _currency(booking);
      totalsByCurrency.update(
        currency,
        (value) => value + _number(booking['total_price']),
        ifAbsent: () => _number(booking['total_price']),
      );
    }

    final qrData = jsonEncode(
      _qrPayload(hotels, restaurants, totalsByCurrency),
    );

    final area = widget.trip['area']?.toString() ?? '-';
    final duration = widget.trip['duration']?.toString() ?? '-';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.confirmation_number_outlined,
                  color: Colors.white,
                  size: 43,
                ),
                const SizedBox(height: 12),
                const Text(
                  'KAZDURA TRIP PASS',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 21,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  _tripReference(),
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
                const SizedBox(height: 17),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: QrImageView(
                    data: qrData,
                    version: QrVersions.auto,
                    size: 205,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 13),
                const Text(
                  'Scan to view the trip summary and booking references.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),

          _sectionTitle('Trip information', Icons.map_outlined),
          _bookingCard(
            name: area,
            reference: _tripReference(),
            date: '',
            status: 'Itinerary generated',
            paymentStatus: 'Not applicable',
            price: 'Duration: $duration',
            icon: Icons.location_on_outlined,
          ),

          _sectionTitle('Daily itinerary', Icons.calendar_month),
          ..._days.map((day) {
            final activities = day['activities'] as List<dynamic>? ?? [];

            final dayTotal = activities.fold<double>(
              0,
              (sum, activity) => sum + _activityPrice(activity),
            );

            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Day ${day['day'] ?? '-'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...activities.map((activity) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _activityThumbnail(
                            widget.trip['area']?.toString() ?? '',
                            activity,
                            size: 46,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              '${activity['time'] ?? '--:--'}  ${activity['name'] ?? ''}',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'USD ${_activityPrice(activity).toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryGreen,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const Divider(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'Daily activity estimate: USD ${dayTotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),

          _sectionTitle('Hotel bookings', Icons.hotel_outlined),
          if (data['hotelError'] != null)
            const Text('Hotel bookings could not be loaded.')
          else if (hotels.isEmpty)
            const Text('No hotel bookings found.')
          else
            ...hotels.map((booking) {
              final payment = _paymentStatus(booking);
              final status = booking['status']?.toString() ?? 'Unknown';
              final currency = _currency(booking);
              final total = _number(booking['total_price']);

              return _bookingCard(
                name: booking['hotel']?.toString() ?? 'Hotel',
                reference:
                    booking['booking_reference']?.toString() ??
                    'HOTEL-${booking['id'] ?? '-'}',
                date:
                    '${booking['check_in'] ?? ''} - ${booking['check_out'] ?? ''}',
                status: status,
                paymentStatus: payment.toUpperCase(),
                price: _money(total, currency),
                icon: Icons.hotel,
              );
            }),

          _sectionTitle('Restaurant bookings', Icons.restaurant_outlined),
          if (data['restaurantError'] != null)
            const Text('Restaurant bookings could not be loaded.')
          else if (restaurants.isEmpty)
            const Text('No restaurant bookings found.')
          else
            ...restaurants.map((booking) {
              final total = _number(booking['total_price']);
              final currency = _currency(booking);

              return _bookingCard(
                name: booking['restaurant']?.toString() ?? 'Restaurant',
                reference:
                    booking['booking_reference']?.toString() ??
                    'RESTAURANT-${booking['id'] ?? '-'}',
                date: booking['start_datetime']?.toString() ?? '',
                status: booking['status']?.toString() ?? 'Unknown',
                paymentStatus: 'Pay at restaurant',
                price: total > 0
                    ? 'Recorded amount: ${_money(total, currency)} (not paid online)'
                    : 'Price not available; pay at restaurant.',
                icon: Icons.restaurant,
              );
            }),

          _sectionTitle('Trip cost summary', Icons.account_balance_wallet),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Confirmed hotel payments',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
                const SizedBox(height: 5),
                ...totalsByCurrency.entries.map((entry) {
                  return Text(
                    _money(entry.value, entry.key),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                  );
                }),
                if (totalsByCurrency.isEmpty)
                  const Text(
                    'No verified hotel payments recorded.',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                const Divider(height: 24),
                Builder(
                  builder: (context) {
                    final activityEstimate = _days.fold<double>(0, (sum, day) {
                      final activities =
                          day['activities'] as List<dynamic>? ?? [];

                      return sum +
                          activities.fold<double>(
                            0,
                            (daySum, activity) =>
                                daySum + _activityPrice(activity),
                          );
                    });

                    final confirmedUsd = totalsByCurrency['USD'] ?? 0;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Estimated activity costs',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'USD ${activityEstimate.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryGreen,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${_days.fold<int>(0, (sum, day) => sum + ((day['activities'] as List?)?.length ?? 0))} activities planned',
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Confirmed hotel payments are listed above by currency. Restaurant amounts are payable at the restaurant and are not confirmed online payments.',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const Divider(height: 24),
                        const Text(
                          'Known USD amount',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'USD ${(activityEstimate + confirmedUsd).toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryGreen,
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Combines estimated activity costs with confirmed USD hotel payments only. Other currencies and unpaid restaurant amounts are excluded.',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Activity prices are editable per-person estimates, not verified admission fees. Transportation is not included.',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          const Text(
            'This pass contains the hotel payment and restaurant reservation linked to this itinerary. Restaurant payment is made directly at the restaurant.',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.ivory,
      appBar: AppBar(
        backgroundColor: AppTheme.ivory,
        foregroundColor: AppTheme.primaryGreen,
        elevation: 0,
        title: const Text(
          'Kazdura Trip Pass',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _bookingsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Could not load Trip Pass: ${snapshot.error}'),
              ),
            );
          }

          return _buildPass(snapshot.data ?? {});
        },
      ),
    );
  }
}
