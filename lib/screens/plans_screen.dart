import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/backtest.dart';
import '../services/api_service.dart';
import '../widgets/stat_tile.dart';

class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key});
  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  List<Plan> _plans = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final p = await ApiService.getPlans();
      if (mounted) setState(() { _plans = p; _loading = false; _error = null; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.bg,
    appBar: AppBar(title: const Text('SUBSCRIPTION PLANS')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.error_outline, color: AppTheme.red, size: 36),
                const SizedBox(height: 12),
                ElevatedButton(onPressed: _load, child: const Text('RETRY')),
              ]))
            : ListView(padding: const EdgeInsets.all(12), children: [
                // Pricing header
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.green.withOpacity(0.06),
                    border: Border.all(color: AppTheme.green.withOpacity(0.4)),
                  ),
                  child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('NIFTYEDGE PLANS', style: TextStyle(color: AppTheme.green, fontSize: 14,
                        fontWeight: FontWeight.w900, letterSpacing: 3)),
                    SizedBox(height: 6),
                    Text(
                      '9-day free trial on all plans · No profit share during trial\n'
                      '10% profit share on net monthly profit after all charges\n'
                      'Lot size: 25 units · 16 signals/month · 60% win rate target',
                      style: TextStyle(color: AppTheme.muted, fontSize: 10, height: 1.5),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                ..._plans.map(_buildPlanCard),
                const SizedBox(height: 16),
                _buildComparisonTable(),
                const SizedBox(height: 16),
                _buildPricingFaq(),
              ]),
  );

  Widget _buildPlanCard(Plan p) {
    Color accent;
    try {
      final hex = p.color.replaceAll('#', '');
      accent = Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      accent = AppTheme.muted;
    }
    final isNano = p.id.toLowerCase() == 'nano';
    final isUltra = p.id.toLowerCase() == 'ultra';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border.all(color: isUltra ? AppTheme.gold : accent.withOpacity(0.5), width: isUltra ? 1.5 : 1),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header row
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          color: accent.withOpacity(0.12),
          child: Row(children: [
            Text('${p.emoji}  ${p.name.toUpperCase()}', style: TextStyle(color: accent, fontSize: 13,
                fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            const SizedBox(width: 8),
            if (isNano) _badgePill('STARTER', AppTheme.blue),
            if (isUltra) _badgePill('FLAGSHIP', AppTheme.gold),
            const Spacer(),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('₹${_fmt(p.pricePerMonth)}',
                style: const TextStyle(color: AppTheme.text, fontSize: 16, fontWeight: FontWeight.w900, fontFamily: 'monospace')),
              const Text('/month', style: TextStyle(color: AppTheme.muted, fontSize: 9)),
            ]),
          ]),
        ),

        // Details
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.description, style: const TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.4)),
            const SizedBox(height: 10),

            // Key stats row
            Row(children: [
              _statBadge('Capital', p.capitalLabel, accent),
              const SizedBox(width: 6),
              _statBadge('Lots', '${p.lots} lots', accent),
              const SizedBox(width: 6),
              if (p.realMonthly != null && p.realMonthly! > 0)
                _statBadge('Net/mo', '₹${_fmtK(p.realMonthly!)}', AppTheme.green),
            ]),
            const SizedBox(height: 8),

            // Trial + profit share badges
            Row(children: [
              if (p.freeTrialDays != null && p.freeTrialDays! > 0) ...[
                _badgePill('${p.freeTrialDays}-DAY FREE TRIAL', AppTheme.green),
                const SizedBox(width: 6),
              ],
              if (p.profitSharePct != null)
                _badgePill('${p.profitSharePct}% PROFIT SHARE', AppTheme.gold),
            ]),

            if (p.realMonthly != null && p.realMonthly! > 0) ...[
              const SizedBox(height: 8),
              RichText(text: TextSpan(children: [
                const TextSpan(text: 'Est. monthly P&L @ 60% win rate: ',
                    style: TextStyle(color: AppTheme.muted, fontSize: 10)),
                TextSpan(text: '₹${_fmt(p.realMonthly!)} net profit',
                    style: const TextStyle(color: AppTheme.green, fontSize: 10, fontWeight: FontWeight.w700)),
              ])),
              const SizedBox(height: 2),
              RichText(text: TextSpan(children: [
                const TextSpan(text: 'Yearly estimate: ',
                    style: TextStyle(color: AppTheme.muted, fontSize: 10)),
                TextSpan(text: '₹${_fmt(p.realMonthly! * 12)} / year',
                    style: const TextStyle(color: AppTheme.gold, fontSize: 10, fontWeight: FontWeight.w700)),
              ])),
            ],
          ]),
        ),
      ]),
    );
  }

  String _fmt(int v) => v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  String _fmtK(int v) => v >= 100000 ? '₹${(v/100000).toStringAsFixed(1)}L' : v >= 1000 ? '₹${(v/1000).toStringAsFixed(1)}K' : '₹$v';

  Widget _statBadge(String label, String value, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      border: Border.all(color: color.withOpacity(0.4)),
    ),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 8, letterSpacing: 0.5)),
      Text(value, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800, fontFamily: 'monospace')),
    ]),
  );

  Widget _badgePill(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    color: color.withOpacity(0.15),
    child: Text(text, style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
  );

  Widget _buildComparisonTable() {
    if (_plans.length < 2) return const SizedBox();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionHeader(title: 'Plan Comparison'),
        const SizedBox(height: 10),
        Table(
          border: TableBorder.all(color: AppTheme.border, width: 0.5),
          columnWidths: const {
            0: FlexColumnWidth(1.8),
            1: FlexColumnWidth(1.6),
            2: FlexColumnWidth(1.0),
            3: FlexColumnWidth(1.5),
            4: FlexColumnWidth(1.8),
          },
          children: [
            _tableHeader(['Plan', 'Capital', 'Lots', 'Fee/mo', 'Net/mo ★']),
            ..._plans.map((p) => TableRow(children: [
              _tableCell('${p.emoji} ${p.name}', isHead: false),
              _tableCell(p.capitalLabel, isHead: false),
              _tableCell('${p.lots}', isHead: false),
              _tableCell('₹${_fmt(p.pricePerMonth)}', isHead: false),
              _tableCell(p.realMonthly != null ? '₹${_fmt(p.realMonthly!)}' : '-', isHead: false, highlight: true),
            ])),
          ],
        ),
        const SizedBox(height: 6),
        const Text('★ 60% win rate, 16 signals/month, after all trading charges',
            style: TextStyle(color: AppTheme.muted, fontSize: 8)),
      ]),
    );
  }

  TableRow _tableHeader(List<String> labels) => TableRow(
    decoration: const BoxDecoration(color: AppTheme.bg),
    children: labels.map((l) => _tableCell(l, isHead: true)).toList(),
  );

  Widget _tableCell(String t, {required bool isHead, bool highlight = false}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
    child: Text(t, style: TextStyle(
        color: highlight ? AppTheme.green : (isHead ? AppTheme.muted : AppTheme.text),
        fontSize: 9, fontWeight: isHead || highlight ? FontWeight.w700 : FontWeight.w500,
        letterSpacing: isHead ? 0.5 : 0)),
  );

  Widget _buildPricingFaq() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.border)),
    child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('PRICING FAQ', style: TextStyle(color: AppTheme.muted, fontSize: 9, letterSpacing: 2)),
      SizedBox(height: 10),
      _FaqItem(
        q: 'How does the 9-day free trial work?',
        a: 'Trade with full access to signals, paper trading, and backtest for 9 days at no cost. '
            'No profit share is charged during the trial period.',
      ),
      _FaqItem(
        q: 'What is the 10% profit share?',
        a: 'After the trial, 10% of your NET monthly profit is shared with NiftyEdge. '
            'Net profit = gross profit minus all trading charges (STT, brokerage, exchange, GST, stamp). '
            'Loss-making months have zero profit share.',
      ),
      _FaqItem(
        q: 'Which plan should I start with?',
        a: 'Start with ⚡ Nano (₹499/mo, ₹30K capital, 1 lot) to get comfortable. '
            'Scale up to 💧 Micro → 🥉 Bronze → 🥈 Silver → 🥇 Gold → 💎 Platinum → 👑 Elite → 🔥 Ultra '
            'as your confidence and capital grow.',
      ),
      _FaqItem(
        q: 'What trading charges are deducted?',
        a: 'Approx ₹185 per trade all-in: STT (₹125), Upstox flat ₹20 brokerage, '
            'NSE exchange fee, GST 18%, and stamp duty. Applied before profit share calculation.',
      ),
      _FaqItem(
        q: 'What is the realistic monthly profit?',
        a: 'At 60% win rate with 16 signals/month — ⚡ Nano: ₹10,840  💧 Micro: ₹18,680  '
            '🥉 Bronze: ₹26,520  🥈 Silver: ₹42,200  🥇 Gold: ₹57,880  '
            '💎 Platinum: ₹81,400  👑 Elite: ₹1,19,960  🔥 Ultra: ₹1,58,520',
      ),
    ]),
  );
}

class _FaqItem extends StatelessWidget {
  final String q, a;
  const _FaqItem({required this.q, required this.a});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(q, style: const TextStyle(color: AppTheme.text, fontSize: 11, fontWeight: FontWeight.w700)),
      const SizedBox(height: 3),
      Text(a, style: const TextStyle(color: AppTheme.muted, fontSize: 10, height: 1.4)),
    ]),
  );
}
