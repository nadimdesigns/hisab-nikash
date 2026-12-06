import 'models.dart';

enum TxnKind { sale, credit, purchase, payment }

/// One line of the "recent activity" / accounting lists: a sale, a purchase or a payment received.
class Txn {
  Txn({required this.kind, required this.id, required this.date, required this.title, required this.subtitle, required this.amount, this.sale});
  final TxnKind kind;
  final String id;
  final String date;
  final String title;
  final String subtitle;
  final double amount;
  final Sale? sale;

  /// Money coming in (green) vs going out (rose).
  bool get isIncome => kind != TxnKind.purchase;
}

enum Period { today, month, year, all }

DateTime periodStart(Period p, [DateTime? now]) {
  final n = now ?? DateTime.now();
  switch (p) {
    case Period.today:
      return DateTime(n.year, n.month, n.day);
    case Period.month:
      return DateTime(n.year, n.month, 1);
    case Period.year:
      return DateTime(n.year, 1, 1);
    case Period.all:
      return DateTime.fromMillisecondsSinceEpoch(0);
  }
}

bool inPeriod(String iso, Period p) {
  final d = DateTime.tryParse(iso);
  return d != null && !d.toLocal().isBefore(periodStart(p));
}

/// What was actually received for a sale (a credit sale counts what has been paid so far).
double receivedOf(Sale s) => s.isCredit ? (s.amountPaid ?? 0) : s.total;

class Totals {
  Totals(this.income, this.expense, this.profit, this.due);
  final double income;
  final double expense;
  final double profit;
  final double due;
  double get net => income - expense;
}

Totals totalsFor(List<Sale> sales, List<Purchase> purchases) {
  final income = sales.fold(0.0, (s, x) => s + receivedOf(x));
  final expense = purchases.fold(0.0, (s, x) => s + x.total);
  final profit = sales.fold(0.0, (s, x) => s + (x.total - x.cost));
  final due = sales.fold(0.0, (s, x) => s + (x.isCredit ? x.outstanding : 0));
  return Totals(income, expense, profit, due);
}

/// Savings of a personal account: everything received minus everything spent.
({double income, double expense, double savings}) savingsOf(List<Sale> sales, List<Purchase> purchases) {
  final t = totalsFor(sales, purchases);
  return (income: t.income, expense: t.expense, savings: t.income - t.expense);
}

List<Txn> buildTxns({required List<Sale> sales, required List<Purchase> purchases, required List<PaymentEntry> payments}) {
  final out = <Txn>[
    for (final s in sales)
      Txn(
        kind: s.isCredit ? TxnKind.credit : TxnKind.sale,
        id: s.id,
        date: s.date,
        title: s.customer.isEmpty ? 'অজানা' : s.customer,
        subtitle: s.items.map((i) => i.name).join(', '),
        amount: s.total,
        sale: s,
      ),
    for (final p in purchases)
      Txn(kind: TxnKind.purchase, id: p.id, date: p.date, title: p.supplier.isEmpty ? 'অজানা' : p.supplier, subtitle: p.items.map((i) => i.name).join(', '), amount: p.total),
    for (final p in payments)
      Txn(kind: TxnKind.payment, id: p.id, date: p.date, title: p.customer, subtitle: (p.note ?? '').isEmpty ? 'বাকি আদায়' : p.note!, amount: p.amount),
  ];
  out.sort((a, b) => b.date.compareTo(a.date));
  return out;
}
