import 'package:flutter/material.dart';

import 'theme.dart';

class NavItem {
  final IconData icon, activeIcon;
  final String label;
  const NavItem(this.icon, this.activeIcon, this.label);
}

/// Bottom bar with chunky 3D buttons (gradient, glossy top, thick bottom edge).
/// The selected button is raised; a pressed button sinks down.
class Nav3D extends StatelessWidget {
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onTap;
  const Nav3D({super.key, required this.items, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [BoxShadow(color: Color(0x2A2B2250), blurRadius: 24, offset: Offset(0, -6))],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
            child: Row(children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                    child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _Btn3D(item: items[i], selected: i == index, onTap: () => onTap(i)),
                )),
            ]),
          ),
        ),
      );
}

class _Btn3D extends StatefulWidget {
  final NavItem item;
  final bool selected;
  final VoidCallback onTap;
  const _Btn3D({required this.item, required this.selected, required this.onTap});
  @override
  State<_Btn3D> createState() => _Btn3DState();
}

class _Btn3DState extends State<_Btn3D> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    final sel = widget.selected;
    final colors = sel
        ? const [Color(0xFF9B7FE8), Color(0xFF6A4BC0)]
        : const [Colors.white, Color(0xFFD6ECF9)];
    final edge = sel ? const Color(0xFF4B3399) : const Color(0xFFAFCFE3);
    final thickness = down ? 1.0 : 5.0;
    return GestureDetector(
      onTapDown: (_) => setState(() => down = true),
      onTapUp: (_) {
        setState(() => down = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => down = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        height: 64,
        transform: Matrix4.translationValues(0, down ? 4 : (sel ? -5 : 0), 0),
        decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withAlpha(sel ? 110 : 220), width: 1.2),
          boxShadow: [
            BoxShadow(color: edge, offset: Offset(0, thickness)),
            BoxShadow(
                color: const Color(0x362B2250),
                blurRadius: sel ? 18 : 10,
                offset: Offset(0, thickness + 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: Stack(children: [
            // glossy highlight on the top half
            Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 28,
                child: DecoratedBox(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.white.withAlpha(sel ? 80 : 150), Colors.white.withAlpha(0)])))),
            Center(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                AnimatedScale(
                    scale: sel ? 1.18 : 1,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    child: Icon(sel ? widget.item.activeIcon : widget.item.icon,
                        size: 24, color: sel ? Colors.white : AppColors.purple)),
                const SizedBox(height: 3),
                Text(widget.item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: sel ? Colors.white : AppColors.deep)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
