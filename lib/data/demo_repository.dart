import 'dart:math' as math;
import 'dart:typed_data';

import '../config.dart';
import '../domain/models.dart';
import 'repository.dart';

const demoEmail = 'demo@example.de';
const demoPassword = 'baum1234';

class _User {
  _User(this.id, this.pseudonym, this.email, this.password);
  final String id;
  String pseudonym;
  final String email;
  String password;
  UserProfile get profile => UserProfile(id: id, pseudonym: pseudonym, email: email);
}

class _Rating {
  _Rating(this.user, this.condition, this.comment, this.date);
  _User? user;
  Condition condition;
  String comment;
  DateTime date;
}

class _Tree {
  _Tree(this.id, this.data, this.user, this.createdAt);
  final String id;
  final NewTree data;
  _User? user;
  final DateTime createdAt;
  final ratings = <_Rating>[];
  final photos = <Uint8List>[];
}

/// Beispieldaten im Arbeitsspeicher. Nach dem Neuladen ist alles zurückgesetzt.
class DemoRepository implements Repository {
  DemoRepository() {
    final demo = _addUser('Demo-Baumfreund', demoEmail, demoPassword);
    assert(demo.id == 'u0');
    for (final (i, (species, x, y, crown, condition, author, comment)) in _seed.indexed) {
      final user =
          _users.where((u) => u.pseudonym == author).firstOrNull ??
          _addUser(author, '$author@example.invalid', '');
      final date = DateTime(2026, 9, 1 + i);
      final tree = _Tree(
        't${_trees.length}',
        NewTree(
          species: species,
          position: _offset(x, y),
          crownDiameterM: crown,
          trunkGirthCm: 60 + (i * 37) % 180,
          condition: Condition.values[condition],
          comment: comment,
        ),
        user,
        date,
      );
      tree.ratings.add(_Rating(user, Condition.values[condition], comment, date));
      _trees.add(tree);
    }
  }

  static const _seed = [
    ('Stieleiche', -60, -40, 18, 0, 'Eichhorn', ''),
    ('Winterlinde', -20, -75, 12, 1, 'Linde42', 'Unterer Ast an der Wegseite trocken.'),
    (
      'Rosskastanie',
      40,
      -50,
      14,
      2,
      'Kastanienkind',
      'Blätter schon im August braun, vermutlich Miniermotte.',
    ),
    ('Platane', 95, -10, 16, 0, 'Eichhorn', ''),
    ('Bergahorn', -105, 20, 11, 1, 'Waldläuferin', ''),
    ('Sandbirke', -40, 40, 7, 3, 'Linde42', 'Krone zur Hälfte kahl.'),
    ('Hainbuche', 10, 18, 8, 0, 'Waldläuferin', ''),
    ('Spitzahorn', 60, 62, 10, 1, 'Kastanienkind', ''),
    (
      'Gemeine Esche',
      -82,
      92,
      12,
      4,
      'Eichhorn',
      'Kein Austrieb dieses Jahr. Eschentriebsterben?',
    ),
    ('Winterlinde', 125, 50, 12, 0, 'Linde42', ''),
    ('Robinie', 20, 112, 9, 2, 'Waldläuferin', 'Rinde am Stammfuß beschädigt.'),
  ];

  static GeoPoint _offset(num eastM, num southM) => GeoPoint(
    Config.startLat - southM / 110540,
    Config.startLon + eastM / (111320 * math.cos(Config.startLat * math.pi / 180)),
  );

  final _users = <_User>[];
  final _trees = <_Tree>[];
  _User? _current;
  int _nextUserId = 0;

  _User _addUser(String pseudonym, String email, String password) {
    final user = _User('u${_nextUserId++}', pseudonym, email, password);
    _users.add(user);
    return user;
  }

  _User get _me => _current ?? (throw const AppException('Bitte logge dich ein.'));
  _Tree _tree(String id) => _trees.firstWhere((t) => t.id == id);

  void _requireFree(String pseudonym, {_User? except}) {
    if (_users.any(
      (u) => u != except && u.pseudonym.toLowerCase() == pseudonym.toLowerCase(),
    )) {
      throw const AppException('Dieses Pseudonym ist vergeben.');
    }
  }

  @override
  bool get isDemo => true;

  @override
  Future<UserProfile?> restoreSession() async => _current?.profile;

  @override
  Future<UserProfile> signIn(String email, String password) async {
    final user = _users
        .where((u) => u.email == email.trim().toLowerCase() && u.password == password)
        .firstOrNull;
    if (user == null || password.isEmpty) {
      throw const AppException('E-Mail oder Kennwort stimmt nicht.');
    }
    return (_current = user).profile;
  }

  @override
  Future<UserProfile?> signUp(String pseudonym, String email, String password) async {
    final mail = email.trim().toLowerCase();
    if (_users.any((u) => u.email == mail)) {
      throw const AppException('Mit dieser E-Mail gibt es schon ein Konto.');
    }
    _requireFree(pseudonym.trim());
    return (_current = _addUser(pseudonym.trim(), mail, password)).profile;
  }

  @override
  Future<void> signOut() async => _current = null;

  @override
  Future<UserProfile> changePseudonym(String pseudonym) async {
    _requireFree(pseudonym.trim(), except: _me);
    _me.pseudonym = pseudonym.trim();
    return _me.profile;
  }

  @override
  Future<void> changePassword(String current, String next) async {
    if (_me.password != current) {
      throw const AppException('Das aktuelle Kennwort stimmt nicht.');
    }
    _me.password = next;
  }

  @override
  Future<void> deleteAccount() async {
    final me = _me;
    for (final tree in _trees) {
      if (tree.user == me) tree.user = null;
      for (final rating in tree.ratings) {
        if (rating.user == me) rating.user = null;
      }
    }
    _users.remove(me);
    _current = null;
  }

  @override
  Future<UserStats> loadStats() async => UserStats(
    trees: _trees.where((t) => t.user == _me).length,
    ratings: _trees.expand((t) => t.ratings).where((r) => r.user == _me).length,
  );

  @override
  Future<List<Tree>> treesNear(GeoPoint center, double radiusM) async {
    final found = [
      for (final t in _trees)
        if (t.data.position.distanceTo(center) <= radiusM)
          Tree(
            id: t.id,
            species: t.data.species,
            position: t.data.position,
            crownDiameterM: t.data.crownDiameterM ?? 6,
            trunkGirthCm: t.data.trunkGirthCm,
            createdBy: t.user?.pseudonym ?? deletedAccountName,
            createdAt: t.createdAt,
            averageCondition:
                t.ratings.fold(0, (sum, r) => sum + r.condition.index) / t.ratings.length,
            ratingCount: t.ratings.length,
          ),
    ];
    return found..sort(
      (a, b) => a.position.distanceTo(center).compareTo(b.position.distanceTo(center)),
    );
  }

  @override
  Future<TreeDetails> loadDetails(String treeId) async {
    final tree = _tree(treeId);
    final ratings = [
      for (final r in tree.ratings)
        Rating(
          author: r.user?.pseudonym ?? deletedAccountName,
          condition: r.condition,
          comment: r.comment,
          date: r.date,
          isMine: r.user != null && r.user == _current,
        ),
    ]..sort((a, b) => b.date.compareTo(a.date));
    return TreeDetails(
      ratings: ratings,
      photos: [for (final bytes in tree.photos) TreePhoto(bytes: bytes)],
    );
  }

  @override
  Future<String> createTree(NewTree tree) async {
    if (_trees.any((t) => t.data.position.distanceTo(tree.position) <= 3)) {
      throw const AppException(duplicateTreeMessage);
    }
    final now = DateTime.now();
    final entry = _Tree('t${_trees.length}', tree, _me, now);
    entry.ratings.add(_Rating(_me, tree.condition, tree.comment.trim(), now));
    _trees.add(entry);
    return entry.id;
  }

  @override
  Future<void> rateTree(String treeId, Condition condition, String comment) async {
    final ratings = _tree(treeId).ratings;
    final mine = ratings.where((r) => r.user == _me).firstOrNull;
    if (mine == null) {
      ratings.add(_Rating(_me, condition, comment.trim(), DateTime.now()));
    } else {
      mine
        ..condition = condition
        ..comment = comment.trim()
        ..date = DateTime.now();
    }
  }

  @override
  Future<void> addPhoto(String treeId, Uint8List jpeg) async {
    final photos = _tree(treeId).photos;
    if (photos.length >= 10) throw const AppException(tooManyPhotosMessage);
    photos.add(jpeg);
  }

  @override
  Future<void> sendFeedback(
    FeedbackKind kind,
    String message, {
    String? category,
    String? treeId,
  }) async {}

  @override
  Future<void> sendCareRequest({
    required String treeId,
    required String postcode,
    required String problem,
    required String contact,
  }) async {}
}
