enum AnilistStatus {
  current('CURRENT'),
  completed('COMPLETED'),
  planning('PLANNING'),
  paused('PAUSED');

  final String value;
  const AnilistStatus(this.value);
}
