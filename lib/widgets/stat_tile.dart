import 'package:flutter/material.dart';
import '../config/theme.dart';

class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final String? sub;
  final IconData? icon;

  const StatTile({
    super.key, required this.label, required this.value,
    this.valueColor, this.sub, this.icon,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        if (icon != null) ...[
          Icon(icon, color: AppTheme.muted, size: 12),
          const SizedBox(width: 4),
        ],
        Text(label.toUpperCase(),
            style: const TextStyle(color: AppTheme.muted, fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.w600)),
      ]),
      const SizedBox(height: 6),
      Text(value, style: TextStyle(
        color: valueColor ?? AppTheme.text, fontSize: 17,
        fontWeight: FontWeight.w800, fontFamily: 'monospace',
      )),
      if (sub != null)
        Text(sub!, style: const TextStyle(color: AppTheme.muted, fontSize: 10)),
    ]),
  );
}

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(title.toUpperCase(), style: const TextStyle(
          color: AppTheme.muted, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w700)),
      if (trailing != null) trailing!,
    ],
  );
}

class DataSourceBadge extends StatelessWidget {
  final String source;
  const DataSourceBadge({super.key, required this.source});

  @override
  Widget build(BuildContext context) {
    final isLive = source.toLowerCase().contains('live') || source.toLowerCase().contains('upstox');
    final color = isLive ? AppTheme.green : AppTheme.gold;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 6, height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(source, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
      ]),
    );
  }
}

class PnlText extends StatelessWidget {
  final double pnl;
  final double fontSize;
  const PnlText({super.key, required this.pnl, this.fontSize = 16});

  @override
  Widget build(BuildContext context) {
    final c = pnl >= 0 ? AppTheme.green : AppTheme.red;
    final prefix = pnl >= 0 ? '+' : '';
    return Text(
      '$prefix₹${pnl.abs().toStringAsFixed(0)}',
      style: TextStyle(color: c, fontSize: fontSize, fontWeight: FontWeight.w800, fontFamily: 'monospace'),
    );
  }
}

class SignalChip extends StatelessWidget {
  final String signal;
  final String optionType;
  final double fontSize;
  const SignalChip({super.key, required this.signal, required this.optionType, this.fontSize = 11});

  Color get _color {
    if (signal == 'BUY' && optionType == 'CE') return AppTheme.green;
    if (signal == 'BUY' && optionType == 'PE') return AppTheme.red;
    return AppTheme.gold;
  }

  String get _label {
    if (signal == 'BUY' && optionType == 'CE') return 'BUY CE';
    if (signal == 'BUY' && optionType == 'PE') return 'BUY PE';
    return 'HOLD';
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    color: _color.withOpacity(0.15),
    child: Text(_label, style: TextStyle(
        color: _color, fontSize: fontSize, fontWeight: FontWeight.w800, fontFamily: 'monospace')),
  );
}
