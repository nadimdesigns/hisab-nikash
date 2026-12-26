import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../core/auth.dart';
import '../core/cloud_sync.dart';
import '../core/format.dart';
import '../core/profiles.dart';
import '../core/roles.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/updater.dart';
import '../ui/widgets.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final store = context.watch<ShopStore>();
    final sync = context.watch<CloudSync>();
    final app = context.watch<AppState>();
    final c = context.colors;
    final syncText = switch (sync.state) {
      SyncState.syncing => 'সিঙ্ক হচ্ছে…',
      SyncState.error => 'সিঙ্ক করা যায়নি, আবার চেষ্টা হবে',
      SyncState.offline => 'অফলাইন',
      SyncState.idle => sync.lastSyncedAt == null ? 'প্রস্তুত' : 'সিঙ্ক হয়েছে · ${formatDate(sync.lastSyncedAt!, 'time')}',
    };
    return SafeArea(
      bottom: false,
      child: ListView(padding: EdgeInsets.fromLTRB(16, 14, 16, pageBottomPad(context)), children: [
        Text('অ্যাকাউন্ট', style: ts(22, weight: FontWeight.w800)),
        const SizedBox(height: 14),
        if (isRetailShopType(store.shopType)) ...[
          AppCard(
            padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('দোকানের নাম', style: ts(13, color: c.muted)),
                  const SizedBox(height: 4),
                  Text(store.displayName, style: ts(17, weight: FontWeight.w800)),
                ]),
              ),
              IconButton(
                tooltip: 'নাম বদলান',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _editName(context, store),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          _RolesCard(store: store),
          const SizedBox(height: 14),
        ],
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _Row('ফোন', toBengaliDigits(auth.phone ?? '—')),
            const Divider(height: 24),
            _Row('হিসাবের ধরন', '${store.profile.homeIcon}  ${typeTitle(store.shopType ?? 'other')}'),
            const Divider(height: 24),
            _Row('ক্লাউড সিঙ্ক', '☁️ $syncText'),
            const Divider(height: 24),
            const _VersionRow(),
            const Divider(height: 24),
            _Row('অ্যাপ সংস্করণ', appVersionLabel),
          ]),
        ),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('অ্যাপ থিম', style: ts(13, color: c.muted)),
            const SizedBox(height: 10),
            PillTabs(
              labels: const ['☀️ লাইট', '🌙 ডার্ক', '💻 সিস্টেম'],
              index: ThemeMode.values.indexOf(app.themeMode) == 0 ? 2 : (app.themeMode == ThemeMode.light ? 0 : 1),
              onChanged: (i) => app.setThemeMode([ThemeMode.light, ThemeMode.dark, ThemeMode.system][i]),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), side: BorderSide(color: context.tone(Tone.rose).border)),
          onPressed: () async {
            if (!await confirm(context, 'সাইন আউট করবেন?', body: 'আপনার হিসাব ক্লাউডে সংরক্ষিত আছে। আবার লগইন করলে ফিরে পাবেন।', yes: 'সাইন আউট')) return;
            await sync.syncNow();
            await auth.signOut();
          },
          child: Text('সাইন আউট', style: ts(15, weight: FontWeight.w700, color: Brand.rose600)),
        ),
      ]),
    );
  }
}

Future<void> _editName(BuildContext context, ShopStore store) async {
  final ctrl = TextEditingController(text: store.displayName);
  final name = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('দোকানের নাম', style: ts(17, weight: FontWeight.w700)),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        maxLength: 40,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(hintText: 'দোকানের নাম লিখুন'),
        onSubmitted: (v) => Navigator.pop(c, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text('বাতিল', style: ts(14, weight: FontWeight.w600))),
        TextButton(onPressed: () => Navigator.pop(c, ctrl.text), child: Text('সেভ', style: ts(14, weight: FontWeight.w700))),
      ],
    ),
  );
  if (name == null || name.trim().isEmpty) return;
  store.setShopName(name);
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: ts(13.5, color: context.colors.muted)),
        const SizedBox(width: 16),
        Expanded(child: Text(value, textAlign: TextAlign.right, style: ts(14.5, weight: FontWeight.w600))),
      ]);
}

/// The installed release and the running over-the-air patch, so an update can be checked on the phone.
class _VersionRow extends StatefulWidget {
  const _VersionRow();
  @override
  State<_VersionRow> createState() => _VersionRowState();
}

class _VersionRowState extends State<_VersionRow> {
  final Future<int?> patch = ShorebirdAppUpdater().currentPatch();

  @override
  Widget build(BuildContext context) => FutureBuilder<int?>(
        future: patch,
        builder: (context, snap) => _Row('অ্যাপ সংস্করণ', snap.data == null ? appVersion : '$appVersion · আপডেট ${snap.data}'),
      );
}

/// The four roles of a shop account: the signed-in admin and the three kinds of people the admin keeps.
class _RolesCard extends StatelessWidget {
  const _RolesCard({required this.store});
  final ShopStore store;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final counts = {
      AccountRole.admin: 1,
      AccountRole.customer: store.customers.length,
      AccountRole.employee: store.employees.length,
      AccountRole.supplier: store.suppliers.length,
    };
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('অ্যাকাউন্টের ভূমিকা', style: ts(13, color: c.muted)),
        const SizedBox(height: 10),
        for (final r in AccountRole.values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              Text(r.icon, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Expanded(child: Text(r == AccountRole.admin ? '${r.label} (আপনি)' : r.label, style: ts(14.5, weight: r == AccountRole.admin ? FontWeight.w800 : FontWeight.w600))),
              if (r != AccountRole.admin) Text(bnNumber(counts[r]!), style: ts(14.5, weight: FontWeight.w700, color: c.muted)),
            ]),
          ),
      ]),
    );
  }
}
