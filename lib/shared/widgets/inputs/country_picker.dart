import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_colors.dart';

/// A country model with name, ISO code, emoji flag, and phone dial code
class CountryData {
  final String name;
  final String code; // ISO 3166-1 alpha-2
  final String dialCode;
  final String flag; // emoji

  const CountryData({
    required this.name,
    required this.code,
    required this.dialCode,
    required this.flag,
  });
}

/// Converts ISO country code to Unicode emoji flag
String countryCodeToEmoji(String code) {
  final int firstChar = code.codeUnitAt(0) - 0x41 + 0x1F1E6;
  final int secondChar = code.codeUnitAt(1) - 0x41 + 0x1F1E6;
  return String.fromCharCode(firstChar) + String.fromCharCode(secondChar);
}

/// Full world country list, prioritized by region (Africa first)
const List<CountryData> kAllCountries = [
  // ── Central Africa ─────────────────────────────────────────────────────
  CountryData(name: 'Cameroon', code: 'CM', dialCode: '+237', flag: '🇨🇲'),
  CountryData(name: 'Nigeria', code: 'NG', dialCode: '+234', flag: '🇳🇬'),
  CountryData(name: 'DR Congo', code: 'CD', dialCode: '+243', flag: '🇨🇩'),
  CountryData(name: 'Gabon', code: 'GA', dialCode: '+241', flag: '🇬🇦'),
  CountryData(name: 'Congo', code: 'CG', dialCode: '+242', flag: '🇨🇬'),
  CountryData(name: 'Chad', code: 'TD', dialCode: '+235', flag: '🇹🇩'),
  CountryData(name: 'Central African Republic', code: 'CF', dialCode: '+236', flag: '🇨🇫'),
  CountryData(name: 'Equatorial Guinea', code: 'GQ', dialCode: '+240', flag: '🇬🇶'),
  // ── West Africa ────────────────────────────────────────────────────────
  CountryData(name: 'Ghana', code: 'GH', dialCode: '+233', flag: '🇬🇭'),
  CountryData(name: 'Senegal', code: 'SN', dialCode: '+221', flag: '🇸🇳'),
  CountryData(name: 'Côte d\'Ivoire', code: 'CI', dialCode: '+225', flag: '🇨🇮'),
  CountryData(name: 'Guinea', code: 'GN', dialCode: '+224', flag: '🇬🇳'),
  CountryData(name: 'Benin', code: 'BJ', dialCode: '+229', flag: '🇧🇯'),
  CountryData(name: 'Burkina Faso', code: 'BF', dialCode: '+226', flag: '🇧🇫'),
  CountryData(name: 'Mali', code: 'ML', dialCode: '+223', flag: '🇲🇱'),
  CountryData(name: 'Niger', code: 'NE', dialCode: '+227', flag: '🇳🇪'),
  CountryData(name: 'Togo', code: 'TG', dialCode: '+228', flag: '🇹🇬'),
  CountryData(name: 'Sierra Leone', code: 'SL', dialCode: '+232', flag: '🇸🇱'),
  CountryData(name: 'Liberia', code: 'LR', dialCode: '+231', flag: '🇱🇷'),
  // ── East Africa ────────────────────────────────────────────────────────
  CountryData(name: 'Kenya', code: 'KE', dialCode: '+254', flag: '🇰🇪'),
  CountryData(name: 'Ethiopia', code: 'ET', dialCode: '+251', flag: '🇪🇹'),
  CountryData(name: 'Tanzania', code: 'TZ', dialCode: '+255', flag: '🇹🇿'),
  CountryData(name: 'Uganda', code: 'UG', dialCode: '+256', flag: '🇺🇬'),
  CountryData(name: 'Rwanda', code: 'RW', dialCode: '+250', flag: '🇷🇼'),
  CountryData(name: 'Somalia', code: 'SO', dialCode: '+252', flag: '🇸🇴'),
  CountryData(name: 'South Sudan', code: 'SS', dialCode: '+211', flag: '🇸🇸'),
  // ── Southern Africa ────────────────────────────────────────────────────
  CountryData(name: 'South Africa', code: 'ZA', dialCode: '+27', flag: '🇿🇦'),
  CountryData(name: 'Zimbabwe', code: 'ZW', dialCode: '+263', flag: '🇿🇼'),
  CountryData(name: 'Zambia', code: 'ZM', dialCode: '+260', flag: '🇿🇲'),
  CountryData(name: 'Mozambique', code: 'MZ', dialCode: '+258', flag: '🇲🇿'),
  // ── North Africa ───────────────────────────────────────────────────────
  CountryData(name: 'Egypt', code: 'EG', dialCode: '+20', flag: '🇪🇬'),
  CountryData(name: 'Morocco', code: 'MA', dialCode: '+212', flag: '🇲🇦'),
  CountryData(name: 'Algeria', code: 'DZ', dialCode: '+213', flag: '🇩🇿'),
  CountryData(name: 'Tunisia', code: 'TN', dialCode: '+216', flag: '🇹🇳'),
  CountryData(name: 'Libya', code: 'LY', dialCode: '+218', flag: '🇱🇾'),
  // ── Europe ─────────────────────────────────────────────────────────────
  CountryData(name: 'France', code: 'FR', dialCode: '+33', flag: '🇫🇷'),
  CountryData(name: 'United Kingdom', code: 'GB', dialCode: '+44', flag: '🇬🇧'),
  CountryData(name: 'Germany', code: 'DE', dialCode: '+49', flag: '🇩🇪'),
  CountryData(name: 'Belgium', code: 'BE', dialCode: '+32', flag: '🇧🇪'),
  CountryData(name: 'Spain', code: 'ES', dialCode: '+34', flag: '🇪🇸'),
  CountryData(name: 'Italy', code: 'IT', dialCode: '+39', flag: '🇮🇹'),
  CountryData(name: 'Netherlands', code: 'NL', dialCode: '+31', flag: '🇳🇱'),
  CountryData(name: 'Switzerland', code: 'CH', dialCode: '+41', flag: '🇨🇭'),
  CountryData(name: 'Portugal', code: 'PT', dialCode: '+351', flag: '🇵🇹'),
  // ── Americas ───────────────────────────────────────────────────────────
  CountryData(name: 'United States', code: 'US', dialCode: '+1', flag: '🇺🇸'),
  CountryData(name: 'Canada', code: 'CA', dialCode: '+1', flag: '🇨🇦'),
  CountryData(name: 'Brazil', code: 'BR', dialCode: '+55', flag: '🇧🇷'),
  // ── Asia / Oceania ─────────────────────────────────────────────────────
  CountryData(name: 'China', code: 'CN', dialCode: '+86', flag: '🇨🇳'),
  CountryData(name: 'India', code: 'IN', dialCode: '+91', flag: '🇮🇳'),
  CountryData(name: 'Japan', code: 'JP', dialCode: '+81', flag: '🇯🇵'),
  CountryData(name: 'South Korea', code: 'KR', dialCode: '+82', flag: '🇰🇷'),
  CountryData(name: 'Australia', code: 'AU', dialCode: '+61', flag: '🇦🇺'),
];

/// Searchable country picker bottom sheet.
/// Returns the selected [CountryData] or null if dismissed.
Future<CountryData?> showCountryPicker(BuildContext context) {
  return showModalBottomSheet<CountryData>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _CountryPickerSheet(),
  );
}

class _CountryPickerSheet extends StatefulWidget {
  const _CountryPickerSheet();

  @override
  State<_CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<_CountryPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<CountryData> _filtered = kAllCountries;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      final q = _searchCtrl.text.toLowerCase();
      setState(() {
        _filtered = q.isEmpty
            ? kAllCountries
            : kAllCountries.where((c) => c.name.toLowerCase().contains(q)).toList();
      });
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.85;
    return Container(
      height: maxH,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Handle
          const SizedBox(height: 12),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFDDE3EC), borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 14),
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text('Select Country', style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textBlack)),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: AppColors.textLightGrey),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: TextField(
              controller: _searchCtrl,
              autofocus: true,
              style: GoogleFonts.inter(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search country...',
                hintStyle: GoogleFonts.inter(color: AppColors.textLightGrey),
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textLightGrey, size: 20),
                filled: true,
                fillColor: const Color(0xFFF5F7FA),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF0F0F0)),
          // List
          Expanded(
            child: ListView.builder(
              itemCount: _filtered.length,
              itemBuilder: (ctx, i) {
                final c = _filtered[i];
                return ListTile(
                  leading: Text(c.flag, style: const TextStyle(fontSize: 26)),
                  title: Text(c.name, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500)),
                  subtitle: Text(c.dialCode, style: GoogleFonts.inter(fontSize: 12, color: AppColors.textLightGrey)),
                  onTap: () => Navigator.pop(context, c),
                  dense: true,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
