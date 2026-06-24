import 'dart:math' as math;
import 'package:flutter/material.dart';

/// ============================================================
/// SpeedDialItem — Data model untuk setiap tombol menu kecil.
/// ============================================================
class SpeedDialItem {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const SpeedDialItem({
    required this.label,
    required this.icon,
    required this.onPressed,
  });
}

/// ============================================================
/// MinimalistSpeedDial — Custom Expandable FAB (Speed Dial)
///
/// Widget ini mengelola state-nya sendiri secara terisolasi.
/// Tidak ada setState yang di-trigger di parent widget,
/// sehingga halaman utama tidak ikut di-rebuild.
///
/// Saat opsi ditekan, animasi menutup dijalankan terlebih
/// dahulu (micro-delay), baru navigasi dipanggil.
/// ============================================================
class MinimalistSpeedDial extends StatefulWidget {
  final List<SpeedDialItem> items;

  const MinimalistSpeedDial({
    super.key,
    required this.items,
  });

  @override
  State<MinimalistSpeedDial> createState() => _MinimalistSpeedDialState();
}

class _MinimalistSpeedDialState extends State<MinimalistSpeedDial>
    with SingleTickerProviderStateMixin {
  static const _animDuration = Duration(milliseconds: 200);

  late final AnimationController _controller;
  bool _isOpen = false;
  bool _isAnimating = false; // Guard agar tidak double-tap

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: _animDuration,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_isAnimating) return;
    setState(() {
      _isOpen = !_isOpen;
    });
    if (_isOpen) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  /// Menutup FAB dengan animasi, mengembalikan Future yang selesai
  /// setelah animasi benar-benar selesai.
  Future<void> _closeAsync() async {
    if (!_isOpen) return;
    setState(() => _isOpen = false);
    await _controller.reverse().orCancel.catchError((_) {});
  }

  /// Handler saat salah satu opsi ditekan:
  /// 1. Tutup menu (animasi)
  /// 2. Tunggu animasi selesai (micro-delay)
  /// 3. Baru panggil callback navigasi
  Future<void> _onItemPressed(VoidCallback callback) async {
    if (_isAnimating) return;
    _isAnimating = true;

    // Tutup menu dan tunggu animasi selesai
    await _closeAsync();
    // Micro-delay tambahan agar frame terakhir animasi ter-render
    await Future.delayed(const Duration(milliseconds: 50));

    // Baru panggil navigasi
    callback();
    _isAnimating = false;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: 200,
      height: 56.0 + (widget.items.length * 52.0) + 16.0,
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          // Overlay transparan untuk menutup saat tap di luar
          if (_isOpen)
            Positioned.fill(
              child: GestureDetector(
                onTap: _toggle,
                behavior: HitTestBehavior.opaque,
                child: const SizedBox.expand(),
              ),
            ),

          // Tombol-tombol menu kecil (dari bawah ke atas)
          ...List.generate(widget.items.length, (index) {
            final item = widget.items[index];
            final double verticalOffset = 60.0 + (index * 52.0);

            // Stagger animation per item
            final double intervalStart = (index * 0.12).clamp(0.0, 0.6);
            final double intervalEnd = (intervalStart + 0.6).clamp(0.0, 1.0);

            final animation = CurvedAnimation(
              parent: _controller,
              curve: Interval(intervalStart, intervalEnd,
                  curve: Curves.fastOutSlowIn),
            );

            return AnimatedBuilder(
              animation: animation,
              builder: (context, child) {
                final value = animation.value;
                return Positioned(
                  bottom: verticalOffset * value,
                  right: 0,
                  child: Opacity(
                    opacity: value,
                    child: Transform.scale(
                      scale: 0.85 + (0.15 * value),
                      child: child,
                    ),
                  ),
                );
              },
              child: _SpeedDialMenuItem(
                label: item.label,
                icon: item.icon,
                onPressed: () => _onItemPressed(item.onPressed),
              ),
            );
          }),

          // FAB utama
          Positioned(
            bottom: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return FloatingActionButton(
                  onPressed: _toggle,
                  tooltip: 'Menu Aksi',
                  backgroundColor: colorScheme.primaryContainer,
                  foregroundColor: colorScheme.onPrimaryContainer,
                  elevation: 4 + (4 * _controller.value),
                  child: Transform.rotate(
                    angle: _controller.value * math.pi * 0.75,
                    child: Icon(
                      _isOpen ? Icons.close_rounded : Icons.add_rounded,
                      size: 28,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// ============================================================
/// _SpeedDialMenuItem — Tombol menu individual (pill-shaped).
/// ============================================================
class _SpeedDialMenuItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const _SpeedDialMenuItem({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
            border: Border.all(
              color: colorScheme.outlineVariant.withOpacity(0.3),
              width: 0.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
