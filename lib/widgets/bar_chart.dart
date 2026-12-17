import 'package:flutter/material.dart';
import 'package:marketplace_app/theme/palette.dart';

/// Bar chart with a fixed 0-200 scale and gridlines, matching the admin overview.
class BarChart extends StatelessWidget {
  const BarChart({
    super.key,
    required this.labels,
    required this.values,
    this.scaleMax = 200,
  });

  final List<String> labels;
  final List<int> values;
  final int scaleMax;

  static const _plot = 200.0;
  static const _axis = 26.0;
  static const _gutter = 40.0;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return SizedBox(
      height: _plot + _axis,
      child: Stack(
        children: [
          for (final v in const [200, 150, 100, 50, 0]) ...[
            Positioned(
              left: 0,
              width: _gutter - 6,
              top: _plot - (v / scaleMax) * _plot - 8,
              child: Text(
                '$v',
                textAlign: TextAlign.right,
                style: TextStyle(color: p.muted, fontSize: 12),
              ),
            ),
            Positioned(
              left: _gutter,
              right: 0,
              top: _plot - (v / scaleMax) * _plot,
              child: Container(height: 1, color: p.sep),
            ),
          ],
          Positioned(
            left: _gutter,
            right: 0,
            top: 0,
            height: _plot,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final v in values)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Container(
                        height: (v / scaleMax).clamp(0.0, 1.0) * _plot,
                        decoration: BoxDecoration(
                          color: p.blue,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            left: _gutter,
            right: 0,
            bottom: 0,
            child: Row(
              children: [
                for (final l in labels)
                  Expanded(
                    child: Text(
                      l,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.muted, fontSize: 13),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
