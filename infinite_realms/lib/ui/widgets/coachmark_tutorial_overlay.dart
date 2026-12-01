import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CoachmarkTarget {
  final GlobalKey targetKey;
  final String stepTag;
  final String title;
  final String description;
  final IconData icon;
  final Color accentColor;
  final bool isCircular;
  final double padding;

  const CoachmarkTarget({
    required this.targetKey,
    required this.stepTag,
    required this.title,
    required this.description,
    required this.icon,
    required this.accentColor,
    this.isCircular = false,
    this.padding = 8.0,
  });
}

class CoachmarkTutorialOverlay extends StatefulWidget {
  final List<CoachmarkTarget> targets;
  final VoidCallback onComplete;

  const CoachmarkTutorialOverlay({
    super.key,
    required this.targets,
    required this.onComplete,
  });

  @override
  State<CoachmarkTutorialOverlay> createState() =>
      _CoachmarkTutorialOverlayState();
}

class _CoachmarkTutorialOverlayState extends State<CoachmarkTutorialOverlay>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  Rect? _currentRect;
  Rect? _previousRect;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) => _measureTarget());
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _measureTarget() {
    if (!mounted || widget.targets.isEmpty) return;
    final CoachmarkTarget target = widget.targets[_currentIndex];
    final BuildContext? targetCtx = target.targetKey.currentContext;
    final RenderBox? overlayBox = context.findRenderObject() as RenderBox?;

    if (targetCtx != null && overlayBox != null) {
      final RenderBox? targetBox = targetCtx.findRenderObject() as RenderBox?;
      if (targetBox != null && targetBox.hasSize) {
        final Offset topLeft = targetBox.localToGlobal(
          Offset.zero,
          ancestor: overlayBox,
        );
        final Rect rawRect = topLeft & targetBox.size;
        setState(() {
          _previousRect = _currentRect ?? rawRect.inflate(target.padding);
          _currentRect = rawRect.inflate(target.padding);
        });
        return;
      }
    }

    // Retry on next frame if layout is still settling
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measureTarget();
    });
  }

  void _nextStep() {
    if (_currentIndex < widget.targets.length - 1) {
      setState(() {
        _currentIndex++;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureTarget());
    } else {
      widget.onComplete();
    }
  }

  void _previousStep() {
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureTarget());
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.sizeOf(context);
    final CoachmarkTarget target = widget.targets[_currentIndex];
    final Rect spotlightRect = _currentRect ??
        Rect.fromCenter(
          center: Offset(screenSize.width * 0.5, screenSize.height * 0.5),
          width: 110,
          height: 110,
        );
    final Rect beginRect = _previousRect ?? spotlightRect;
    final bool isLast = _currentIndex == widget.targets.length - 1;

    return TweenAnimationBuilder<Rect?>(
      key: ValueKey<int>(_currentIndex),
      tween: RectTween(begin: beginRect, end: spotlightRect),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, animRect, _) {
        final Rect activeRect = animRect ?? spotlightRect;
        final _CardPlacement placement = _computeCardPlacement(
          screenSize: screenSize,
          targetRect: activeRect,
        );

        return Stack(
          children: [
            // Darkened Scrim with Cutout Spotlight & Pulsing Border
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _nextStep,
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _SpotlightScrimPainter(
                        spotlightRect: activeRect,
                        isCircular: target.isCircular,
                        accentColor: target.accentColor,
                        pulseValue: _pulseController.value,
                      ),
                    );
                  },
                ),
              ),
            ),

            // Floating Callout Card Positioned Beside the Highlighted Control
            Positioned(
              left: placement.cardRect.left,
              top: placement.cardRect.top,
              width: placement.cardRect.width,
              child: Material(
                color: Colors.transparent,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Directional Pointer Arrow (Beak)
                    Positioned(
                      left: placement.arrowOffset.dx - 10,
                      top: placement.arrowOffset.dy - 10,
                      child: Transform.rotate(
                        angle: placement.arrowAngle,
                        child: CustomPaint(
                          size: const Size(20, 20),
                          painter: _PointerArrowPainter(
                            fillColor: AppTheme.bgDark,
                            borderColor: target.accentColor,
                          ),
                        ),
                      ),
                    ),

                    // Tooltip Card Body
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
                      decoration: BoxDecoration(
                        color: AppTheme.bgDark,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: target.accentColor,
                          width: 1.6,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black87,
                            blurRadius: 20,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top Step Tag & Skip Button
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    target.icon,
                                    size: 16,
                                    color: target.accentColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    target.stepTag,
                                    style: TextStyle(
                                      color: target.accentColor,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.9,
                                    ),
                                  ),
                                ],
                              ),
                              InkWell(
                                onTap: widget.onComplete,
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 4, vertical: 2),
                                  child: Text(
                                    'SKIP',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            target.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            target.description,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Progress Dots + Back / Next Buttons
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children:
                                    List.generate(widget.targets.length, (i) {
                                  final bool active = i == _currentIndex;
                                  return AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    margin: const EdgeInsets.only(right: 5),
                                    width: active ? 15 : 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: active
                                          ? target.accentColor
                                          : Colors.white24,
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  );
                                }),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_currentIndex > 0)
                                    TextButton(
                                      onPressed: _previousStep,
                                      style: TextButton.styleFrom(
                                        foregroundColor: Colors.white70,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: const Text(
                                        'BACK',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  const SizedBox(width: 6),
                                  ElevatedButton(
                                    onPressed: _nextStep,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: target.accentColor,
                                      foregroundColor: Colors.black,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 7),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: Text(
                                      isLast ? 'PLAY NOW' : 'NEXT',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  _CardPlacement _computeCardPlacement({
    required Size screenSize,
    required Rect targetRect,
  }) {
    final double cardWidth = min(310.0, screenSize.width - 32);
    const double estimatedCardHeight = 152.0;
    const double gap = 16.0;
    const double edgeMargin = 14.0;

    final Offset targetCenter = targetRect.center;
    final bool isLeftHalf = targetCenter.dx < screenSize.width * 0.42;
    final bool isRightHalf = targetCenter.dx > screenSize.width * 0.58;
    final bool isBottomHalf = targetCenter.dy > screenSize.height * 0.52;

    double left;
    double top;
    Offset arrowOffset;
    double arrowAngle;

    if (isLeftHalf && isBottomHalf) {
      // Bottom-left control (Movement Joystick) -> Place card to its right
      left = (targetRect.right + gap)
          .clamp(edgeMargin, screenSize.width - cardWidth - edgeMargin);
      top = (targetCenter.dy - estimatedCardHeight * 0.55)
          .clamp(edgeMargin, screenSize.height - estimatedCardHeight - edgeMargin);
      arrowOffset = Offset(0, (targetCenter.dy - top).clamp(24.0, 120.0));
      arrowAngle = -pi / 2; // Pointing left
    } else if (isRightHalf && isBottomHalf) {
      // Bottom-right controls (Action buttons) -> Place card above or left
      left = (targetRect.right - cardWidth)
          .clamp(edgeMargin, screenSize.width - cardWidth - edgeMargin);
      top = (targetRect.top - estimatedCardHeight - gap)
          .clamp(edgeMargin, screenSize.height - estimatedCardHeight - edgeMargin);
      arrowOffset =
          Offset((targetCenter.dx - left).clamp(28.0, cardWidth - 28.0), estimatedCardHeight);
      arrowAngle = pi; // Pointing down
    } else if (isLeftHalf) {
      // Top-left control (Vitals) -> Place card below
      left = targetRect.left
          .clamp(edgeMargin, screenSize.width - cardWidth - edgeMargin);
      top = (targetRect.bottom + gap)
          .clamp(edgeMargin, screenSize.height - estimatedCardHeight - edgeMargin);
      arrowOffset =
          Offset((targetCenter.dx - left).clamp(28.0, cardWidth - 28.0), 0);
      arrowAngle = 0; // Pointing up
    } else if (isRightHalf) {
      // Top-right control (Mini-map) -> Place card to its left
      left = (targetRect.left - cardWidth - gap)
          .clamp(edgeMargin, screenSize.width - cardWidth - edgeMargin);
      top = (targetRect.top + 8)
          .clamp(edgeMargin, screenSize.height - estimatedCardHeight - edgeMargin);
      arrowOffset =
          Offset(cardWidth, (targetCenter.dy - top).clamp(24.0, 110.0));
      arrowAngle = pi / 2; // Pointing right
    } else {
      // Top-center control (Clock & Weather) -> Place card directly below
      left = (targetCenter.dx - cardWidth * 0.5)
          .clamp(edgeMargin, screenSize.width - cardWidth - edgeMargin);
      top = (targetRect.bottom + gap)
          .clamp(edgeMargin, screenSize.height - estimatedCardHeight - edgeMargin);
      arrowOffset =
          Offset((targetCenter.dx - left).clamp(28.0, cardWidth - 28.0), 0);
      arrowAngle = 0; // Pointing up
    }

    return _CardPlacement(
      cardRect: Rect.fromLTWH(left, top, cardWidth, estimatedCardHeight),
      arrowOffset: arrowOffset,
      arrowAngle: arrowAngle,
    );
  }
}

class _CardPlacement {
  final Rect cardRect;
  final Offset arrowOffset;
  final double arrowAngle;

  const _CardPlacement({
    required this.cardRect,
    required this.arrowOffset,
    required this.arrowAngle,
  });
}

class _SpotlightScrimPainter extends CustomPainter {
  final Rect spotlightRect;
  final bool isCircular;
  final Color accentColor;
  final double pulseValue;

  _SpotlightScrimPainter({
    required this.spotlightRect,
    required this.isCircular,
    required this.accentColor,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Path fullScreenPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    final Path cutoutPath = Path();
    if (isCircular) {
      final double diameter = max(spotlightRect.width, spotlightRect.height);
      cutoutPath.addOval(
        Rect.fromCenter(
          center: spotlightRect.center,
          width: diameter,
          height: diameter,
        ),
      );
    } else {
      cutoutPath.addRRect(
        RRect.fromRectAndRadius(spotlightRect, const Radius.circular(16)),
      );
    }

    final Path scrimPath = Path.combine(
      PathOperation.difference,
      fullScreenPath,
      cutoutPath,
    );

    canvas.drawPath(
      scrimPath,
      Paint()..color = Colors.black.withValues(alpha: 0.76),
    );

    // Outer Pulsing Glow Ring
    final Rect pulseRect = spotlightRect.inflate(3.0 + pulseValue * 5.0);
    final Paint glowPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.45 * (1.0 - pulseValue * 0.5))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final Paint borderPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    if (isCircular) {
      final double baseDiameter = max(spotlightRect.width, spotlightRect.height);
      final double pulseDiameter = baseDiameter + 6.0 + pulseValue * 10.0;
      canvas.drawCircle(spotlightRect.center, pulseDiameter * 0.5, glowPaint);
      canvas.drawCircle(spotlightRect.center, baseDiameter * 0.5, borderPaint);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(pulseRect, const Radius.circular(20)),
        glowPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(spotlightRect, const Radius.circular(16)),
        borderPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpotlightScrimPainter oldDelegate) {
    return oldDelegate.spotlightRect != spotlightRect ||
        oldDelegate.pulseValue != pulseValue ||
        oldDelegate.accentColor != accentColor;
  }
}

class _PointerArrowPainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;

  _PointerArrowPainter({
    required this.fillColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Path triangle = Path()
      ..moveTo(size.width * 0.5, 2)
      ..lineTo(size.width - 2, size.height * 0.65)
      ..lineTo(2, size.height * 0.65)
      ..close();

    canvas.drawPath(triangle, Paint()..color = fillColor);

    final Path borderEdges = Path()
      ..moveTo(2, size.height * 0.65)
      ..lineTo(size.width * 0.5, 2)
      ..lineTo(size.width - 2, size.height * 0.65);

    canvas.drawPath(
      borderEdges,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PointerArrowPainter oldDelegate) => false;
}