import 'dart:math';
import 'package:zerue_app/models/ruleset.dart';
import 'package:zerue_app/models/workday.dart';

Totals computeTotals(List<Event> events, RuleSet rules) {
  if (events.isEmpty) {
    return Totals();
  }

  events.sort((a, b) => a.ts.compareTo(b.ts));

  Event? inEvent = events.cast<Event?>().firstWhere((e) => e!.kind == 'IN', orElse: () => null);
  Event? outEvent = events.cast<Event?>().lastWhere((e) => e!.kind == 'OUT', orElse: () => null);


  if (inEvent == null || outEvent == null) {
    return Totals();
  }

  int workedSeconds = outEvent.ts.seconds - inEvent.ts.seconds;

  List<Event> mealEvents = events.where((e) => e.kind.startsWith('MEAL')).toList();
  for (int i = 0; i < mealEvents.length; i += 2) {
    if (i + 1 < mealEvents.length &&
        mealEvents[i].kind == 'MEAL_START' &&
        mealEvents[i + 1].kind == 'MEAL_END') {
      workedSeconds -= (mealEvents[i + 1].ts.seconds - mealEvents[i].ts.seconds);
    }
  }

  int workedMinutes = (workedSeconds / 60).ceil();

  if (rules.roundingMinutes > 0) {
    workedMinutes = (workedMinutes / rules.roundingMinutes).ceil() * rules.roundingMinutes;
  }

  int baseMin = (rules.baseHours * 60).toInt();
  int debtMin = max(0, baseMin - workedMinutes);

  int extra1Min = 0;
  int extra2Min = 0;

  if (rules.overtimeTiers.isNotEmpty) {
    int overtimeMinutes = max(0, workedMinutes - baseMin);
    var tier1 = rules.overtimeTiers[0];
    var tier2 = rules.overtimeTiers.length > 1 ? rules.overtimeTiers[1] : null;

    if (tier2 != null) {
      int tier1Minutes = ((tier1.gtHours - rules.baseHours) * 60).toInt();
      int tier2Minutes = ((tier2.gtHours - rules.baseHours) * 60).toInt();

      extra1Min = min(overtimeMinutes, tier2Minutes - tier1Minutes);
      extra2Min = max(0, overtimeMinutes - (tier2Minutes - tier1Minutes));
    } else {
      extra1Min = overtimeMinutes;
    }
  }

  return Totals(
    workedMin: workedMinutes,
    baseMin: baseMin,
    extra1Min: extra1Min,
    extra2Min: extra2Min,
    debtMin: debtMin,
  );
}
