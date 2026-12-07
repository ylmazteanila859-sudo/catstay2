import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models.dart';
import 'config.dart';
import 'theme.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final double borderRadius;

  const AppLogo({super.key, this.size = 48, this.borderRadius = 14});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(borderRadius),
    child: Image.asset(
      'assets/images/branding/catstay_logo.png',
      width: size,
      height: size,
      fit: BoxFit.cover,
    ),
  );
}

/// Soft gradient page background with two light decorative circles.
class GradientBg extends StatelessWidget {
  final Widget child;
  const GradientBg({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(gradient: AppGradients.page),
    child: Stack(
      children: [
        Positioned(
          top: -70,
          right: -60,
          child: _blob(220, [
            AppColors.lavender.withAlpha(90),
            Colors.transparent,
          ]),
        ),
        Positioned(
          bottom: 120,
          left: -80,
          child: _blob(240, [
            AppColors.matcha.withAlpha(80),
            Colors.transparent,
          ]),
        ),
        Positioned.fill(child: child),
      ],
    ),
  );

  static Widget _blob(double s, List<Color> c) => IgnorePointer(
    child: Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: c),
      ),
    ),
  );
}

/// Fades and slides a child up when it first appears (later items take slightly longer).
class FadeSlide extends StatelessWidget {
  final Widget child;
  final int index;
  const FadeSlide({super.key, required this.child, this.index = 0});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Duration(milliseconds: 380 + (index > 8 ? 8 : index) * 90),
    curve: Curves.easeOutCubic,
    builder: (_, v, c) => Opacity(
      opacity: v,
      child: Transform.translate(offset: Offset(0, 28 * (1 - v)), child: c),
    ),
    child: child,
  );
}

/// Card with layered shadows and a press effect. With [tilt] it gets a fixed (non-moving)
/// 3D perspective. Use [gradient] for a coloured card.
class DepthCard extends StatefulWidget {
  final Widget child;
  final Color? color;
  final Gradient? gradient;
  final bool tilt;
  final VoidCallback? onTap;
  final EdgeInsets margin;
  const DepthCard({
    super.key,
    required this.child,
    this.color,
    this.gradient,
    this.tilt = false,
    this.onTap,
    this.margin = EdgeInsets.zero,
  });
  @override
  State<DepthCard> createState() => _DepthCardState();
}

class _DepthCardState extends State<DepthCard> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      margin: widget.margin,
      decoration: BoxDecoration(
        color: widget.gradient == null ? (widget.color ?? Colors.white) : null,
        gradient: widget.gradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
          BoxShadow(
            color: Color(0x262B2250),
            blurRadius: 26,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: widget.child,
      ),
    );
    Widget w = card;
    if (widget.onTap != null) {
      w = GestureDetector(
        onTapDown: (_) => setState(() => down = true),
        onTapUp: (_) => setState(() => down = false),
        onTapCancel: () => setState(() => down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: down ? 0.97 : 1,
          duration: const Duration(milliseconds: 120),
          child: card,
        ),
      );
    }
    if (!widget.tilt) return w;
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.0012)
        ..rotateX(-0.045),
      child: w,
    );
  }
}

int _stableHash(String s) =>
    s.codeUnits.fold(0, (a, b) => (a * 31 + b) & 0x7fffffff);

/// Network image with a disk cache. When [url] is empty and [seed] is given, a sample
/// stock photo is shown instead (see config.dart).
class NetImage extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  final String? seed;
  const NetImage(this.url, {super.key, this.fit = BoxFit.cover, this.seed});
  static const _bg = Color(0xFFDCD3F3);

  Widget _fallback({String? key}) {
    if (key != null && showSamplePhotos) {
      return Image.asset(
        samplePhotos[_stableHash(key) % samplePhotos.length],
        fit: fit,
        errorBuilder: (_, _, _) => _photoFallback(),
      );
    }
    return _photoFallback();
  }

  @override
  Widget build(BuildContext context) {
    String? u = (url == null || url!.isEmpty) ? null : url;
    if (u == null && showSamplePhotos && seed != null) {
      u = samplePhotos[_stableHash(seed!) % samplePhotos.length];
    }
    if (u == null) {
      return _fallback();
    }
    if (u.startsWith('assets/')) {
      return Image.asset(
        u,
        fit: fit,
        errorBuilder: (_, _, _) => _fallback(key: u),
      );
    }
    return CachedNetworkImage(
      imageUrl: u,
      fit: fit,
      placeholder: (_, _) => Container(color: _bg),
      errorWidget: (_, _, _) => _fallback(key: u),
    );
  }
}

Widget _photoFallback() => Container(
  decoration: const BoxDecoration(gradient: AppGradients.sky),
  child: const Center(child: AppLogo(size: 56)),
);

/// True when the listing has no photo of its own and a sample photo is being shown.
bool usesSamplePhoto(Listing l) => showSamplePhotos && l.cover == null;

class SampleTag extends StatelessWidget {
  const SampleTag({super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: Colors.black.withAlpha(110),
      borderRadius: BorderRadius.circular(10),
    ),
    child: const Text(
      'Sample photo',
      style: TextStyle(
        color: Colors.white,
        fontSize: 10,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Matcha "N rooms left" or red "Full" with an icon.
class AvailBadge extends StatelessWidget {
  final Listing l;
  const AvailBadge(this.l, {super.key});
  @override
  Widget build(BuildContext context) {
    final ok = l.availableRooms > 0;
    final c = ok ? AppColors.available : AppColors.full;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: c.withAlpha(90),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            ok ? Icons.check_circle : Icons.cancel,
            color: Colors.white,
            size: 16,
          ),
          const SizedBox(width: 5),
          Text(
            ok
                ? '${l.availableRooms} room${l.availableRooms == 1 ? '' : 's'} left'
                : 'Full',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

Color statusColor(String s) => switch (s) {
  'confirmed' || 'completed' || 'approved' => AppColors.available,
  'declined' || 'hidden' => AppColors.full,
  'cancelled' => AppColors.muted,
  _ => AppColors.pending,
};

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withAlpha(36),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status[0].toUpperCase() + status.substring(1),
        style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}

class LockedView extends StatelessWidget {
  final String message;
  final VoidCallback onLogin;
  const LockedView({super.key, required this.message, required this.onLogin});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_outline, size: 56, color: AppColors.purple),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onLogin,
            child: const Text('Log in or sign up'),
          ),
        ],
      ),
    ),
  );
}
