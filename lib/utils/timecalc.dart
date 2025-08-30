import 'dart:math';
import 'package:zerue_app/models/shift.dart';
import 'package:zerue_app/models/workday.dart';

Totals calculateWorkdayTotals({
  required List<Event> events,
  required Shift shift,
  required int precallMinutes,
  required int mealMinutes,
}) {
  if (events.isEmpty) {
    return Totals();
  }

  events.sort((a, b) => a.ts.compareTo(b.ts));
  
  final inEvent = events.cast<Event?>().firstWhere((e) => e!.kind == 'IN', orElse: () => null);
  final outEvent = events.cast<Event?>().lastWhere((e) => e!.kind == 'OUT', orElse: () => null);

  if (inEvent == null || outEvent == null) {
    return Totals(); // Not a complete workday yet
  }

  // 1. Calculate total worked minutes
  int workedMin = (outEvent.ts.seconds - inEvent.ts.seconds) ~/ 60;
  
  // Handle meal breaks. If not explicitly clocked, use the provided mealMinutes.
  final mealStartEvent = events.cast<Event?>().firstWhere((e) => e!.kind == 'MEAL_START', orElse: () => null);
  final mealEndEvent = events.cast<Event?>().lastWhere((e) => e!.kind == 'MEAL_END', orElse: () => null);
  
  if (mealStartEvent != null && mealEndEvent != null) {
    workedMin -= (mealEndEvent.ts.seconds - mealStartEvent.ts.seconds) ~/ 60;
  } else {
    workedMin -= mealMinutes;
  }
  
  workedMin = max(0, workedMin); // Ensure it's not negative

  // Apply rounding to the end time *before* calculating overtime
  if (shift.roundingMinutesEnd > 0) {
    int remainder = workedMin % shift.roundingMinutesEnd;
    if (remainder != 0) {
      workedMin += shift.roundingMinutesEnd - remainder;
    }
  }

  // 2. Define base minutes
  final int baseMin = (shift.baseHours * 60).toInt() + precallMinutes;

  // 3. Distribute minutes into banks
  int bank1xMin = min(workedMin, baseMin);
  int bank15Min = max(0, workedMin - baseMin);

  // 4. Calculate compensated overtime
  final double comp15Min = bank15Min * shift.overrunMultiplier;

  // 5. Calculate debt
  final int debtMin = max(0, baseMin - workedMin);

  return Totals(
    workedMin: workedMin,
    baseMin: baseMin,
    bank1xMin: bank1xMin,
    bank15Min: bank15Min,
    comp15Min: comp15Min,
    debtMin: debtMin,
  );
}
