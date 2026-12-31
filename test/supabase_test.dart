@Tags(['supabase'])
library;

import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:kronendach/data/repository.dart';
import 'package:kronendach/data/supabase_repository.dart';
import 'package:kronendach/domain/models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Läuft gegen ein lokales Supabase, siehe README. Ohne SUPABASE_TEST_KEY übersprungen.
final _key = Platform.environment['SUPABASE_TEST_KEY'];
final _url = Platform.environment['SUPABASE_TEST_URL'] ?? 'http://127.0.0.1:54321';

SupabaseClient _client() => SupabaseClient(
  _url,
  _key!,
  authOptions: const AuthClientOptions(
    authFlowType: AuthFlowType.implicit,
    autoRefreshToken: false,
  ),
);

Matcher _fails(String message) =>
    throwsA(isA<AppException>().having((e) => e.message, 'message', contains(message)));

void main() {
  if (_key == null) {
    test('Supabase', () {}, skip: 'SUPABASE_TEST_KEY fehlt');
    return;
  }
  final run = Random().nextInt(1 << 30).toRadixString(36);
  // Zufälliger Ort, damit Wiederholungen nicht an der Dublettenprüfung scheitern.
  final spot = GeoPoint(48 + Random().nextDouble() * 5, 8 + Random().nextDouble() * 5);
  NewTree tree([GeoPoint? at]) => NewTree(
    species: 'Stieleiche',
    position: at ?? spot,
    crownDiameterM: 12,
    trunkGirthCm: 200,
    condition: Condition.vital,
    comment: 'gesund',
  );

  test('kompletter Ablauf mit zwei Konten', () async {
    final (clientA, clientB) = (_client(), _client());
    final (a, b) = (SupabaseRepository(clientA), SupabaseRepository(clientB));

    final anna = (await a.signUp('Anna-$run', 'anna-$run@example.de', 'geheim123'))!;
    await expectLater(
      b.signUp('ANNA-$run', 'x-$run@example.de', 'geheim123'),
      _fails('Pseudonym ist vergeben'),
    );
    await b.signUp('Ben-$run', 'ben-$run@example.de', 'geheim123');
    await expectLater(b.changePseudonym('anna-$run'), _fails('Pseudonym ist vergeben'));

    final id = await a.createTree(tree());
    await expectLater(b.createTree(tree()), _fails('Umkreis von 3 m'));
    await b.rateTree(id, Condition.severe, 'dürr');
    await b.rateTree(id, Condition.medium, 'licht');

    final found = (await b.treesNear(spot, 100)).single;
    expect(found.averageCondition, 1);
    expect(found.ratingCount, 2);
    expect(found.createdBy, 'Anna-$run');
    expect(found.position.distanceTo(spot), lessThan(0.1));
    expect(await b.treesNear(GeoPoint(spot.lat + 0.01, spot.lon), 100), isEmpty);

    // Foto: hochladen, öffentlich lesen; ohne eigene Zeile gesperrt.
    await a.addPhoto(id, img.encodeJpg(img.Image(width: 20, height: 20)));
    final details = await b.loadDetails(id);
    expect(details.ratings.where((r) => r.isMine).single.comment, 'licht');
    final photo = await http.get(Uri.parse(details.photos.single.url!));
    expect(photo.statusCode, 200);
    expect(photo.headers['content-type'], 'image/jpeg');
    await expectLater(
      clientB.storage
          .from('tree-photos')
          .uploadBinary('$id/frei.jpg', img.encodeJpg(img.Image(width: 2, height: 2))),
      throwsA(isA<StorageException>()),
    );

    // Direkte Schreibzugriffe an den Funktionen vorbei sind gesperrt.
    await expectLater(
      clientB.from('ratings').update({'condition': 4}).eq('tree_id', id),
      throwsA(isA<PostgrestException>()),
    );
    await expectLater(
      clientB.from('trees').delete().eq('id', id),
      throwsA(isA<PostgrestException>()),
    );
    await clientB.from('profiles').update({'pseudonym': 'gehackt'}).eq('id', anna.id);
    await clientB.from('photos').delete().eq('tree_id', id);
    expect((await a.restoreSession())!.pseudonym, 'Anna-$run');
    expect((await a.loadDetails(id)).photos, hasLength(1));

    await a.sendFeedback(FeedbackKind.bug, 'Falsche Art', category: 'X', treeId: id);
    await expectLater(
      clientB.from('feedback').select(),
      throwsA(isA<PostgrestException>()),
    );

    // Anfragen mit Kontaktdaten sieht nur, wer sie gestellt hat.
    await a.sendCareRequest(
      treeId: id,
      postcode: '04109',
      problem: 'Ast hängt über dem Weg',
      contact: '0341 123456',
    );
    final own = await clientA.from('care_requests').select();
    expect(own.single['consent_at'], isNotNull);
    expect(await clientB.from('care_requests').select(), isEmpty);
    await expectLater(
      clientA.from('care_requests').insert({
        'user_id': anna.id,
        'postcode': '04109',
        'problem': 'Ast hängt',
        'contact': '0341 123456',
        'forwarded_to': 'X',
      }),
      throwsA(isA<PostgrestException>()),
    );
    await expectLater(
      clientB.schema('operator').from('care_requests').select(),
      throwsA(isA<PostgrestException>()),
    );

    // Ohne Login ist nichts lesbar.
    final anon = _client();
    await expectLater(anon.from('trees').select(), throwsA(isA<PostgrestException>()));
    await expectLater(
      anon.from('care_requests').select(),
      throwsA(isA<PostgrestException>()),
    );
    await expectLater(
      SupabaseRepository(anon).treesNear(spot, 100),
      throwsA(isA<AppException>()),
    );

    await expectLater(
      a.changePassword('falsch', 'neu12345'),
      _fails('aktuelle Kennwort'),
    );
    await a.changePassword('geheim123', 'neu12345');
    await a.signOut();
    await expectLater(
      a.signIn('anna-$run@example.de', 'geheim123'),
      _fails('stimmt nicht'),
    );
    await a.signIn('anna-$run@example.de', 'neu12345');
    final stats = await a.loadStats();
    expect((stats.trees, stats.ratings), (1, 1));

    await a.deleteAccount();
    await expectLater(
      a.signIn('anna-$run@example.de', 'neu12345'),
      _fails('stimmt nicht'),
    );
    expect((await b.treesNear(spot, 100)).single.createdBy, deletedAccountName);
    expect((await b.loadDetails(id)).photos, hasLength(1));
    await b.deleteAccount();
  });

  test('gleichzeitiges Anlegen erzeugt nur einen Baum', () async {
    final repo = SupabaseRepository(_client());
    await repo.signUp('Cora-$run', 'cora-$run@example.de', 'geheim123');
    final at = GeoPoint(spot.lat, spot.lon + 0.1);
    final results = await Future.wait([
      for (var i = 0; i < 5; i++)
        repo.createTree(tree(at)).then((_) => 1, onError: (_) => 0),
    ]);
    expect(results.reduce((x, y) => x + y), 1);
    await repo.deleteAccount();
  });
}
