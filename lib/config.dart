/// Build-Konfiguration, gesetzt über `--dart-define` (siehe README).
abstract final class Config {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Öffentlicher Schlüssel (publishable/anon). Darf im Browser sichtbar sein,
  /// der Schutz der Daten liegt in den Datenbankregeln.
  static const supabaseKey = String.fromEnvironment('SUPABASE_KEY');

  /// Ohne Supabase-Zugang läuft die App als Demo mit Beispieldaten im Speicher.
  static const isDemo = supabaseUrl == '' || supabaseKey == '';

  /// basemap.de: amtliche Karte, CC BY 4.0, auch kommerziell nutzbar. Deckt Deutschland ab.
  static const tileUrl = String.fromEnvironment(
    'TILE_URL',
    defaultValue:
        'https://sgx.geodatenzentrum.de/wmts_basemapde/tile/1.0.0/'
        'de_basemapde_web_raster_farbe/default/GLOBAL_WEBMERCATOR/{z}/{y}/{x}.png',
  );
  static const tileAttribution = String.fromEnvironment(
    'TILE_ATTRIBUTION',
    defaultValue: '© GeoBasis-DE / BKG (2026) CC BY 4.0',
  );

  /// Kartenmitte ohne Standortfreigabe (Leipzig, wie im Prototyp).
  static const startLat = 51.3325;
  static const startLon = 12.3570;
}
