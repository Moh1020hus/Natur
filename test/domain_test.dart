import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:kronendach/data/demo_repository.dart';
import 'package:kronendach/data/photo.dart';
import 'package:kronendach/data/repository.dart';
import 'package:kronendach/domain/format.dart';
import 'package:kronendach/domain/models.dart';
import 'package:kronendach/domain/validators.dart';

NewTree _tree(GeoPoint p) => NewTree(
  species: 'Platane',
  position: p,
  crownDiameterM: null,
  trunkGirthCm: null,
  condition: Condition.vital,
  comment: '',
);

void main() {
  test('Validierung und Formatierung', () {
    expect(validatePseudonym(' ab '), isNotNull);
    expect(validatePseudonym('Eichhorn'), isNull);
    expect(validateEmail('a@b'), isNotNull);
    expect(validateEmail(' a@b.de '), isNull);
    expect(validateOptionalInt('', min: 1, max: 40), isNull);
    expect(validateOptionalInt('41', min: 1, max: 40), isNotNull);
    expect(validateOptionalInt('1,5', min: 1, max: 40), isNotNull);
    expect(validatePostcode('0410'), isNotNull);
    expect(validatePostcode('04109'), isNull);
    expect(validateContact('0341 / 123-456'), isNull);
    expect(validateContact('+49 (341) 123456'), isNull);
    expect(validateContact('a@b.de'), isNull);
    expect(validateContact('ruf an'), isNotNull);
    expect(validateContact('12345'), isNotNull);
    expect(formatDistance(999.4), '999 m');
    expect(formatDistance(1234), '1,2 km');
    expect(Condition.fromAverage(1.5), Condition.medium);
  });

  test('Entfernung stimmt für ein Tausendstel Breitengrad', () {
    const a = GeoPoint(51, 12);
    expect(a.distanceTo(const GeoPoint(51.001, 12)), closeTo(111.2, 0.2));
    expect(a.distanceTo(a), 0);
  });

  test('Fotos werden verkleinert und verlieren den Aufnahmeort', () {
    final source = img.Image(width: 2000, height: 1000);
    source.exif.gpsIfd['GPSLatitudeRef'] = 'N';
    source.exif.imageIfd['Make'] = 'Testkamera';
    final jpeg = img.encodeJpg(source);
    expect(img.decodeJpg(jpeg)!.exif.isEmpty, isFalse);

    final result = img.decodeJpg(preparePhoto(jpeg))!;
    expect((result.width, result.height), (1200, 600));
    expect(result.exif.isEmpty, isTrue);
    expect(
      () => preparePhoto(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<AppException>()),
    );
  });

  group('Demo', () {
    late DemoRepository repo;
    setUp(() async {
      repo = DemoRepository();
      await repo.signIn(demoEmail, demoPassword);
    });
    const spot = GeoPoint(51.34, 12.36);

    test('lehnt einen zweiten Baum im 3-m-Umkreis ab', () async {
      await repo.createTree(_tree(spot));
      await expectLater(
        repo.createTree(_tree(const GeoPoint(51.34001, 12.36))),
        throwsA(isA<AppException>()),
      );
      expect(await repo.treesNear(spot, 50), hasLength(1));
    });

    test('ersetzt die eigene Bewertung statt eine zweite anzulegen', () async {
      final id = await repo.createTree(_tree(spot));
      await repo.rateTree(id, Condition.dead, 'kahl');
      final details = await repo.loadDetails(id);
      expect(details.ratings.single.condition, Condition.dead);
    });

    test('Kontolöschung anonymisiert Beiträge', () async {
      final id = await repo.createTree(_tree(spot));
      await repo.deleteAccount();
      expect((await repo.treesNear(spot, 50)).single.createdBy, deletedAccountName);
      expect((await repo.loadDetails(id)).ratings.single.author, deletedAccountName);
      await expectLater(
        repo.signIn(demoEmail, demoPassword),
        throwsA(isA<AppException>()),
      );
    });
  });
}
