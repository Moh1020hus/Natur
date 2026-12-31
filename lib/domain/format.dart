String formatDistance(double meters) => meters < 1000
    ? '${meters.round()} m'
    : '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';

String formatDate(DateTime date) {
  final d = date.toLocal();
  return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
}

String formatCoordinate(double value) => value.toStringAsFixed(5).replaceAll('.', ',');

String countLabel(int n, String one, String many) => '$n ${n == 1 ? one : many}';
