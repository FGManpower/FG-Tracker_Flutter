import 'package:country_code_picker/country_code_picker.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// English-only country list with city/abbreviation search aliases
/// (e.g. searching "Dubai" or "UAE" finds United Arab Emirates +971).
class CountrySearchHelper {
  CountrySearchHelper._();

  static const List<String> favoriteIsos = [
    'IN',
    'AE',
    'US',
    'GB',
    'SA',
    'SG',
    'QA',
    'OM',
    'KW',
    'BH',
    'AU',
    'CA',
  ];

  static const Map<String, List<String>> _aliases = {
    'AE': ['dubai', 'abu dhabi', 'sharjah', 'ajman', 'uae', 'emirates'],
    'US': ['usa', 'america', 'united states'],
    'GB': ['uk', 'britain', 'great britain', 'england', 'london'],
    'SA': ['ksa', 'saudi', 'riyadh', 'jeddah', 'makkah', 'madinah'],
    'IN': ['bharat', 'hindustan', 'delhi', 'mumbai'],
    'QA': ['doha'],
    'SG': ['singapore'],
    'OM': ['muscat'],
    'KW': ['kuwait city'],
    'BH': ['manama'],
    'DE': ['germany', 'deutschland', 'berlin'],
    'CN': ['china', 'beijing', 'shanghai'],
    'JP': ['japan', 'tokyo'],
    'MY': ['malaysia', 'kuala lumpur'],
  };

  static const Map<String, String> _englishNames = {
    'AE': 'United Arab Emirates',
    'AF': 'Afghanistan',
    'AL': 'Albania',
    'AM': 'Armenia',
    'AT': 'Austria',
    'AZ': 'Azerbaijan',
    'BA': 'Bosnia and Herzegovina',
    'BD': 'Bangladesh',
    'BE': 'Belgium',
    'BG': 'Bulgaria',
    'BH': 'Bahrain',
    'BR': 'Brazil',
    'BY': 'Belarus',
    'CH': 'Switzerland',
    'CN': 'China',
    'CZ': 'Czech Republic',
    'DE': 'Germany',
    'DK': 'Denmark',
    'DZ': 'Algeria',
    'EG': 'Egypt',
    'ES': 'Spain',
    'ET': 'Ethiopia',
    'FI': 'Finland',
    'FR': 'France',
    'GE': 'Georgia',
    'GR': 'Greece',
    'HK': 'Hong Kong',
    'HR': 'Croatia',
    'HU': 'Hungary',
    'ID': 'Indonesia',
    'IL': 'Israel',
    'IQ': 'Iraq',
    'IR': 'Iran',
    'IS': 'Iceland',
    'IT': 'Italy',
    'JO': 'Jordan',
    'JP': 'Japan',
    'KE': 'Kenya',
    'KG': 'Kyrgyzstan',
    'KH': 'Cambodia',
    'KP': 'North Korea',
    'KR': 'South Korea',
    'KW': 'Kuwait',
    'KZ': 'Kazakhstan',
    'LA': 'Laos',
    'LB': 'Lebanon',
    'LK': 'Sri Lanka',
    'LT': 'Lithuania',
    'LV': 'Latvia',
    'LY': 'Libya',
    'MA': 'Morocco',
    'MK': 'North Macedonia',
    'MM': 'Myanmar',
    'MN': 'Mongolia',
    'MX': 'Mexico',
    'MY': 'Malaysia',
    'NL': 'Netherlands',
    'NO': 'Norway',
    'NP': 'Nepal',
    'OM': 'Oman',
    'PH': 'Philippines',
    'PK': 'Pakistan',
    'PL': 'Poland',
    'PS': 'Palestine',
    'PT': 'Portugal',
    'QA': 'Qatar',
    'RO': 'Romania',
    'RS': 'Serbia',
    'RU': 'Russia',
    'SA': 'Saudi Arabia',
    'SD': 'Sudan',
    'SE': 'Sweden',
    'SI': 'Slovenia',
    'SK': 'Slovakia',
    'SY': 'Syria',
    'TH': 'Thailand',
    'TJ': 'Tajikistan',
    'TM': 'Turkmenistan',
    'TN': 'Tunisia',
    'TR': 'Turkey',
    'TW': 'Taiwan',
    'UA': 'Ukraine',
    'UZ': 'Uzbekistan',
    'VN': 'Vietnam',
    'YE': 'Yemen',
  };

  /// Returns the English name for a country entry from `country_code_picker`'s
  /// `codes` list (which stores native-script names for several countries).
  static String englishName(Map<String, String> country) {
    final iso = (country['code'] ?? '').toUpperCase();
    return _englishNames[iso] ?? country['name'] ?? iso;
  }

  /// Returns English country entries from `country_code_picker`'s `codes`
  /// matching [query], with [favoriteIsos] placed first when [query] is empty.
  static List<Map<String, String>> filter(String query) {
    final all = codes.cast<Map<String, String>>();
    final q = query.trim().toLowerCase();

    if (q.isEmpty) {
      final favSet = favoriteIsos.toSet();
      final favs = <Map<String, String>>[];
      for (final iso in favoriteIsos) {
        final match = all.where((c) => (c['code'] ?? '').toUpperCase() == iso);
        if (match.isNotEmpty) {
          favs.add({...match.first, 'name': englishName(match.first)});
        }
      }
      final rest = all
          .where((c) => !favSet.contains((c['code'] ?? '').toUpperCase()))
          .map((c) => {...c, 'name': englishName(c)});
      return [...favs, ...rest];
    }

    final qDigits = q.replaceAll('+', '');
    return all
        .where((c) {
          final name = englishName(c).toLowerCase();
          final rawName = (c['name'] ?? '').toLowerCase();
          final iso = (c['code'] ?? '').toUpperCase();
          final dial = (c['dial_code'] ?? '').toLowerCase();
          final dialDigits = dial.replaceAll('+', '');

          if (name.contains(q) ||
              rawName.contains(q) ||
              iso.toLowerCase().contains(q) ||
              dial.contains(q) ||
              (qDigits.isNotEmpty && dialDigits.contains(qDigits))) {
            return true;
          }

          final aliases = _aliases[iso];
          if (aliases != null) {
            return aliases.any((a) => a.contains(q) || q.contains(a));
          }
          return false;
        })
        .map((c) => {...c, 'name': englishName(c)})
        .toList();
  }
}

/// Modal dialog showing all countries in English with flag, dial code,
/// and alias-aware search.
class EnglishCountryPickerDialog extends StatefulWidget {
  final String selectedIso;
  final ValueChanged<Map<String, String>> onSelected;

  const EnglishCountryPickerDialog({
    super.key,
    required this.selectedIso,
    required this.onSelected,
  });

  @override
  State<EnglishCountryPickerDialog> createState() =>
      _EnglishCountryPickerDialogState();
}

class _EnglishCountryPickerDialogState
    extends State<EnglishCountryPickerDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  late List<Map<String, String>> _filtered;

  @override
  void initState() {
    super.initState();
    _filtered = CountrySearchHelper.filter('');
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {
      _filtered = CountrySearchHelper.filter(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
      insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 32.h),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: 520.h, maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 14.h, 8.w, 8.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Select Country',
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontFamily: FontFamily.interBold,
                        color: AppColors.authTextNavy,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search country, city (e.g. Dubai), or +code',
                  hintStyle: TextStyle(fontSize: 13.sp, color: Colors.grey),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                  isDense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide:
                        const BorderSide(color: AppColors.authMainLavender),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide:
                        const BorderSide(color: AppColors.authMainLavender),
                  ),
                ),
              ),
            ),
            SizedBox(height: 8.h),
            Expanded(
              child: _filtered.isEmpty
                  ? Center(
                      child: Text(
                        'No country found',
                        style: TextStyle(
                          fontSize: 13.5.sp,
                          color: Colors.grey,
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) =>
                          Divider(height: 1, color: Colors.grey.shade200),
                      itemBuilder: (context, index) {
                        final country = _filtered[index];
                        final iso = (country['code'] ?? '').toUpperCase();
                        final name = CountrySearchHelper.englishName(country);
                        final dial = country['dial_code'] ?? '';
                        final isSelected =
                            iso == widget.selectedIso.toUpperCase();

                        return ListTile(
                          dense: true,
                          selected: isSelected,
                          selectedTileColor:
                              AppColors.authMainLavender.withValues(alpha: 0.2),
                          leading: Image.asset(
                            'flags/${iso.toLowerCase()}.png',
                            package: 'country_code_picker',
                            width: 26.w,
                            errorBuilder: (_, __, ___) =>
                                SizedBox(width: 26.w),
                          ),
                          title: Text(
                            name,
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontFamily: isSelected
                                  ? FontFamily.interBold
                                  : FontFamily.interMedium,
                              color: AppColors.authTextNavy,
                            ),
                          ),
                          trailing: Text(
                            dial,
                            style: TextStyle(
                              fontSize: 13.5.sp,
                              fontFamily: FontFamily.interMedium,
                              color: AppColors.authTextNavy,
                            ),
                          ),
                          onTap: () {
                            widget.onSelected(country);
                            Navigator.of(context).pop();
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
