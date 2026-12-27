import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.onGetStarted,
  });

  final VoidCallback onGetStarted;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.warmIvory,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              const Spacer(flex: 2),
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: AppTheme.cream,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.darkBrown.withValues(alpha: 0.06),
                      blurRadius: 24,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: CustomPaint(
                  painter: _AttentionLogoPainter(),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Attention',
                style: AppTheme.displayFont(
                  fontSize: 34,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Attention - Is All You Need',
                style: AppTheme.displayFont(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  fontStyle: FontStyle.italic,
                  color: AppTheme.darkBrown,
                ),
              ),
              const SizedBox(height: 8),
              const SizedBox(
                width: 260,
                child: Text(
                  'Your Intelligent Companion for Everything Cooking',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: AppTheme.mutedBrown,
                  ),
                ),
              ),
              const Spacer(flex: 2),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.caramelSoft,
                      AppTheme.cream,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppTheme.softBeige),
                ),
                child: const Column(
                  children: [
                    _FeatureRow(
                      icon: Icons.mic_rounded,
                      title: 'Describe naturally',
                      subtitle:
                          '"Boiling two bowls of rice" or "Dal in cooker"',
                    ),
                    SizedBox(height: 14),
                    _FeatureRow(
                      icon: Icons.layers_outlined,
                      title: 'Smart cooking stages',
                      subtitle: 'Automatic stage alerts & safety reminders',
                    ),
                    SizedBox(height: 14),
                    _FeatureRow(
                      icon: Icons.notifications_active_outlined,
                      title: 'Reliable kitchen alarms',
                      subtitle:
                          'Spoken announcements & local background timers',
                    ),
                  ],
                ),
              ),
              const Spacer(flex: 2),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: onGetStarted,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Get Started'),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward_rounded, size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppTheme.cardSurface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppTheme.caramelOrange, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkBrown,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.mutedBrown,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AttentionLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 64;
    final sy = size.height / 64;
    canvas.scale(sx, sy);

    final stroke = Paint()
      ..color = AppTheme.darkBrown
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final whiteFill = Paint()..color = Colors.white;
    final creamFill = Paint()..color = AppTheme.cream;
    final caramelFill = Paint()..color = AppTheme.caramelOrange;

    final hatPath = Path()
      ..moveTo(18, 32)
      ..cubicTo(12.5, 32, 8, 27.5, 8, 22)
      ..cubicTo(8, 16.5, 12.5, 12, 18, 12)
      ..cubicTo(19.6, 12, 21.1, 12.4, 22.5, 13.0)
      ..cubicTo(24.5, 9.4, 28.3, 7, 32.8, 7)
      ..cubicTo(37.3, 7, 41.1, 9.4, 43.2, 13.0)
      ..cubicTo(44.5, 12.4, 46, 12, 47.6, 12)
      ..cubicTo(53.1, 12, 57.6, 16.5, 57.6, 22)
      ..cubicTo(57.6, 27.5, 53.1, 32, 47.6, 32)
      ..close();
    canvas.drawPath(hatPath, whiteFill);
    canvas.drawPath(hatPath, stroke);

    final bandRect = RRect.fromRectAndCorners(
      const Rect.fromLTWH(19, 32, 27.6, 15),
      bottomLeft: const Radius.circular(4),
      bottomRight: const Radius.circular(4),
    );
    canvas.drawRRect(bandRect, creamFill);
    canvas.drawRRect(bandRect, stroke);

    canvas.drawCircle(const Offset(32.8, 40), 10.5, caramelFill);
    canvas.drawCircle(const Offset(32.8, 40), 10.5, stroke);

    canvas.drawLine(
      const Offset(32.8, 34.5),
      const Offset(32.8, 40),
      stroke,
    );
    canvas.drawLine(
      const Offset(32.8, 40),
      const Offset(36.5, 42),
      stroke,
    );

    final sparkle = Path()
      ..moveTo(51, 8)
      ..lineTo(52.6, 11.4)
      ..lineTo(56, 13)
      ..lineTo(52.6, 14.6)
      ..lineTo(51, 18)
      ..lineTo(49.4, 14.6)
      ..lineTo(46, 13)
      ..lineTo(49.4, 11.4)
      ..close();
    canvas.drawPath(sparkle, caramelFill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
