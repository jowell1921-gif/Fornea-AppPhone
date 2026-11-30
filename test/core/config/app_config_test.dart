import 'package:flutter_test/flutter_test.dart';
import 'package:fornea/core/config/app_config.dart';

void main() {
  test('en publicación solo se aceptan direcciones https con servidor', () {
    expect(isHttpsUrl('https://api.forneapizzeria.es/api/v1'), isTrue);
    expect(isHttpsUrl('http://localhost:4000/api/v1'), isFalse);
    expect(isHttpsUrl('http://10.0.2.2:4000/api/v1'), isFalse);
    expect(isHttpsUrl('https://'), isFalse);
    expect(isHttpsUrl('no es una url'), isFalse);
  });
}
