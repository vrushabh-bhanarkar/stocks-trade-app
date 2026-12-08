import 'package:flutter/material.dart';

/// Gradient monogram badge for a stock ticker.
class StockAvatar extends StatelessWidget {
  const StockAvatar({
    super.key,
    required this.symbol,
    this.size = 38,
  });

  final String symbol;
  final double size;

  static const List<Color> _palette = <Color>[
    Color(0xFF38BDF8),
    Color(0xFF00E589),
    Color(0xFF818CF8),
    Color(0xFFF59E0B),
    Color(0xFF2DD4BF),
    Color(0xFFF472B6),
    Color(0xFF60A5FA),
    Color(0xFFA78BFA),
  ];

  @override
  Widget build(BuildContext context) {
    final hash = symbol.codeUnits.fold<int>(0, (acc, c) => acc + c);
    final color = _palette[hash % _palette.length];
    final label = symbol.length >= 2 ? symbol.substring(0, 2) : symbol;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            color.withValues(alpha: 0.24),
            color.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
