import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/roles.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/txns.dart';
import '../ui/txn_tile.dart';
import '../ui/widgets.dart';

// The employee and supplier lists of the shop app (the customer list is the plain customers list in people_page.dart).

bool _matches(String name, String q) => q.trim().isEmpty || name.toLowerCase().contains(q.trim().toLowerCase());

/// The body of the কর্মচারী / সরবরাহকারী tab: summary, search, add button and the list.
List<Widget> roleSection(BuildContext context, AccountRole role, String q, ValueChanged<String> onSearch) {
  final s = context.watch<ShopStore>();
  final c = context.colors;
  final isEmployee = role == AccountRole.employee;
  final employees = s.employees;
  final suppliers = s.suppliers;
  final count = isEmployee ? employees.length : suppliers.length;
  final totalBought = suppliers.fold(0.0, (a, e) => a + e.total);
  return [
    ToneCard(
      tone: Tone.brand,
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        Expanded(child: Text(isEmployee || totalBought <= 0 ? (isEmployee ? 'মোট কর্মচারী' : 'মোট সরবরাহকারী') : '${bnNumber(count)} জন সরবরাহকারী', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14, weight: FontWeight.w600, color: context.tone(Tone.brand).fg))),
        const SizedBox(width: 8),
        if (isEmployee || totalBought <= 0)
          Text(bnNumber(count), style: ts(22, weight: FontWeight.w800, color: context.tone(Tone.brand).fg))
        else
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('মোট ক্রয়', style: ts(11.5, color: c.muted)),
            Text(currency(totalBought), style: ts(20, weight: FontWeight.w800, color: context.tone(Tone.brand).fg)),
          ]),
      ]),
    ),
    const SizedBox(height: 12),
    TextField(onChanged: onSearch, style: ts(15), decoration: InputDecoration(hintText: '${role.label} খুঁজুন', prefixIcon: const Icon(Icons.search))),
    const SizedBox(height: 12),
    FilledButton.icon(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      onPressed: () => showRolePersonSheet(context, role: role),
      icon: const Icon(Icons.person_add_alt_1, size: 20),
      label: Text('নতুন ${role.label}', style: ts(15, weight: FontWeight.w700, color: Colors.white)),
    ),
    const SizedBox(height: 12),
    if (count == 0)
      EmptyState(emoji: role.icon, text: 'এখনো কোনো ${role.label} নেই')
    else if (isEmployee)
      for (final e in employees.where((e) => _matches(e.name, q)))
        AppCard(
          margin: const EdgeInsets.only(bottom: 8),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RolePersonPage(role: role, name: e.name))),
          child: Row(children: [
            EmojiBadge(role.icon, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14.5, weight: FontWeight.w700)),
                if ((e.title ?? '').isNotEmpty || (e.phone ?? '').isNotEmpty)
                  Text([if ((e.title ?? '').isNotEmpty) e.title!, if ((e.phone ?? '').isNotEmpty) toBengaliDigits(e.phone!)].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12, color: c.muted)),
              ]),
            ),
            Icon(Icons.chevron_right, color: c.muted),
          ]),
        )
    else
      for (final r in suppliers.where((e) => _matches(e.name, q)))
        AppCard(
          margin: const EdgeInsets.only(bottom: 8),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RolePersonPage(role: role, name: r.name))),
          child: Row(children: [
            EmojiBadge(role.icon, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14.5, weight: FontWeight.w700)),
                Text(r.purchases == 0 ? (r.person?.title ?? 'এখনো ক্রয় নেই') : '${bnNumber(r.purchases)}টি ক্রয় · মোট ${currency(r.total)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12, color: c.muted)),
              ]),
            ),
            Icon(Icons.chevron_right, color: c.muted),
          ]),
        ),
  ];
}

/// Add (or, with [existing], edit) an employee or a supplier.
void showRolePersonSheet(BuildContext context, {required AccountRole role, RolePerson? existing, String? fixedName}) {
  final store = context.read<ShopStore>();
  final isEmployee = role == AccountRole.employee;
  final name = TextEditingController(text: existing?.name ?? fixedName ?? '');
  final phone = TextEditingController(text: existing?.phone ?? '');
  final title = TextEditingController(text: existing?.title ?? '');
  final address = TextEditingController(text: existing?.address ?? '');
  final notes = TextEditingController(text: existing?.notes ?? '');
  String? orNull(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
  showAppSheet<void>(
    context,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(existing == null && fixedName == null ? 'নতুন ${role.label}' : '${role.label}ের তথ্য', style: ts(18, weight: FontWeight.w800)),
          const SizedBox(height: 14),
          LabeledField(label: 'নাম', controller: name, hint: 'নাম লিখুন', autofocus: existing == null && fixedName == null),
          const SizedBox(height: 12),
          LabeledField(label: 'ফোন (ঐচ্ছিক)', controller: phone, number: true, hint: '০১XXXXXXXXX'),
          const SizedBox(height: 12),
          LabeledField(label: isEmployee ? 'দায়িত্ব / পদ (ঐচ্ছিক)' : 'কোম্পানি (ঐচ্ছিক)', controller: title, hint: isEmployee ? 'যেমন: সেলসম্যান' : 'কোম্পানির নাম'),
          const SizedBox(height: 12),
          LabeledField(label: 'ঠিকানা (ঐচ্ছিক)', controller: address, hint: 'ঠিকানা'),
          const SizedBox(height: 12),
          LabeledField(label: 'নোট (ঐচ্ছিক)', controller: notes, hint: 'নোট'),
          const SizedBox(height: 18),
          Cta(
            label: 'সংরক্ষণ',
            onPressed: () {
              final n = name.text.trim();
              if (n.isEmpty) return toast(ctx, 'নাম লিখুন', error: true);
              final renamed = existing != null && existing.name != n;
              if (renamed) store.removePerson(role, existing.name);
              store.upsertPerson(RolePerson(
                role: role,
                name: n,
                phone: orNull(phone),
                title: orNull(title),
                address: orNull(address),
                notes: orNull(notes),
                extra: existing?.extra,
              ));
              Navigator.pop(ctx);
            },
          ),
        ]),
      ),
    ),
  );
}

/// One employee or supplier: the details, and for a supplier what was bought from them.
class RolePersonPage extends StatelessWidget {
  const RolePersonPage({super.key, required this.role, required this.name});
  final AccountRole role;
  final String name;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ShopStore>();
    final c = context.colors;
    final person = s.personOf(role, name);
    final isSupplier = role == AccountRole.supplier;
    final purchases = isSupplier ? s.purchases.where((e) => e.supplier.trim() == name).toList() : const <Never>[];
    final txns = isSupplier ? buildTxns(sales: const [], purchases: s.purchases.where((e) => e.supplier.trim() == name).toList(), payments: const []) : const <Txn>[];
    final total = isSupplier ? s.purchases.where((e) => e.supplier.trim() == name).fold(0.0, (a, e) => a + e.total) : 0.0;
    final lines = <String>[
      if ((person?.title ?? '').isNotEmpty) '${role == AccountRole.employee ? '💼' : '🏢'} ${person!.title}',
      if ((person?.phone ?? '').isNotEmpty) '📞 ${toBengaliDigits(person!.phone!)}',
      if ((person?.address ?? '').isNotEmpty) '📍 ${person!.address}',
      if ((person?.notes ?? '').isNotEmpty) '📝 ${person!.notes}',
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(name, style: ts(18, weight: FontWeight.w800)),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(tooltip: 'তথ্য বদলান', icon: const Icon(Icons.edit_outlined), onPressed: () => showRolePersonSheet(context, role: role, existing: person, fixedName: person == null ? name : null)),
          if (person != null)
            IconButton(
              tooltip: 'মুছুন',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final nav = Navigator.of(context);
                final store = context.read<ShopStore>();
                if (await confirm(context, '$name কে ${role.label} তালিকা থেকে মুছবেন?', body: isSupplier ? 'আগের ক্রয়ের হিসাব থাকবে।' : null, yes: 'মুছুন')) {
                  store.removePerson(role, name);
                  nav.pop();
                }
              },
            ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 40), children: [
        ToneCard(
          tone: Tone.brand,
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              EmojiBadge(role.icon, size: 44),
              const SizedBox(width: 12),
              Expanded(child: Text(role.label, style: ts(13, weight: FontWeight.w600, color: context.tone(Tone.brand).fg))),
            ]),
            if (isSupplier) ...[
              const SizedBox(height: 10),
              Text('মোট ক্রয়', style: ts(12.5, color: c.muted)),
              Text(currency(total), style: ts(30, weight: FontWeight.w800, color: context.tone(Tone.brand).fg)),
            ],
            if (lines.isNotEmpty) const SizedBox(height: 8),
            for (final l in lines) Padding(padding: const EdgeInsets.only(top: 2), child: Text(l, style: ts(13.5, color: c.muted))),
          ]),
        ),
        if (isSupplier) ...[
          SectionTitle('ক্রয় (${bnNumber(purchases.length)})'),
          if (txns.isEmpty) const EmptyState(emoji: '🧾', text: 'এই সরবরাহকারীর কাছ থেকে এখনো ক্রয় নেই') else for (final t in txns) TxnTile(txn: t),
        ],
      ]),
    );
  }
}
