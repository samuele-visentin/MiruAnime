enum MalStatus {
  current('watching'),
  completed('completed'),
  planning('plan_to_watch'),
  paused('on_hold');

  final String value;
  const MalStatus(this.value);
}
