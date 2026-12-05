import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/music/domain/services/multi_value_splitter.dart';

void main() {
  const MultiValueSplitter splitter = MultiValueSplitter();

  test('Splits multi-value artists using feat., &, comma, slash', () {
    expect(
      splitter.split(
        'Nusrat Fateh Ali Khan feat. Rahat Fateh Ali Khan, Abida Parveen',
      ),
      <String>[
        'Nusrat Fateh Ali Khan',
        'Rahat Fateh Ali Khan',
        'Abida Parveen',
      ],
    );
  });

  test('Preserves protected exceptions like AC/DC and Tyler, The Creator', () {
    expect(splitter.split('AC/DC & Tyler, The Creator'), <String>[
      'AC/DC',
      'Tyler, The Creator',
    ]);
  });
}
