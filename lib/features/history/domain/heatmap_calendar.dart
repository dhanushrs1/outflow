import '../../../core/utils/date_period.dart';
import '../../expenses/domain/expense_ledger.dart';

class SpendingThresholds {
  const SpendingThresholds({
    this.level1Max = 25000,
    this.level2Max = 50000,
    this.level3Max = 100000,
  });
  final int level1Max;
  final int level2Max;
  final int level3Max;
  bool get isValid =>
      level1Max > 0 && level2Max > level1Max && level3Max > level2Max;
  int intensity(int paise) => paise <= 0
      ? 0
      : paise <= level1Max
      ? 1
      : paise <= level2Max
      ? 2
      : paise <= level3Max
      ? 3
      : 4;
}

const spendingThresholds = SpendingThresholds();

class HeatmapCalendar {
  HeatmapCalendar(DateTime now) {
    today = calendarDate(now);
    final previousMonthLength = DateTime(
      today.year - 1,
      today.month + 1,
      0,
    ).day;
    final anniversary = DateTime(
      today.year - 1,
      today.month,
      today.day > previousMonthLength ? previousMonthLength : today.day,
    );
    range = CalendarRange(shiftDate(anniversary, 1), today);
    firstMonday = shiftDate(range.start, 1 - range.start.weekday);
    final lastSunday = shiftDate(today, 7 - today.weekday);
    weeks = List.unmodifiable([
      for (
        var monday = firstMonday;
        !monday.isAfter(lastSunday);
        monday = shiftDate(monday, 7)
      )
        List<DateTime>.unmodifiable(
          List.generate(7, (index) => shiftDate(monday, index)),
        ),
    ]);
  }
  late final DateTime today;
  late final CalendarRange range;
  late final DateTime firstMonday;
  late final List<List<DateTime>> weeks;
}
