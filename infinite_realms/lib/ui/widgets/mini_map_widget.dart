import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class MiniMapWidget extends StatelessWidget {
  final List<List<Color>> tileColors;
  final double facingAngle;
  final String biomeName;
  final int tileX;
  final int tileY;

  const MiniMapWidget({
    super.key,
    required this.tileColors,
    required this.facingAngle,
    required this.biomeName,
    required this.tileX,
    required this.tileY,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          width: 118,
          height: 118,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF0A111D),
            border: Border.all(color: AppTheme.accentGold, width: 2.2),
            boxShadow: const [
              BoxShadow(
                color: Colors.black87,
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: ClipOval(
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _CircularRadarPainter(
                      tileColors: tileColors,
                      facingAngle: facingAngle,
                    ),
                  ),
                ),
                const Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Text(
                      'N',
                      style: TextStyle(
                        color: AppTheme.accentGold,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        shadows: [
                          Shadow(color: Colors.black, blurRadius: 3),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.panelDark,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderGold),
            boxShadow: const [
              BoxShadow(
                color: Colors.black54,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.park,
                size: 12,
                color: AppTheme.staminaGreen,
              ),
              const SizedBox(width: 4),
              Text(
                '$biomeName ($tileX, $tileY)',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CircularRadarPainter extends CustomPainter {
  final List<List<Color>> tileColors;
  final double facingAngle;

  const _CircularRadarPainter({
    required this.tileColors,
    required this.facingAngle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (tileColors.isEmpty) return;
    final int rows = tileColors.length;
    final int cols = tileColors[0].length;
    final double cellW = size.width / cols;
    final double cellH = size.height / rows;
    final Paint paint = Paint()..style = PaintingStyle.fill;

    for (int y = 0; y < rows; y++) {
      for (int x = 0; x < cols; x++) {
        paint.color = tileColors[y][x];
        canvas.drawRect(
          Rect.fromLTWH(x * cellW, y * cellH, cellW + 0.5, cellH + 0.5),
          paint,
        );
      }
    }

    final Offset center = Offset(size.width * 0.5, size.height * 0.5);

    final Paint ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, size.width * 0.24, ringPaint);
    canvas.drawCircle(center, size.width * 0.42, ringPaint);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(facingAngle);

    final Path chevron = Path()
      ..moveTo(7.5, 0)
      ..lineTo(-5.5, -5.0)
      ..lineTo(-3.0, 0)
      ..lineTo(-5.5, 5.0)
      ..close();

    canvas.drawPath(
      chevron,
      Paint()..color = Colors.white,
    );
    canvas.drawPath(
      chevron,
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CircularRadarPainter oldDelegate) => true;
}