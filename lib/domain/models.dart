import 'dart:math' as math;
import 'dart:typed_data';

/// Schadstufen 0–4, angelehnt an die Waldzustandserhebung.
enum Condition {
  vital('Vital', 'Volle Krone, keine sichtbaren Schäden'),
  light('Leicht geschädigt', 'Einzelne trockene Äste oder lichte Stellen'),
  medium('Mittel geschädigt', 'Deutlich lichte Krone, Rindenschäden'),
  severe('Stark geschädigt', 'Große Teile der Krone abgestorben'),
  dead('Abgestorben', 'Kein Austrieb mehr');

  const Condition(this.label, this.description);
  final String label;
  final String description;

  /// Rundet einen Mittelwert auf die nächste Stufe.
  static Condition fromAverage(double average) =>
      values[average.round().clamp(0, values.length - 1)];
}

const otherSpecies = 'Andere';
const speciesOptions = [
  'Winterlinde', 'Sommerlinde', 'Stieleiche', 'Traubeneiche', 'Bergahorn', //
  'Spitzahorn', 'Rosskastanie', 'Platane', 'Hainbuche', 'Gemeine Esche',
  'Sandbirke', 'Robinie', otherSpecies,
];

const maxPhotosPerEntry = 3;
const deletedAccountName = 'Gelöschtes Konto';

class GeoPoint {
  const GeoPoint(this.lat, this.lon);
  final double lat;
  final double lon;

  double distanceTo(GeoPoint other) {
    const earthRadius = 6371008.8;
    double rad(double deg) => deg * math.pi / 180;
    final dLat = rad(other.lat - lat), dLon = rad(other.lon - lon);
    final h =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat)) * math.cos(rad(other.lat)) * math.pow(math.sin(dLon / 2), 2);
    return 2 * earthRadius * math.asin(math.min(1, math.sqrt(h)));
  }
}

class UserProfile {
  const UserProfile({required this.id, required this.pseudonym, required this.email});
  final String id;
  final String pseudonym;
  final String email;
}

class Tree {
  const Tree({
    required this.id,
    required this.species,
    required this.position,
    required this.crownDiameterM,
    required this.trunkGirthCm,
    required this.createdBy,
    required this.createdAt,
    required this.averageCondition,
    required this.ratingCount,
  });
  final String id;
  final String species;
  final GeoPoint position;
  final int crownDiameterM;
  final int? trunkGirthCm;
  final String createdBy;
  final DateTime createdAt;

  /// Null, solange niemand den Baum bewertet hat.
  final double? averageCondition;
  final int ratingCount;

  Condition? get condition =>
      averageCondition == null ? null : Condition.fromAverage(averageCondition!);
}

class Rating {
  const Rating({
    required this.author,
    required this.condition,
    required this.comment,
    required this.date,
    required this.isMine,
  });
  final String author;
  final Condition condition;
  final String comment;
  final DateTime date;
  final bool isMine;
}

/// Foto entweder als URL (Backend) oder als Bytes (Demo).
class TreePhoto {
  const TreePhoto({this.url, this.bytes}) : assert(url != null || bytes != null);
  final String? url;
  final Uint8List? bytes;
}

class TreeDetails {
  const TreeDetails({required this.ratings, required this.photos});
  final List<Rating> ratings;
  final List<TreePhoto> photos;
}

class NewTree {
  const NewTree({
    required this.species,
    required this.position,
    required this.crownDiameterM,
    required this.trunkGirthCm,
    required this.condition,
    required this.comment,
  });
  final String species;
  final GeoPoint position;
  final int? crownDiameterM;
  final int? trunkGirthCm;
  final Condition condition;
  final String comment;
}

enum FeedbackKind { praise, criticism, bug }

class UserStats {
  const UserStats({required this.trees, required this.ratings});
  final int trees;
  final int ratings;
}
