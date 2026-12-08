import 'package:flutter/material.dart';

/// Compact rounded monogram badge for a stock ticker.
class StockAvatar extends StatelessWidget {
  const StockAvatar({
    super.key,
    required this.symbol,
    this.size = 38,
  });

  final String symbol;
  final double size;

  static const List<Color> _palette = <Color>[
    Color(0xFF3B82F6),
    Color(0xFF10B981),
    Color(0xFF8B5CF6),
    Color(0xFFF59E0B),
    Color(0xFF06B6D4),
    Color(0xFFEC4899),
    Color(0xFF6366F1),
    Color(0xFF14B8A6),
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
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
