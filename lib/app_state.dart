import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'data/location.dart';
import 'data/repository.dart';
import 'domain/models.dart';

/// Gemeinsamer Zustand: angemeldetes Konto, geladene Bäume, Standort.
class AppState extends ChangeNotifier {
  AppState(this.repository, this.location);
  final Repository repository;
  final LocationService location;

  static const _languageKey = 'language';

  /// Selbst gewählte Sprache. Null heißt: Sprache des Geräts.
  String? language;

  Future<void> restoreLanguage() async {
    language = (await SharedPreferences.getInstance()).getString(_languageKey);
  }

  Future<void> setLanguage(String value) async {
    language = value;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString(_languageKey, value);
  }

  UserProfile? user;
  UserStats? stats;
  LocationFix? fix;

  GeoPoint center = const GeoPoint(Config.startLat, Config.startLon);
  double radiusM = 500;
  List<Tree> trees = const [];
  bool loadingTrees = false;
  String? treesError;
  int _loadId = 0;

  /// Referenz für Entfernungen: eigener Standort, sonst Kartenmitte.
  GeoPoint get reference => fix?.position ?? center;

  void setUser(UserProfile? value) {
    user = value;
    if (value == null) {
      stats = null;
      fix = null;
      trees = const [];
      treesError = null;
    }
    notifyListeners();
  }

  Future<LocationFix> locate() async => setFix(await location.locate());

  LocationFix setFix(LocationFix value) {
    fix = value;
    notifyListeners();
    return value;
  }

  Future<void> loadTrees({GeoPoint? around, double? radius}) async {
    center = around ?? center;
    radiusM = radius ?? radiusM;
    final id = ++_loadId;
    loadingTrees = true;
    treesError = null;
    notifyListeners();
    try {
      final result = await repository.treesNear(center, radiusM);
      // Eine neuere Anfrage läuft schon: veraltetes Ergebnis verwerfen.
      if (id != _loadId || user == null) return;
      trees = result;
    } on AppException catch (e) {
      if (id != _loadId) return;
      treesError = e.message;
    }
    loadingTrees = false;
    notifyListeners();
  }

  Future<void> loadStats() async {
    try {
      stats = await repository.loadStats();
      notifyListeners();
    } on AppException {
      // Zähler sind nebensächlich und bleiben bei Fehlern einfach leer.
    }
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  /// Baut das Widget bei Änderungen neu.
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Für Ereignisse, ohne Neuaufbau.
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
