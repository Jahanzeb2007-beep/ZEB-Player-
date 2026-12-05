import 'package:flutter/material.dart';

/// A country with its two-letter code. The flag is drawn from the code, so no flag images are needed.
class CountryInfo {
  const CountryInfo(this.iso, this.name);
  final String iso;
  final String name;

  String get flag => LiveGeo.flagEmoji(iso);
}

/// The look of one category: a name, an icon and a colour (the category "logo").
class CategoryInfo {
  const CategoryInfo(this.key, this.name, this.icon, this.color);
  final String key;
  final String name;
  final IconData icon;
  final Color color;
}

/// Understands any spelling of a country or category: "pakistan", "PAKISTAN", " Pakistan ",
/// "PK" and "pak" all become the same country with the same flag. Pure lookup, no network.
class LiveGeo {
  LiveGeo._();

  /// Lower-case, no accents/punctuation, one space. "  U.S.A. " -> "usa".
  static String norm(String s) {
    final lower = s.toLowerCase().replaceAll('&', ' and ');
    final out = StringBuffer();
    var lastSpace = true;
    for (final rune in lower.runes) {
      final ch = String.fromCharCode(rune);
      final isWord = RegExp(r'[a-z0-9\u0600-\u06FF\u0900-\u097F]').hasMatch(ch);
      if (isWord) {
        out.write(ch);
        lastSpace = false;
      } else if (!lastSpace) {
        out.write(' ');
        lastSpace = true;
      }
    }
    var r = out.toString().trim();
    if (r.startsWith('the ')) r = r.substring(4);
    return r;
  }

  static String flagEmoji(String iso) {
    final c = iso.trim().toUpperCase();
    if (c.length != 2 || !RegExp(r'^[A-Z]{2}$').hasMatch(c)) return '\u{1F310}';
    return String.fromCharCodes(c.codeUnits.map((u) => 0x1F1E6 + (u - 0x41)));
  }

  // ---------------------------------------------------------------- countries
  // ISO | English name | other spellings (comma separated)
  static const String _countryData = '''
AF|Afghanistan|afg,افغانستان
AL|Albania|
DZ|Algeria|
AD|Andorra|
AO|Angola|
AR|Argentina|
AM|Armenia|
AU|Australia|
AT|Austria|
AZ|Azerbaijan|
BH|Bahrain|
BD|Bangladesh|bangla,بنگلہ دیش
BY|Belarus|
BE|Belgium|
BZ|Belize|
BJ|Benin|
BT|Bhutan|
BO|Bolivia|
BA|Bosnia and Herzegovina|bosnia
BW|Botswana|
BR|Brazil|brasil
BN|Brunei|
BG|Bulgaria|
BF|Burkina Faso|
BI|Burundi|
KH|Cambodia|
CM|Cameroon|
CA|Canada|
CV|Cape Verde|cabo verde
CF|Central African Republic|
TD|Chad|
CL|Chile|
CN|China|prc,peoples republic of china
CO|Colombia|
KM|Comoros|
CG|Congo|republic of the congo
CD|DR Congo|democratic republic of the congo,drc,congo kinshasa
CR|Costa Rica|
CI|Ivory Coast|cote d ivoire,côte d'ivoire
HR|Croatia|
CU|Cuba|
CY|Cyprus|
CZ|Czech Republic|czechia
DK|Denmark|
DJ|Djibouti|
DO|Dominican Republic|
EC|Ecuador|
EG|Egypt|
SV|El Salvador|
GQ|Equatorial Guinea|
ER|Eritrea|
EE|Estonia|
SZ|Eswatini|swaziland
ET|Ethiopia|
FJ|Fiji|
FI|Finland|
FR|France|
GA|Gabon|
GM|Gambia|
GE|Georgia|
DE|Germany|deutschland
GH|Ghana|
GR|Greece|
GT|Guatemala|
GN|Guinea|
GY|Guyana|
HT|Haiti|
HN|Honduras|
HK|Hong Kong|
HU|Hungary|
IS|Iceland|
IN|India|bharat,hindustan,انڈیا,भारत
ID|Indonesia|
IR|Iran|ایران,islamic republic of iran
IQ|Iraq|عراق
IE|Ireland|
IL|Israel|
IT|Italy|italia
JM|Jamaica|
JP|Japan|
JO|Jordan|
KZ|Kazakhstan|
KE|Kenya|
KW|Kuwait|
KG|Kyrgyzstan|
LA|Laos|
LV|Latvia|
LB|Lebanon|
LS|Lesotho|
LR|Liberia|
LY|Libya|
LI|Liechtenstein|
LT|Lithuania|
LU|Luxembourg|
MO|Macau|macao
MG|Madagascar|
MW|Malawi|
MY|Malaysia|
MV|Maldives|
ML|Mali|
MT|Malta|
MR|Mauritania|
MU|Mauritius|
MX|Mexico|
MD|Moldova|
MC|Monaco|
MN|Mongolia|
ME|Montenegro|
MA|Morocco|
MZ|Mozambique|
MM|Myanmar|burma
NA|Namibia|
NP|Nepal|
NL|Netherlands|holland
NZ|New Zealand|nz
NI|Nicaragua|
NE|Niger|
NG|Nigeria|
KP|North Korea|
MK|North Macedonia|macedonia
NO|Norway|
OM|Oman|
PK|Pakistan|pak,pk,پاکستان,पाकिस्तान,islamic republic of pakistan
PS|Palestine|
PA|Panama|
PG|Papua New Guinea|
PY|Paraguay|
PE|Peru|
PH|Philippines|
PL|Poland|
PT|Portugal|
PR|Puerto Rico|
QA|Qatar|
RO|Romania|
RU|Russia|russian federation
RW|Rwanda|
SA|Saudi Arabia|ksa,saudi,سعودی عرب
SN|Senegal|
RS|Serbia|
SC|Seychelles|
SL|Sierra Leone|
SG|Singapore|
SK|Slovakia|
SI|Slovenia|
SO|Somalia|
ZA|South Africa|
KR|South Korea|korea,republic of korea
SS|South Sudan|
ES|Spain|espana
LK|Sri Lanka|ceylon
SD|Sudan|
SR|Suriname|
SE|Sweden|
CH|Switzerland|
SY|Syria|
TW|Taiwan|
TJ|Tajikistan|
TZ|Tanzania|
TH|Thailand|
TL|Timor-Leste|east timor
TG|Togo|
TT|Trinidad and Tobago|
TN|Tunisia|
TR|Turkey|turkiye,ترکی,türkiye
TM|Turkmenistan|
UG|Uganda|
UA|Ukraine|
AE|United Arab Emirates|uae,u a e,emirates,dubai,امارات
GB|United Kingdom|uk,u k,britain,great britain,england,scotland,wales,gb
US|United States|usa,u s a,us,america,united states of america
UY|Uruguay|
UZ|Uzbekistan|
VE|Venezuela|
VN|Vietnam|viet nam
YE|Yemen|
ZM|Zambia|
ZW|Zimbabwe|
''';

  static Map<String, CountryInfo>? _countryIndex;
  static Map<String, CountryInfo> get _countries =>
      _countryIndex ??= _buildCountryIndex();

  static Map<String, CountryInfo> _buildCountryIndex() {
    final map = <String, CountryInfo>{};
    for (final line in _countryData.split('\n')) {
      final t = line.trim();
      if (t.isEmpty) continue;
      final p = t.split('|');
      if (p.length < 2) continue;
      final info = CountryInfo(p[0].trim(), p[1].trim());
      map[norm(info.name)] = info;
      map[norm(info.iso)] = info;
      if (p.length > 2) {
        for (final alias in p[2].split(',')) {
          final k = norm(alias);
          if (k.isNotEmpty) map.putIfAbsent(k, () => info);
        }
      }
    }
    return map;
  }

  /// null when the text is not a known country (for example "Other" or "World").
  static CountryInfo? country(String raw) {
    final k = norm(raw);
    if (k.isEmpty) return null;
    return _countries[k];
  }

  // --------------------------------------------------------------- categories
  static const Color _blue = Color(0xFF3B82F6);
  static const Color _red = Color(0xFFEF4444);
  static const Color _green = Color(0xFF22C55E);
  static const Color _orange = Color(0xFFF97316);
  static const Color _pink = Color(0xFFEC4899);
  static const Color _purple = Color(0xFF8B5CF6);
  static const Color _teal = Color(0xFF14B8A6);
  static const Color _amber = Color(0xFFF59E0B);
  static const Color _slate = Color(0xFF64748B);

  static const List<CategoryInfo> _categoryList = [
    CategoryInfo('news', 'News', Icons.newspaper, _red),
    CategoryInfo('sports', 'Sports', Icons.sports_soccer, _green),
    CategoryInfo('kids', 'Kids', Icons.child_care, _amber),
    CategoryInfo('music', 'Music', Icons.music_note, _pink),
    CategoryInfo('movies', 'Movies', Icons.movie_outlined, _purple),
    CategoryInfo(
      'entertainment',
      'Entertainment',
      Icons.theater_comedy,
      _orange,
    ),
    CategoryInfo('drama', 'Drama', Icons.theater_comedy, _purple),
    CategoryInfo('comedy', 'Comedy', Icons.sentiment_very_satisfied, _amber),
    CategoryInfo('religion', 'Religious', Icons.mosque, _teal),
    CategoryInfo('education', 'Education', Icons.school, _blue),
    CategoryInfo('documentary', 'Documentary', Icons.travel_explore, _slate),
    CategoryInfo('business', 'Business', Icons.business_center, _blue),
    CategoryInfo('food', 'Food', Icons.restaurant, _orange),
    CategoryInfo('gaming', 'Gaming', Icons.sports_esports, _purple),
    CategoryInfo('nature', 'Nature', Icons.park, _green),
    CategoryInfo('tech', 'Technology', Icons.memory, _blue),
    CategoryInfo('lifestyle', 'Lifestyle', Icons.spa, _pink),
    CategoryInfo('health', 'Health', Icons.health_and_safety, _teal),
    CategoryInfo('travel', 'Travel', Icons.flight, _teal),
    CategoryInfo('regional', 'Regional', Icons.location_city, _slate),
    CategoryInfo('general', 'General', Icons.live_tv, _slate),
  ];

  // Other spellings -> category key.
  static const Map<String, String> _categoryAlias = {
    'news': 'news',
    'khabar': 'news',
    'khabrain': 'news',
    'خبریں': 'news',
    'current affairs': 'news',
    'sport': 'sports',
    'sports': 'sports',
    'cricket': 'sports',
    'football': 'sports',
    'kid': 'kids',
    'kids': 'kids',
    'children': 'kids',
    'child': 'kids',
    'cartoon': 'kids',
    'cartoons': 'kids',
    'baby': 'kids',
    'bachon': 'kids',
    'بچوں': 'kids',
    'animation': 'kids',
    'rhymes': 'kids',
    'music': 'music',
    'songs': 'music',
    'song': 'music',
    'gaane': 'music',
    'naat': 'religion',
    'movie': 'movies',
    'movies': 'movies',
    'film': 'movies',
    'films': 'movies',
    'cinema': 'movies',
    'entertainment': 'entertainment',
    'fun': 'entertainment',
    'tv': 'entertainment',
    'show': 'entertainment',
    'shows': 'entertainment',
    'drama': 'drama',
    'dramas': 'drama',
    'serial': 'drama',
    'serials': 'drama',
    'comedy': 'comedy',
    'funny': 'comedy',
    'humor': 'comedy',
    'humour': 'comedy',
    'religion': 'religion',
    'religious': 'religion',
    'islamic': 'religion',
    'islam': 'religion',
    'quran': 'religion',
    'spiritual': 'religion',
    'deen': 'religion',
    'dini': 'religion',
    'education': 'education',
    'educational': 'education',
    'learning': 'education',
    'study': 'education',
    'school': 'education',
    'documentary': 'documentary',
    'documentaries': 'documentary',
    'docs': 'documentary',
    'history': 'documentary',
    'business': 'business',
    'finance': 'business',
    'economy': 'business',
    'money': 'business',
    'food': 'food',
    'cooking': 'food',
    'recipes': 'food',
    'recipe': 'food',
    'cook': 'food',
    'gaming': 'gaming',
    'games': 'gaming',
    'esports': 'gaming',
    'nature': 'nature',
    'animals': 'nature',
    'wildlife': 'nature',
    'pets': 'nature',
    'tech': 'tech',
    'technology': 'tech',
    'science': 'tech',
    'gadgets': 'tech',
    'lifestyle': 'lifestyle',
    'fashion': 'lifestyle',
    'beauty': 'lifestyle',
    'women': 'lifestyle',
    'health': 'health',
    'fitness': 'health',
    'medical': 'health',
    'travel': 'travel',
    'tourism': 'travel',
    'vlog': 'travel',
    'vlogs': 'travel',
    'regional': 'regional',
    'local': 'regional',
    'city': 'regional',
    'general': 'general',
    'other': 'general',
    'others': 'general',
    'misc': 'general',
    'all': 'general',
  };

  static Map<String, CategoryInfo>? _catIndex;
  static Map<String, CategoryInfo> get _cats =>
      _catIndex ??= {for (final c in _categoryList) c.key: c};

  /// Any spelling of a category -> one consistent look. Unknown names keep their own
  /// (tidied) name with the general icon, so a brand-new category from the JSON still works.
  static CategoryInfo category(String raw) {
    final k = norm(raw);
    if (k.isEmpty) return _cats['general']!;
    final key = _categoryAlias[k] ?? (_cats.containsKey(k) ? k : null);
    if (key != null) return _cats[key]!;
    // Unknown: stable colour from the name, tidy title-case name.
    final color = _palette[k.hashCode.abs() % _palette.length];
    return CategoryInfo(k, titleCase(raw), Icons.live_tv, color);
  }

  static const List<Color> _palette = [
    _blue,
    _red,
    _green,
    _orange,
    _pink,
    _purple,
    _teal,
    _amber,
  ];

  /// "uRDU  news" -> "Urdu News".
  static String titleCase(String raw) {
    final words = raw.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return words
        .map((w) {
          if (w.length == 1) return w.toUpperCase();
          return w[0].toUpperCase() + w.substring(1).toLowerCase();
        })
        .join(' ');
  }
}
