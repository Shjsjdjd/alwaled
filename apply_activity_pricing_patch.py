from pathlib import Path
import re

path = Path(r"lib/features/planner/planner_screen.dart")
text = path.read_text(encoding="utf-8")
original = text

def require(condition, message):
    if not condition:
        raise RuntimeError(message)

def replace_once(old, new, label):
    global text
    count = text.count(old)
    require(count == 1, f"{label}: expected exactly one match, found {count}")
    text = text.replace(old, new, 1)
    print(f"Updated: {label}")

def replace_between(start_marker, end_marker, replacement, label):
    global text
    start = text.find(start_marker)
    require(start >= 0, f"{label}: start marker not found")
    end = text.find(end_marker, start + len(start_marker))
    require(end >= 0, f"{label}: end marker not found")
    text = text[:start] + replacement + text[end:]
    print(f"Updated: {label}")

# ---------------------------------------------------------
# 1. Add shared price helpers.
# ---------------------------------------------------------

anchor = "const String _storageKey = 'kazdura_saved_trips';"

helpers = r"""

// Activity prices are editable per-person estimates in USD.
// They are estimates, not verified admission or ticket prices.
double _defaultActivityPrice(dynamic activity) {
  final category = activity is Map
      ? activity['category']?.toString()
      : null;

  final tier = activity is Map
      ? activity['cost']?.toString()
      : null;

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
"""

replace_once(
    anchor,
    anchor + helpers,
    "shared activity price helpers"
)

# ---------------------------------------------------------
# 2. Give every generated activity a numeric price.
# Keep the existing cost tier for budget-selection scoring.
# ---------------------------------------------------------

replace_once(
    "          'cost': item['cost'],\n",
    "          'cost': item['cost'],\n"
    "          'price': _defaultActivityPrice(item),\n",
    "generated activity prices"
)

# ---------------------------------------------------------
# 3. Replace activity editing with editable name and price.
# ---------------------------------------------------------

edit_method = r"""  Future<void> _editActivity(Map<String, dynamic> activity) async {
    final nameController = TextEditingController(
      text: activity['name']?.toString() ?? '',
    );
    final priceController = TextEditingController(
      text: _activityPrice(activity).toStringAsFixed(2),
    );

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_t('Edit activity', 'تعديل النشاط')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: _t('Activity name', 'اسم النشاط'),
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
            child: Text(_t('Cancel', 'إلغاء')),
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

              Navigator.pop(ctx, {
                'name': name,
                'price': price,
              });
            },
            child: Text(_t('Save', 'حفظ')),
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

"""

replace_between(
    "  Future<void> _editActivity(Map<String, dynamic> activity) async {",
    "  Future<void> _removeActivity(List<dynamic> list, int index) async {",
    edit_method,
    "activity editing with price input"
)

# ---------------------------------------------------------
# 4. Replace activity addition with editable price input.
# ---------------------------------------------------------

add_method = r"""  Future<void> _addActivity(List<dynamic> list) async {
    final nameController = TextEditingController();
    final priceController = TextEditingController(text: '10.00');

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_t('Add activity', 'إضافة نشاط')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: _t('Activity name', 'اسم النشاط'),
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
            child: Text(_t('Cancel', 'إلغاء')),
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

              Navigator.pop(ctx, {
                'name': name,
                'price': price,
              });
            },
            child: Text(_t('Add', 'إضافة')),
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

"""

replace_between(
    "  Future<void> _addActivity(List<dynamic> list) async {",
    "  void _reorderActivities(List<dynamic> list, int oldIndex, int newIndex) {",
    add_method,
    "activity addition with price input"
)

# ---------------------------------------------------------
# 5. Display prices on the editable itinerary activity cards.
# ---------------------------------------------------------

activity_meta_anchor = """                  _activityMeta(
                    _categoryIcon(activity['category']?.toString()),
                    _isArabic
                        ? _categoryArabic(activity['category']?.toString())
                        : activity['category']?.toString() ?? 'Culture',
                  ),
"""

activity_meta_replacement = activity_meta_anchor + """                  _activityMeta(
                    Icons.payments_outlined,
                    'Est. USD ${_activityPrice(activity).toStringAsFixed(2)}',
                  ),
"""

replace_once(
    activity_meta_anchor,
    activity_meta_replacement,
    "activity tile price display"
)

# ---------------------------------------------------------
# 6. Replace QR payload with prices and currency-safe totals.
# ---------------------------------------------------------

qr_method = r"""  Map<String, dynamic> _qrPayload(
    List<Map<String, dynamic>> hotels,
    List<Map<String, dynamic>> restaurants,
    Map<String, double> confirmedTotalsByCurrency,
  ) {
    final itinerary = _days.map((day) {
      final dayActivities =
          day['activities'] as List<dynamic>? ?? [];

      final activities = dayActivities.map((activity) {
        return {
          'name': activity['name'],
          'time': activity['time'],
          'estimated_price': _activityPrice(activity),
          'currency': 'USD',
        };
      }).toList();

      final dayTotal = dayActivities.fold<double>(
        0,
        (sum, activity) => sum + _activityPrice(activity),
      );

      return {
        'day': day['day'],
        'activities': activities,
        'activity_estimate_total_usd': dayTotal,
      };
    }).toList();

    final activityEstimateTotal = _days.fold<double>(
      0,
      (sum, day) {
        final activities =
            day['activities'] as List<dynamic>? ?? [];

        return sum +
            activities.fold<double>(
              0,
              (daySum, activity) => daySum + _activityPrice(activity),
            );
      },
    );

    return {
      'type': 'KAZDURA_TRIP_PASS',
      'reference': _tripReference(),
      'destination': widget.trip['area'],
      'duration': widget.trip['duration'],
      'itinerary': itinerary,
      'hotel_references': hotels.map((booking) {
        return {
          'reference': booking['booking_reference'] ??
              'HOTEL-${booking['id'] ?? '-'}',
          'status': booking['status'] ?? 'Unknown',
          'payment_status': _paymentStatus(booking),
          'amount': _number(booking['total_price']),
          'currency': _currency(booking),
        };
      }).toList(),
      'restaurant_references': restaurants.map((booking) {
        return {
          'reference': booking['booking_reference'] ??
              'RESTAURANT-${booking['id'] ?? '-'}',
          'status': booking['status'] ?? 'Unknown',
          'payment_status': 'Pay at restaurant',
          'recorded_amount': _number(booking['total_price']),
          'currency': _currency(booking),
        };
      }).toList(),
      'activity_estimate_total_usd': activityEstimateTotal,
      'confirmed_paid_totals_by_currency': confirmedTotalsByCurrency,
      'activity_estimate_currency': 'USD',
    };
  }

"""

replace_between(
    "  Map<String, dynamic> _qrPayload(",
    "  Widget _sectionTitle(String title, IconData icon) {",
    qr_method,
    "QR payload with activity prices and currency-safe booking data"
)

# ---------------------------------------------------------
# 7. Update the QR payload call.
# ---------------------------------------------------------

replace_once(
    """    final confirmedTotal = totalsByCurrency['USD'] ?? 0;

    final qrData = jsonEncode(
      _qrPayload(hotels, restaurants, confirmedTotal),
    );
""",
    """    final qrData = jsonEncode(
      _qrPayload(hotels, restaurants, totalsByCurrency),
    );
""",
    "QR payload currency totals"
)

# ---------------------------------------------------------
# 8. Show each activity price and daily subtotal in Trip Pass.
# ---------------------------------------------------------

daily_section = r"""          ..._days.map((day) {
            final activities =
                day['activities'] as List<dynamic>? ?? [];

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
                          const Icon(
                            Icons.circle,
                            size: 7,
                            color: AppTheme.primaryGreen,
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
"""

replace_between(
    "          ..._days.map((day) {",
    "\n\n          _sectionTitle('Hotel bookings'",
    daily_section,
    "Trip Pass daily activity prices and subtotals"
)

# ---------------------------------------------------------
# 9. Replace the old cost summary.
# Keep confirmed hotel payments separate from estimates.
# ---------------------------------------------------------

summary_start = text.find(
    "                const Divider(height: 24),",
    text.find("_sectionTitle('Trip cost summary'")
)
require(summary_start >= 0, "Trip cost summary divider not found")

summary_end = text.find(
    "\n              ],\n            ),",
    summary_start
)
require(summary_end >= 0, "Trip cost summary end not found")

new_summary = r"""                const Divider(height: 24),
                Builder(
                  builder: (context) {
                    final activityEstimate = _days.fold<double>(
                      0,
                      (sum, day) {
                        final activities =
                            day['activities'] as List<dynamic>? ?? [];

                        return sum +
                            activities.fold<double>(
                              0,
                              (daySum, activity) =>
                                  daySum + _activityPrice(activity),
                            );
                      },
                    );

                    final confirmedUsd =
                        totalsByCurrency['USD'] ?? 0;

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
"""

text = text[:summary_start] + new_summary + text[summary_end:]
print("Updated: Trip Pass cost summary")

# ---------------------------------------------------------
# 10. Verify required changes before writing.
# ---------------------------------------------------------

checks = {
    "shared price helper": "double _activityPrice(dynamic activity)",
    "generated numeric prices": "'price': _defaultActivityPrice(item)",
    "editable activity prices": "Estimated price per person (USD)",
    "QR activity estimates": "'activity_estimate_total_usd': activityEstimateTotal",
    "currency-grouped hotel totals": "'confirmed_paid_totals_by_currency': confirmedTotalsByCurrency",
    "daily activity subtotal": "Daily activity estimate:",
    "known USD total": "Known USD amount",
}

for label, marker in checks.items():
    require(marker in text, f"Verification failed: {label}")
    print(f"Verified: {label}")

require(text != original, "No changes were made.")

path.write_text(text, encoding="utf-8")
print("\nPATCH APPLIED SUCCESSFULLY.")
