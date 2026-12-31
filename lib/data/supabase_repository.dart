import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/models.dart';
import 'repository.dart';

const _bucket = 'tree-photos';

class SupabaseRepository implements Repository {
  SupabaseRepository(this._client);
  final SupabaseClient _client;

  User get _user =>
      _client.auth.currentUser ?? (throw const AppException('Bitte logge dich ein.'));

  @override
  bool get isDemo => false;

  @override
  Future<UserProfile?> restoreSession() => _guard(() async {
    if (_client.auth.currentSession == null) return null;
    try {
      return await _loadProfile();
    } on AuthException {
      // Sitzung abgelaufen oder widerrufen: zurück zum Login.
      await _client.auth.signOut(scope: SignOutScope.local);
      return null;
    }
  });

  Future<UserProfile?> _loadProfile() async {
    final user = _user;
    final row = await _client
        .from('profiles')
        .select('pseudonym')
        .eq('id', user.id)
        .maybeSingle();
    if (row == null) {
      // Konto wurde auf einem anderen Gerät gelöscht.
      await _client.auth.signOut(scope: SignOutScope.local);
      return null;
    }
    return UserProfile(
      id: user.id,
      pseudonym: row['pseudonym'] as String,
      email: user.email ?? '',
    );
  }

  Future<UserProfile> _requireProfile() async =>
      await _loadProfile() ??
      (throw const AppException('Dieses Konto gibt es nicht mehr.'));

  @override
  Future<UserProfile> signIn(String email, String password) => _guard(() async {
    await _client.auth.signInWithPassword(email: email.trim(), password: password);
    return _requireProfile();
  });

  @override
  Future<UserProfile?> signUp(String pseudonym, String email, String password) =>
      _guard(() async {
        final name = pseudonym.trim();
        final free = await _client.rpc<bool>(
          'pseudonym_available',
          params: {'p_pseudonym': name},
        );
        if (!free) throw const AppException('Dieses Pseudonym ist vergeben.');
        final response = await _client.auth.signUp(
          email: email.trim(),
          password: password,
          data: {'pseudonym': name},
        );
        return response.session == null ? null : _requireProfile();
      });

  @override
  Future<void> signOut() => _guard(() => _client.auth.signOut(scope: SignOutScope.local));

  @override
  Future<UserProfile> changePseudonym(String pseudonym) => _guard(() async {
    await _client
        .from('profiles')
        .update({'pseudonym': pseudonym.trim()})
        .eq('id', _user.id);
    return _requireProfile();
  });

  @override
  Future<void> changePassword(String current, String next) => _guard(() async {
    try {
      await _client.auth.signInWithPassword(email: _user.email, password: current);
    } on AuthException catch (e) {
      if (e.code != 'invalid_credentials') rethrow;
      throw const AppException('Das aktuelle Kennwort stimmt nicht.');
    }
    await _client.auth.updateUser(UserAttributes(password: next));
  });

  @override
  Future<void> deleteAccount() => _guard(() async {
    await _client.rpc<void>('delete_account');
    await _client.auth.signOut(scope: SignOutScope.local);
  });

  @override
  Future<UserStats> loadStats() => _guard(() async {
    final (trees, ratings) = await (
      _client.from('trees').count().eq('created_by', _user.id),
      _client.from('ratings').count().eq('user_id', _user.id),
    ).wait;
    return UserStats(trees: trees, ratings: ratings);
  });

  @override
  Future<List<Tree>> treesNear(GeoPoint center, double radiusM) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'trees_nearby',
      params: {'p_lat': center.lat, 'p_lon': center.lon, 'p_radius_m': radiusM},
    );
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        Tree(
          id: row['id'] as String,
          species: row['species'] as String,
          position: GeoPoint(
            (row['lat'] as num).toDouble(),
            (row['lon'] as num).toDouble(),
          ),
          crownDiameterM: row['crown_diameter_m'] as int,
          trunkGirthCm: row['trunk_girth_cm'] as int?,
          createdBy: row['created_by_name'] as String? ?? deletedAccountName,
          createdAt: DateTime.parse(row['created_at'] as String),
          averageCondition: (row['avg_condition'] as num?)?.toDouble(),
          ratingCount: row['rating_count'] as int,
        ),
    ];
  });

  @override
  Future<TreeDetails> loadDetails(String treeId) => _guard(() async {
    final (ratings, photos) = await (
      _client
          .from('ratings')
          .select('user_id, condition, comment, updated_at, profiles(pseudonym)')
          .eq('tree_id', treeId)
          .order('updated_at', ascending: false)
          .limit(100),
      _client.from('photos').select('path').eq('tree_id', treeId).order('created_at'),
    ).wait;
    final storage = _client.storage.from(_bucket);
    return TreeDetails(
      ratings: [
        for (final row in ratings)
          Rating(
            author:
                (row['profiles'] as Map<String, dynamic>?)?['pseudonym'] as String? ??
                deletedAccountName,
            condition: Condition.values[row['condition'] as int],
            comment: row['comment'] as String,
            date: DateTime.parse(row['updated_at'] as String),
            isMine: row['user_id'] == _client.auth.currentUser?.id,
          ),
      ],
      photos: [
        for (final row in photos)
          TreePhoto(url: storage.getPublicUrl(row['path'] as String)),
      ],
    );
  });

  @override
  Future<String> createTree(NewTree tree) => _guard(
    () => _client.rpc<String>(
      'create_tree',
      params: {
        'p_species': tree.species,
        'p_lat': tree.position.lat,
        'p_lon': tree.position.lon,
        'p_crown_diameter_m': tree.crownDiameterM,
        'p_trunk_girth_cm': tree.trunkGirthCm,
        'p_condition': tree.condition.index,
        'p_comment': tree.comment,
      },
    ),
  );

  @override
  Future<void> rateTree(String treeId, Condition condition, String comment) => _guard(
    () => _client.rpc<void>(
      'rate_tree',
      params: {'p_tree_id': treeId, 'p_condition': condition.index, 'p_comment': comment},
    ),
  );

  @override
  Future<void> addPhoto(String treeId, Uint8List jpeg) => _guard(() async {
    // Erst die Zeile, dann die Datei: Die Speicherregel verlangt eine eigene Zeile.
    final path = '$treeId/${_uuid()}.jpg';
    await _client.from('photos').insert({'tree_id': treeId, 'path': path});
    try {
      await _client.storage
          .from(_bucket)
          .uploadBinary(
            path,
            jpeg,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              cacheControl: '31536000',
            ),
          );
    } catch (_) {
      await _client.from('photos').delete().eq('path', path);
      rethrow;
    }
  });

  @override
  Future<void> sendFeedback(
    FeedbackKind kind,
    String message, {
    String? category,
    String? treeId,
  }) => _guard(
    () => _client.from('feedback').insert({
      'kind': kind.name,
      'message': message.trim(),
      'category': category,
      'tree_id': treeId,
    }),
  );

  @override
  Future<void> sendCareRequest({
    required String treeId,
    required String postcode,
    required String problem,
    required String contact,
  }) => _guard(
    () => _client.from('care_requests').insert({
      'tree_id': treeId,
      'postcode': postcode,
      'problem': problem,
      'contact': contact,
    }),
  );

  static String _uuid() {
    final random = Random.secure();
    final b = List.generate(16, (_) => random.nextInt(256));
    b[6] = b[6] & 0x0f | 0x40;
    b[8] = b[8] & 0x3f | 0x80;
    final hex = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  /// Übersetzt technische Fehler in Meldungen für Nutzer.
  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AppException {
      rethrow;
    } on ParallelWaitError catch (e) {
      final errors = e.errors as (AsyncError?, AsyncError?);
      throw _translate((errors.$1 ?? errors.$2)!.error);
    } catch (e) {
      throw _translate(e);
    }
  }

  static AppException _translate(Object error) => AppException(switch (error) {
    AuthException(code: 'invalid_credentials') => 'E-Mail oder Kennwort stimmt nicht.',
    AuthException(code: 'user_already_exists' || 'email_exists') =>
      'Mit dieser E-Mail gibt es schon ein Konto.',
    AuthException(code: 'email_not_confirmed') =>
      'Bestätige zuerst deine E-Mail-Adresse über den Link in der E-Mail.',
    AuthException(code: 'weak_password') => 'Dieses Kennwort ist zu schwach.',
    AuthException(code: 'same_password') =>
      'Das neue Kennwort muss sich vom aktuellen unterscheiden.',
    AuthException(code: 'over_request_rate_limit' || 'over_email_send_rate_limit') =>
      'Zu viele Versuche. Warte kurz und versuche es erneut.',
    PostgrestException(code: '23505') => 'Dieses Pseudonym ist vergeben.',
    PostgrestException(message: 'duplicate_tree') => duplicateTreeMessage,
    PostgrestException(message: 'too_many_photos') => tooManyPhotosMessage,
    _ => 'Das hat nicht geklappt. Prüfe deine Verbindung und versuche es erneut.',
  });
}
