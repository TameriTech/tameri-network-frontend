/// Star pricing + rough local-currency display.
///
/// Backend rule: `stars_to_add = int(amount_usd * 100)` -> 100 stars = $1.
/// The USD->local rates below are approximate and for *display only* - the
/// charge itself is still in USD. Swap for a live FX source when available.
class StarPricing {
  StarPricing._();

  static const int starsPerUsd = 100;

  // Backend caps a single purchase at $500 (buy_stars controller).
  static const int minStars = 100; // $1
  static const int maxStars = 50000; // $500

  static double usdForStars(int stars) => stars / starsPerUsd;

  static const Map<String, _Currency> _byCountry = {
    'cameroon': _Currency('FCFA', 600),
    'cameroun': _Currency('FCFA', 600),
    'ivory coast': _Currency('FCFA', 600),
    "cote d'ivoire": _Currency('FCFA', 600),
    "côte d'ivoire": _Currency('FCFA', 600),
    'senegal': _Currency('FCFA', 600),
    'sénégal': _Currency('FCFA', 600),
    'gabon': _Currency('FCFA', 600),
    'chad': _Currency('FCFA', 600),
    'nigeria': _Currency('NGN', 1600),
    'ghana': _Currency('GHS', 15),
    'kenya': _Currency('KES', 130),
    'south africa': _Currency('ZAR', 18),
    'uganda': _Currency('UGX', 3800),
    'tanzania': _Currency('TZS', 2500),
    'rwanda': _Currency('RWF', 1300),
    'united states': _Currency('\$', 1),
    'united kingdom': _Currency('£', 0.8),
    'france': _Currency('€', 0.92),
  };

  /// e.g. "500 stars = ~3 000 FCFA (\$5.00)" or "500 stars = \$5.00"
  static String summary(int stars, String? country) {
    final usd = usdForStars(stars);
    final cur = _lookup(country);
    if (cur == null || cur.symbol == '\$') {
      return '$stars stars = \$${usd.toStringAsFixed(2)}';
    }
    final local = usd * cur.rate;
    return '$stars stars ≈ ${_grouped(local)} ${cur.symbol} (\$${usd.toStringAsFixed(2)})';
  }

  static String localOnly(int stars, String? country) {
    final usd = usdForStars(stars);
    final cur = _lookup(country);
    if (cur == null || cur.symbol == '\$') return '\$${usd.toStringAsFixed(2)}';
    return '${_grouped(usd * cur.rate)} ${cur.symbol}';
  }

  static _Currency? _lookup(String? country) {
    if (country == null) return null;
    return _byCountry[country.trim().toLowerCase()];
  }

  static String _grouped(num v) {
    final s = v.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

class _Currency {
  final String symbol;
  final num rate;
  const _Currency(this.symbol, this.rate);
}
