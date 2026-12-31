import 'dart:typed_data';

import '../domain/models.dart';

/// Fehler mit einer Meldung, die Nutzer direkt sehen dürfen.
class AppException implements Exception {
  const AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Einzige Schnittstelle zwischen Oberfläche und Backend. Ein späteres
/// Spring-Boot-Backend braucht nur eine weitere Implementierung.
abstract interface class Repository {
  bool get isDemo;

  /// Stellt eine bestehende Sitzung wieder her, falls vorhanden.
  Future<UserProfile?> restoreSession();
  Future<UserProfile> signIn(String email, String password);

  /// Null bedeutet: Konto angelegt, die E-Mail-Adresse muss noch bestätigt werden.
  Future<UserProfile?> signUp(String pseudonym, String email, String password);
  Future<void> signOut();
  Future<UserProfile> changePseudonym(String pseudonym);
  Future<void> changePassword(String current, String next);
  Future<void> deleteAccount();
  Future<UserStats> loadStats();

  /// Nach Entfernung sortiert, nächster Baum zuerst.
  Future<List<Tree>> treesNear(GeoPoint center, double radiusM);
  Future<TreeDetails> loadDetails(String treeId);
  Future<String> createTree(NewTree tree);
  Future<void> rateTree(String treeId, Condition condition, String comment);

  /// [jpeg] muss bereits verkleinert und von Metadaten befreit sein.
  Future<void> addPhoto(String treeId, Uint8List jpeg);
  Future<void> sendFeedback(
    FeedbackKind kind,
    String message, {
    String? category,
    String? treeId,
  });

  /// Anfrage an Baumpflegefirmen. Nur nach ausdrücklicher Einwilligung aufrufen.
  Future<void> sendCareRequest({
    required String treeId,
    required String postcode,
    required String problem,
    required String contact,
  });
}

const duplicateTreeMessage =
    'Im Umkreis von 3 m ist schon ein Baum erfasst. Bewerte ihn auf der Karte, statt ihn neu anzulegen.';
const tooManyPhotosMessage = 'Zu diesem Baum gibt es schon 10 Fotos.';
