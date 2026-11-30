/// Textos de puntos en español. Solo dan formato a lo que dice el servidor; no calculan nada.
library;

import 'package:fornea/core/formatting/money.dart';
import 'package:fornea/features/loyalty/domain/loyalty_program.dart';

/// `1 punto`, `250 puntos`.
String pointsText(int points) =>
    '$points ${points.abs() == 1 ? 'punto' : 'puntos'}';

/// Regla del programa en palabras, como la web: `"1"` → `1 punto por cada euro`,
/// `"0.5"` → `0,5 puntos por cada euro`.
String pointsRuleText(String? pointsPerEuro) {
  if (pointsPerEuro == null) return 'puntos por cada euro de tus pedidos';

  // Se quitan los ceros sobrantes («1.00» → «1») y se usa la coma decimal.
  var value = pointsPerEuro.trim();
  if (value.contains('.')) {
    value = value
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
  final unit = value == '1' ? 'punto' : 'puntos';
  return '${value.replaceFirst('.', ',')} $unit por cada euro';
}

/// Qué da una recompensa, en palabras del cliente (como la web): `Producto gratis: Agua
/// mineral`, `Descuento de 5,00 €`. `null` si es de un tipo que la app aún no conoce.
String? benefitText(RewardBenefit? benefit) => switch (benefit) {
  RewardBenefit(type: BenefitType.freeProduct, :final productName?) =>
    'Producto gratis: $productName',
  RewardBenefit(type: BenefitType.discount, :final amount?) =>
    'Descuento de ${formatEuro(amount)}',
  _ => null,
};
