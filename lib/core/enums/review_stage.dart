enum ReviewStage {
  oneDay,
  threeDays,
  sevenDays,
  thirtyDays,
  sixtyDays,
  ninetyDays,
}

extension ReviewStageExtension on ReviewStage {
  String get displayName {
    switch (this) {
      case ReviewStage.oneDay:
        return '1 Day';
      case ReviewStage.threeDays:
        return '3 Days';
      case ReviewStage.sevenDays:
        return '7 Days';
      case ReviewStage.thirtyDays:
        return '30 Days';
      case ReviewStage.sixtyDays:
        return '60 Days';
      case ReviewStage.ninetyDays:
        return '90 Days';
    }
  }
}
