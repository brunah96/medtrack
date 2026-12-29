/// Abreviaturas de dia usadas nas prescrições (`Seg`, `Ter`, …).
String medicationWeekdayAbbrev(int weekday) {
  switch (weekday) {
    case DateTime.monday:
      return 'Seg';
    case DateTime.tuesday:
      return 'Ter';
    case DateTime.wednesday:
      return 'Qua';
    case DateTime.thursday:
      return 'Qui';
    case DateTime.friday:
      return 'Sex';
    case DateTime.saturday:
      return 'Sáb';
    case DateTime.sunday:
      return 'Dom';
    default:
      return 'Seg';
  }
}

/// Aceita dias guardados em PT (`Seg`) ou legado EN (`Mon`).
bool prescriptionIncludesToday(List<String> days, int weekday) {
  final pt = medicationWeekdayAbbrev(weekday);
  if (days.contains(pt)) return true;

  const enByPt = {
    'Seg': 'Mon',
    'Ter': 'Tue',
    'Qua': 'Wed',
    'Qui': 'Thu',
    'Sex': 'Fri',
    'Sáb': 'Sat',
    'Dom': 'Sun',
  };
  final en = enByPt[pt];
  return en != null && days.contains(en);
}
