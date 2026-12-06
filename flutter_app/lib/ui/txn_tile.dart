import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/txns.dart';
import 'widgets.dart';

/// One row of recent activity / the accounting list.
class TxnTile extends StatelessWidget {
  const TxnTile({super.key, required this.txn, this.onTap, this.onLongPress});
  final Txn txn;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final income = txn.isIncome;
    final tone = income ? Tone.green : Tone.rose;
    final t = context.tone(tone);
    final label = switch (txn.kind) {
      TxnKind.sale => 'নগদ',
      TxnKind.credit => 'বাকি',
      TxnKind.purchase => 'খরচ',
      TxnKind.payment => 'আদায়',
    };
    final d = parseDate(txn.date);
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      behavior: HitTestBehavior.opaque,
      child: AppCard(
        margin: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          EmojiBadge(income ? '↓' : '↑', tone: tone, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(txn.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14.5, weight: FontWeight.w700)),
              if (txn.subtitle.isNotEmpty) Text(txn.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12, color: c.muted)),
              Text(d == null ? '' : '${formatDate(d, 'd MMM')} · ${formatDate(d, 'time')}', style: ts(11, color: c.muted)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${income ? '+' : '−'} ${currency(txn.amount)}', style: ts(14.5, weight: FontWeight.w800, color: t.fg)),
            Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: t.cardStart, borderRadius: BorderRadius.circular(10)),
              child: Text(label, style: ts(10.5, weight: FontWeight.w700, color: t.fg)),
            ),
          ]),
        ]),
      ),
    );
  }
}
