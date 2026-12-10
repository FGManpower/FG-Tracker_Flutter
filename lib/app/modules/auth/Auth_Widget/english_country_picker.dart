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
      backgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
      insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: 520.h, maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(18.w, 16.h, 14.w, 12.h),
              child: Row(
                children: [
                  Container(
                    width: 34.w,
                    height: 34.w,
                    decoration: const BoxDecoration(
                      color: AppColors.authIconBgCircle,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.public_rounded,
                      size: 18.sp,
                      color: AppColors.authGradientTop,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      'Select Country',
                      style: TextStyle(
                        fontSize: 17.sp,
                        fontFamily: FontFamily.interBold,
                        color: AppColors.authTextNavy,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(20.r),
                    child: Container(
                      width: 32.w,
                      height: 32.w,
                      decoration: const BoxDecoration(
                        color: AppColors.authIconBgCircle,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18.sp,
                        color: AppColors.authTextNavy,
                      ),
                    ),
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
                style: TextStyle(
                  fontSize: 13.5.sp,
                  fontFamily: FontFamily.interMedium,
                  color: AppColors.authTextNavy,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.authIconBgCircle.withValues(alpha: 0.65),
                  hintText: 'Search country, city, or +code',
                  hintStyle: TextStyle(
                    fontSize: 13.sp,
                    fontFamily: FontFamily.interRegular,
                    color: AppColors.authTextNavy.withValues(alpha: 0.45),
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20.sp,
                    color: AppColors.authGradientTop,
                  ),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.clear_rounded,
                            size: 18.sp,
                            color: AppColors.authTextNavy.withValues(alpha: 0.6),
                          ),
                          onPressed: () {
                            _searchCtrl.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                  isDense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12.w, vertical: 11.h),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14.r),
                    borderSide:
                        const BorderSide(color: AppColors.authMainLavender),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14.r),
                    borderSide:
                        const BorderSide(color: AppColors.authMainLavender),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14.r),
                    borderSide: const BorderSide(
                      color: AppColors.authGradientTop,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 10.h),
            Divider(
              height: 1,
              color: AppColors.authMainLavender.withValues(alpha: 0.6),
            ),
            Expanded(
              child: _filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 36.sp,
                            color: AppColors.authIconBar,
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            'No country found',
                            style: TextStyle(
                              fontSize: 13.5.sp,
                              fontFamily: FontFamily.interMedium,
                              color:
                                  AppColors.authTextNavy.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 12.h),
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) => SizedBox(height: 4.h),
                      itemBuilder: (context, index) {
                        final country = _filtered[index];
                        final iso = (country['code'] ?? '').toUpperCase();
                        final name = CountrySearchHelper.englishName(country);
                        final dial = country['dial_code'] ?? '';
                        final isSelected =
                            iso == widget.selectedIso.toUpperCase();

                        return Material(
                          color: isSelected
                              ? AppColors.authIconBgCircle
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12.r),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12.r),
                            onTap: () {
                              widget.onSelected(country);
                              Navigator.of(context).pop();
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 9.h,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12.r),
                                border: isSelected
                                    ? Border.all(
                                        color: AppColors.authIconBar
                                            .withValues(alpha: 0.7),
                                      )
                                    : null,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(4.r),
                                      border: Border.all(
                                        color: Colors.grey.shade200,
                                        width: 0.8,
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(3.5.r),
                                      child: Image.asset(
                                        'flags/${iso.toLowerCase()}.png',
                                        package: 'country_code_picker',
                                        width: 28.w,
                                        height: 20.h,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => SizedBox(
                                          width: 28.w,
                                          height: 20.h,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 12.w),
                                  Expanded(
                                    child: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14.sp,
                                        fontFamily: isSelected
                                            ? FontFamily.interBold
                                            : FontFamily.interMedium,
                                        color: AppColors.authTextNavy,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10.w,
                                      vertical: 4.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppColors.authGradientTop
                                          : AppColors.authIconBgCircle,
                                      borderRadius: BorderRadius.circular(20.r),
                                    ),
                                    child: Text(
                                      dial,
                                      style: TextStyle(
                                        fontSize: 12.5.sp,
                                        fontFamily: FontFamily.interMedium,
                                        color: isSelected
                                            ? AppColors.white
                                            : AppColors.authTextNavy,
                                      ),
                                    ),
                                  ),
                                  if (isSelected) ...[
                                    SizedBox(width: 6.w),
                                    Icon(
                                      Icons.check_circle_rounded,
                                      size: 18.sp,
                                      color: AppColors.authGradientTop,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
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
