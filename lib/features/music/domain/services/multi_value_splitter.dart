// =============================================================================
// ZEB Music Module — Multi-value Artist & Genre Splitter (View-level only)
// Never modifies underlying files. Editable separators & protected exceptions.
// =============================================================================

class MultiValueSplitter {
  static const List<String> defaultSeparators = <String>[
    ',',
    '&',
    '/',
    ';',
    'feat.',
    'ft.',
    ' x ',
  ];

  static const List<String> defaultExceptions = <String>[
    'AC/DC',
    'Tyler, The Creator',
    'Earth, Wind & Fire',
    'Crosby, Stills & Nash',
    'Florence + The Machine',
    'Simon & Garfunkel',
    'Hall & Oates',
    'R&B',
    'Drum & Bass',
    'Rock & Roll',
  ];

  final List<String> separators;
  final List<String> exceptions;

  const MultiValueSplitter({
    this.separators = defaultSeparators,
    this.exceptions = defaultExceptions,
  });

  List<String> split(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) return const <String>[];

    // Protect known exceptions with temporary tokens (case-insensitive match)
    String working = trimmed;
    final Map<String, String> placeholders = <String, String>{};
    for (int i = 0; i < exceptions.length; i++) {
      final String ex = exceptions[i].trim();
      if (ex.isEmpty) continue;
      final RegExp rx = RegExp(RegExp.escape(ex), caseSensitive: false);
      working = working.replaceAllMapped(rx, (Match m) {
        final String token = '__ZEB_EXC_${i}__';
        placeholders[token] = m.group(0)!;
        return token;
      });
    }

    // Build unified split regex sorted longest separator first
    final List<String> activeSeps =
        separators.where((String s) => s.isNotEmpty).toList()
          ..sort((String a, String b) => b.length.compareTo(a.length));

    if (activeSeps.isEmpty) {
      return <String>[trimmed];
    }

    final String pattern = activeSeps
        .map((String sep) {
          final String escaped = RegExp.escape(sep.trim());
          if (RegExp(r'^[a-zA-Z]+\.?$').hasMatch(sep.trim())) {
            return r'\s+' + escaped + r'\s+';
          }
          return r'\s*' + escaped + r'\s*';
        })
        .join('|');

    final List<String> parts = working.split(
      RegExp(pattern, caseSensitive: false),
    );
    final List<String> results = <String>[];
    final Set<String> seenLower = <String>{};

    for (String part in parts) {
      String restored = part.trim();
      placeholders.forEach((String token, String original) {
        restored = restored.replaceAll(token, original);
      });
      if (restored.isEmpty) continue;
      final String lower = restored.toLowerCase();
      if (seenLower.add(lower)) {
        results.add(restored);
      }
    }

    return results.isEmpty ? <String>[trimmed] : results;
  }
}
