import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

/// Rotating promo banner shown in the Discover header.
class PromoTicker extends StatefulWidget {
  const PromoTicker({super.key});

  @override
  State<PromoTicker> createState() => _PromoTickerState();
}

class _PromoTickerState extends State<PromoTicker> {
  static const List<({IconData icon, String text})> _promos = [
    (
      icon: Icons.local_offer_rounded,
      text: 'Buying first time? Use code THRIFTMATE10 for 10% off',
    ),
    (
      icon: Icons.local_shipping_rounded,
      text: 'Free delivery over Rs. 4,000 — live now',
    ),
    (
      icon: Icons.ac_unit_rounded,
      text: 'Winter 2026 arrivals are live now',
    ),
    (
      icon: Icons.wb_sunny_rounded,
      text: 'Summer stock 50% off on clearance sale',
    ),
  ];

  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 4500), (_) {
      if (!mounted) return;
      setState(() => _index = (_index + 1) % _promos.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final promo = _promos[_index];
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      padding: const EdgeInsets.fromLTRB(9, 8, 12, 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFFF6ECDD), Color(0xFFFBF4E9)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.forest.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(promo.icon, size: 16, color: AppColors.forest),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 34,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.3),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: Align(
                  key: ValueKey<int>(_index),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    promo.text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < _promos.length; i++)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: i == 0 ? 0 : 2),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 4,
                    height: i == _index ? 10 : 4,
                    decoration: BoxDecoration(
                      color: i == _index
                          ? AppColors.forest
                          : AppColors.forest.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
