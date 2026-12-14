import 'package:flutter_test/flutter_test.dart';
import 'package:luma_app/widgets/icone_luma.dart';

void main() {
  test('todos os ícones têm caminho válido dentro da grade 24x24', () {
    for (final icone in Icone.values) {
      final area = lerCaminhoSvg(icone.caminho).getBounds();
      expect(area.isEmpty && area.longestSide == 0, isFalse, reason: '$icone');
      expect(area.left, greaterThanOrEqualTo(0.5), reason: '$icone');
      expect(area.top, greaterThanOrEqualTo(0.5), reason: '$icone');
      expect(area.right, lessThanOrEqualTo(23.5), reason: '$icone');
      expect(area.bottom, lessThanOrEqualTo(23.5), reason: '$icone');
    }
  });

  test('lê números colados e comandos relativos', () {
    final area = lerCaminhoSvg('M5 12h.5l-1.5-.5V4').getBounds();
    expect(area.left, 4);
    expect(area.right, 5.5);
    expect(area.top, 4);
    expect(area.bottom, 12);
  });
}
