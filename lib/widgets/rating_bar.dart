import 'package:flutter/material.dart';

class RatingBar extends StatelessWidget {
  /// Рейтинг за 10-бальною шкалою TMDB (0.0 .. 10.0)
  final double ratingOutOfTen;
  final double starSize;
  final bool showNumeric;

  const RatingBar({
    super.key,
    required this.ratingOutOfTen,
    this.starSize = 16,
    this.showNumeric = true,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = (ratingOutOfTen / 2.0).clamp(0.0, 5.0);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(5, (index) {
          final starValue = index + 1;
          IconData icon;
          if (normalized >= starValue) {
            icon = Icons.star_rounded;
          } else if (normalized >= starValue - 0.5) {
            icon = Icons.star_half_rounded;
          } else {
            icon = Icons.star_outline_rounded;
          }
          return Icon(icon, size: starSize, color: Colors.amber);
        }),
        if (showNumeric) ...[
          const SizedBox(width: 4),
          Text(
            ratingOutOfTen.toStringAsFixed(1),
            style: TextStyle(
              fontSize: starSize * 0.78,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
