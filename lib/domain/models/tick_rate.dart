/// Configurable mock market feed emission rates.
enum FeedTickRate {
  paused(
    label: 'Paused',
    shortLabel: '0/s',
    ticksPerStockPerSecond: 0,
    description: 'Feed paused',
  ),
  normal(
    label: 'Normal',
    shortLabel: '10/s',
    ticksPerStockPerSecond: 1,
    description: '1 tick/s per stock (10/s total)',
  ),
  fast(
    label: 'Fast',
    shortLabel: '20/s',
    ticksPerStockPerSecond: 2,
    description: '2 ticks/s per stock (20/s total)',
  ),
  stress(
    label: 'Stress',
    shortLabel: '50/s',
    ticksPerStockPerSecond: 5,
    description: '5 ticks/s per stock (50/s total)',
  ),
  extreme(
    label: 'Extreme',
    shortLabel: '100/s',
    ticksPerStockPerSecond: 10,
    description: '10 ticks/s per stock (100/s total)',
  );

  const FeedTickRate({
    required this.label,
    required this.shortLabel,
    required this.ticksPerStockPerSecond,
    required this.description,
  });

  final String label;
  final String shortLabel;
  final int ticksPerStockPerSecond;
  final String description;

  int get totalTicksPerSecond => ticksPerStockPerSecond * 10;
}
