import 'dart:ui';

import 'package:flutter/material.dart';

class JarvisBackground extends StatelessWidget {
  const JarvisBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: JarvisBackgroundPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class JarvisBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFF050A12);
    canvas.drawRect(Offset.zero & size, bg);

    final glow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.7, -0.8),
        radius: 1.2,
        colors: [const Color(0xFF00E5FF).withOpacity(0.12), Colors.transparent],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, glow);

    final line = Paint()
      ..color = const Color(0xFF00E5FF).withOpacity(0.06)
      ..strokeWidth = 1;

    const step = 36.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }

    final hud = Paint()
      ..color = const Color(0xFF00E5FF).withOpacity(0.22)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(16, 16, size.width - 32, size.height - 32),
      const Radius.circular(18),
    );
    canvas.drawRRect(r, hud);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class HudHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget rightWidget;

  const HudHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.rightWidget,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF00E5FF),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          rightWidget,
        ],
      ),
    );
  }
}

class GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: const Color(0xFF0B1220).withOpacity(0.65),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFF00E5FF).withOpacity(0.18),
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class NeonCard extends StatelessWidget {
  final Widget child;
  const NeonCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF0B1220).withOpacity(0.92),
            const Color(0xFF0B1220).withOpacity(0.65),
          ],
        ),
        border: Border.all(
          color: const Color(0xFF00E5FF).withOpacity(0.22),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00E5FF).withOpacity(0.14),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(22), child: child),
    );
  }
}

class NeonIcon extends StatelessWidget {
  final IconData icon;
  const NeonIcon({super.key, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: const Color(0xFF00E5FF).withOpacity(0.10),
        border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.35)),
      ),
      child: Icon(icon, color: const Color(0xFF00E5FF)),
    );
  }
}

class NeonPill extends StatelessWidget {
  final String text;
  final IconData icon;

  const NeonPill({super.key, required this.text, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: const Color(0xFF00E5FF).withOpacity(0.08),
        border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF00E5FF)),
          const SizedBox(width: 6),
          Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              letterSpacing: 0.8,
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class NeonButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const NeonButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: enabled
              ? const Color(0xFF00E5FF).withOpacity(0.10)
              : Colors.white.withOpacity(0.04),
          border: Border.all(
            color: enabled
                ? const Color(0xFF00E5FF).withOpacity(0.55)
                : Colors.white24,
          ),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: const Color(0xFF00E5FF).withOpacity(0.18),
                    blurRadius: 16,
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: enabled ? const Color(0xFF00E5FF) : Colors.white54,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                letterSpacing: 1.0,
                fontWeight: FontWeight.w900,
                color: enabled ? Colors.white : Colors.white54,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NeonIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const NeonIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: const Color(0xFF00E5FF).withOpacity(0.08),
            border: Border.all(
              color: const Color(0xFF00E5FF).withOpacity(0.25),
            ),
          ),
          child: Icon(icon, color: const Color(0xFF00E5FF)),
        ),
      ),
    );
  }
}

class NeonTextField extends StatelessWidget {
  final String hint;
  final IconData icon;
  final ValueChanged<String> onChanged;

  const NeonTextField({
    super.key,
    required this.hint,
    required this.icon,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: const Color(0xFF00E5FF)),
        filled: true,
        fillColor: const Color(0xFF050A12).withOpacity(0.35),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: const Color(0xFF00E5FF).withOpacity(0.25),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: const Color(0xFF00E5FF).withOpacity(0.18),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: const Color(0xFF00E5FF).withOpacity(0.6),
          ),
        ),
      ),
    );
  }
}

class NeonDropdown<T> extends StatelessWidget {
  final T value;
  final IconData icon;
  final String label;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const NeonDropdown({
    super.key,
    required this.value,
    required this.icon,
    required this.label,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value, // ✅ zamiast initialValue
      isExpanded: true, // ✅ ważne przy długich tekstach
      items: items,
      onChanged: onChanged,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: const Color(0xFF00E5FF)),
        labelText: label,
        filled: true,
        fillColor: const Color(0xFF050A12).withOpacity(0.35),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: const Color(0xFF00E5FF).withOpacity(0.25),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: const Color(0xFF00E5FF).withOpacity(0.18),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: const Color(0xFF00E5FF).withOpacity(0.6),
          ),
        ),
      ),
    );
  }
}

class TileOverlay extends StatelessWidget {
  final String text;
  const TileOverlay({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFF050A12).withOpacity(0.80),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: const Color(0xFF00E5FF),
            letterSpacing: 2.0,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class JarvisSpinner extends StatelessWidget {
  const JarvisSpinner({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 46,
      height: 46,
      child: CircularProgressIndicator(strokeWidth: 3),
    );
  }
}

class InlineLoadingBar extends StatelessWidget {
  const InlineLoadingBar({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(height: 48, child: LinearProgressIndicator());
  }
}

class InlineWarn extends StatelessWidget {
  final String text;
  const InlineWarn({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: const Color(0xFF0B1220).withOpacity(0.75),
        border: Border.all(color: Colors.redAccent.withOpacity(0.35)),
      ),
      child: Text(text, style: const TextStyle(color: Colors.white70)),
    );
  }
}

class JarvisError extends StatelessWidget {
  final String title;
  final String details;
  final VoidCallback onRetry;

  const JarvisError({
    super.key,
    required this.title,
    required this.details,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            details,
            maxLines: 6,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          NeonButton(icon: Icons.refresh, label: 'RETRY', onTap: onRetry),
        ],
      ),
    );
  }
}
