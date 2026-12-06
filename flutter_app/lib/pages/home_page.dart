import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/txns.dart';
import '../ui/bar_chart.dart';
import '../ui/txn_tile.dart';
import '../ui/widgets.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onSeeAll, required this.onStock});
  final VoidCallback onSeeAll;
  final VoidCallback onStock;
  @override
  State<HomePage> createState() => _HomePageState();
}

const _periodNames = {Period.today: 'আজ', Period.month: 'এই মাস', Period.year: 'এই বছর', Period.all: 'সকল'};

class _HomePageState extends State<HomePage> {
  Period period = Period.month;

  List<Bar> _bars(ShopStore s) {
    final now = DateTime.now();
    final yearly = period == Period.year || period == Period.all;
    final sales = s.sales.where((x) => inPeriod(x.date, period)).toList();
    final map = <int, double>{};
    int key(DateTime d) => yearly ? d.year * 12 + d.month - 1 : DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;
    for (final x in sales) {
      final d = parseDate(x.date);
      if (d != null) map[key(d)] = (map[key(d)] ?? 0) + receivedOf(x);
    }
    final bars = <Bar>[];
    if (yearly) {
      var from = period == Period.year ? DateTime(now.year, 1) : (sales.isEmpty ? DateTime(now.year, now.month) : sales.map((e) => parseDate(e.date)!).reduce((a, b) => a.isBefore(b) ? a : b));
      from = DateTime(from.year, from.month);
      for (var d = from; !d.isAfter(DateTime(now.year, now.month)); d = DateTime(d.year, d.month + 1)) {
        bars.add(Bar(formatDate(d, 'MMM yy'), map[key(d)] ?? 0));
      }
    } else {
      final days = period == Period.today ? 1 : now.day;
      for (var i = days - 1; i >= 0; i--) {
        final d = DateTime(now.year, now.month, now.day - i);
        bars.add(Bar(toBengaliDigits('${d.day}'), map[key(d)] ?? 0));
      }
    }
    return bars;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ShopStore>();
    final p = s.profile;
    final c = context.colors;
    final sales = s.sales.where((x) => inPeriod(x.date, period)).toList();
    final purchases = s.purchases.where((x) => inPeriod(x.date, period)).toList();
    final payments = s.payments.where((x) => inPeriod(x.date, period)).toList();
    final totals = totalsFor(sales, purchases);
    final recent = buildTxns(sales: sales, purchases: purchases, payments: payments).take(5).toList();
    final low = p.tracksStock ? s.products.where((m) => m.stock <= m.reorderLevel).toList() : <Product>[];
    final positive = totals.net >= 0;
    final tone = positive ? Tone.green : Tone.rose;
    final t = context.tone(tone);
    final stockValue = s.products.fold(0.0, (a, m) => a + m.stock * m.costPrice);

    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 120), children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(formatDate(DateTime.now(), 'MMMM d, yyyy'), style: ts(12.5, color: c.muted)),
              Text(p.tagline, style: ts(21, weight: FontWeight.w800)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        PillTabs(labels: _periodNames.values.toList(), index: Period.values.indexOf(period), onChanged: (i) => setState(() => period = Period.values[i])),
        const SizedBox(height: 14),
        ToneCard(
          tone: tone,
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${_periodNames[period]}র ${p.isPersonal ? 'সঞ্চয়' : (p.isRetail ? 'নিট ব্যালেন্স' : p.profitLabel)}', style: ts(13, weight: FontWeight.w600, color: t.fg)),
            const SizedBox(height: 4),
            Text(currency(totals.net), style: ts(34, weight: FontWeight.w800, color: t.fg, height: 1.15)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: _Mini(label: p.isPersonal ? 'আয়' : 'আয় / জমা', value: currency(totals.income), tone: Tone.green)),
              const SizedBox(width: 10),
              Expanded(child: _Mini(label: 'খরচ', value: currency(totals.expense), tone: Tone.rose)),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        if (p.isRetail || p.isEducation || p.isSalon)
          Row(children: [
            Expanded(child: _Stat(label: p.isRetail ? 'বিক্রয়' : 'মোট বিল', value: currency(sales.fold(0.0, (a, x) => a + x.total)), emoji: '🧾')),
            const SizedBox(width: 10),
            Expanded(child: _Stat(label: 'মোট ${p.dueWord}', value: currency(totals.due), emoji: '⏳')),
          ]),
        if (p.isRetail) ...[
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _Stat(label: p.profitLabel, value: currency(totals.profit), emoji: '📈')),
            const SizedBox(width: 10),
            Expanded(child: _Stat(label: 'স্টকের মূল্য', value: currency(stockValue), emoji: '📦', onTap: widget.onStock)),
          ]),
        ],
        const SectionTitle('আয়ের চিত্র'),
        AppCard(padding: const EdgeInsets.fromLTRB(12, 14, 12, 8), child: BarChart(bars: _bars(s))),
        if (low.isNotEmpty) ...[
          SectionTitle('স্টক কম (${bnNumber(low.length)})', trailing: GestureDetector(onTap: widget.onStock, child: Text('সব দেখুন', style: ts(13, weight: FontWeight.w600, color: Brand.b600)))),
          for (final m in low.take(4))
            AppCard(
              margin: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                Expanded(child: Text(m.name, style: ts(14, weight: FontWeight.w600))),
                Text('${bnNumber(m.stock)} ${unitLabel(m.unit)}', style: ts(13, weight: FontWeight.w700, color: Brand.rose600)),
              ]),
            ),
        ],
        SectionTitle('সাম্প্রতিক লেনদেন', trailing: GestureDetector(onTap: widget.onSeeAll, child: Text('সব দেখুন', style: ts(13, weight: FontWeight.w600, color: Brand.b600)))),
        if (recent.isEmpty) const EmptyState(emoji: '🧾', text: 'এখনো কোনো লেনদেন নেই। নিচের বাটন থেকে প্রথম এন্ট্রি যোগ করুন।') else for (final x in recent) TxnTile(txn: x),
      ]),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.value, required this.tone});
  final String label;
  final String value;
  final Tone tone;
  @override
  Widget build(BuildContext context) {
    final t = context.tone(tone);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: context.isDark ? Colors.white.withValues(alpha: .07) : Colors.white.withValues(alpha: .75), borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: ts(11.5, color: context.colors.muted)),
        const SizedBox(height: 2),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: ts(17, weight: FontWeight.w800, color: t.fg))),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.emoji, this.onTap});
  final String label;
  final String value;
  final String emoji;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onTap,
        child: Row(children: [
          EmojiBadge(emoji, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11.5, color: context.colors.muted)),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: ts(15.5, weight: FontWeight.w800))),
            ]),
          ),
        ]),
      );
}
