import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth.dart';
import 'config.dart';
import 'flavor.dart';
import 'models.dart';
import 'roles.dart';
import 'store.dart';
import 'sync_core.dart';

enum SyncState { idle, syncing, offline, error }

/// Keeps this device's shop data and the cloud copy (table `hisab_nikash_records`) in step, the same way the
/// web app does (see sync_core.dart for the merge rules). Runs by itself: on start, after sign-in, when the
/// app comes to the foreground, shortly after a local change and every 15 s while open.
class CloudSync extends ChangeNotifier with WidgetsBindingObserver {
  CloudSync(this._prefs, this._auth, this._store);
  final SharedPreferences _prefs;
  final AuthService _auth;
  final ShopStore _store;

  static const _pageSize = 1000;
  static const _pushBatch = 100;
  static const _overlap = Duration(seconds: 5);
  static const _poll = Duration(seconds: 15);
  static const _retry = Duration(seconds: 3);

  SyncState state = SyncState.idle;
  DateTime? lastSyncedAt;

  bool _running = false;
  bool _rerun = false;
  int _nextRunAt = 0;
  int _failures = 0;
  int _lastStamp = 0;
  Timer? _timer;
  Timer? _debounce;
  String? _lastSig;

  SupabaseClient get _db => Supabase.instance.client;

  String get _metaKey => 'acct:${_auth.userId}:hisab-nikash-sync-v1';
  String get _project => Uri.parse(supabaseUrl).host;

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _store.addListener(_onLocalChange);
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _syncIfNeeded());
    unawaited(syncNow());
  }

  void stop() {
    WidgetsBinding.instance.removeObserver(this);
    _store.removeListener(_onLocalChange);
    _timer?.cancel();
    _debounce?.cancel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(syncNow());
  }

  void _onLocalChange() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), _syncIfNeeded);
  }

  // ---- bookkeeping ----------------------------------------------------------------------------------

  SyncMeta _loadMeta() {
    try {
      final raw = _prefs.getString(_metaKey);
      if (raw != null) return adoptMeta(SyncMeta.fromJson((jsonDecode(raw) as Map).cast<String, dynamic>()), _project);
    } catch (_) {}
    return SyncMeta(project: _project);
  }

  void _saveMeta(SyncMeta m) => _prefs.setString(_metaKey, jsonEncode(m.toJson()));

  int _nextStamp() {
    _lastStamp = [DateTime.now().millisecondsSinceEpoch, _lastStamp + 1].reduce((a, b) => a > b ? a : b);
    return _lastStamp;
  }

  // ---- the app's stores <-> records -------------------------------------------------------------------

  Live _readLive() {
    final live = <String, String>{};
    for (final p in _store.products) {
      live[keyOf('products', p.id)] = stableJson(p.toJson());
    }
    for (final s in _store.sales) {
      live[keyOf('sales', s.id)] = stableJson(s.toJson());
    }
    for (final p in _store.purchases) {
      live[keyOf('purchases', p.id)] = stableJson(p.toJson());
    }
    for (final d in _store.dues) {
      live[keyOf('dues', d.id)] = stableJson(d.toJson());
    }
    for (final p in _store.payments) {
      live[keyOf('payments', p.id)] = stableJson(p.toJson());
    }
    for (final e in _store.customerProfiles.entries) {
      live[keyOf('profiles', e.key)] = stableJson(e.value.toJson());
    }
    for (final e in _store.roster) {
      live[keyOf('meta', e.recordId)] = stableJson(e.toJson());
    }
    for (final name in _store.hiddenServices) {
      live[keyOf('meta', 'hidden:$name')] = stableJson({'name': name});
    }
    if (_store.shopType != null) live[keyOf('meta', 'shopType')] = stableJson({'value': _store.shopType});
    if (_store.shopName != null) live[keyOf('meta', 'shopName')] = stableJson({'value': _store.shopName});
    return live;
  }

  List<T> _list<T>(Live live, SyncMeta meta, String coll, T Function(Map<String, dynamic>) f) =>
      sortNewestFirst(coll, recordsOf(live, meta, coll)).whereType<Map>().map((m) => f(m.cast<String, dynamic>())).toList();

  void _writeBack(Set<String> changed, Live live, SyncMeta meta) {
    _store.replaceFromSync(
      newProducts: changed.contains('products') ? _list(live, meta, 'products', Product.fromJson) : null,
      newSales: changed.contains('sales') ? _list(live, meta, 'sales', Sale.fromJson) : null,
      newPurchases: changed.contains('purchases') ? _list(live, meta, 'purchases', Purchase.fromJson) : null,
      newDues: changed.contains('dues') ? _list(live, meta, 'dues', DueEntry.fromJson) : null,
      newPayments: changed.contains('payments') ? _list(live, meta, 'payments', PaymentEntry.fromJson) : null,
      newProfiles: changed.contains('profiles')
          ? {
              for (final r in recordsOf(live, meta, 'profiles'))
                if (r.value is Map) r.id: CustomerProfile.fromJson((r.value as Map).cast<String, dynamic>())
            }
          : null,
      newRoster: changed.contains('meta')
          ? [
              for (final r in recordsOf(live, meta, 'meta'))
                if (RolePerson.isRecordId(r.id) && r.value is Map) ...[RolePerson.fromJson((r.value as Map).cast<String, dynamic>())].whereType<RolePerson>()
            ]
          : null,
      newHiddenServices: changed.contains('meta')
          ? {
              for (final r in recordsOf(live, meta, 'meta'))
                if (r.id.startsWith('hidden:')) r.id.substring('hidden:'.length)
            }
          : null,
    );
    if (changed.contains('meta')) {
      final v = recordsOf(live, meta, 'meta').where((r) => r.id == 'shopType').firstOrNull?.value;
      final t = v is Map ? v['value'] : null;
      // Only fills a gap: the account's type is settled by the server copy, never swapped by a sync.
      if (t is String && _store.shopType == null) _store.setShopType(t);
      final n = recordsOf(live, meta, 'meta').where((r) => r.id == 'shopName').firstOrNull?.value;
      final name = n is Map ? n['value'] : null;
      if (name is String && name != _store.shopName) _store.setShopName(name, fromSync: true);
    }
  }

  // ---- network ----------------------------------------------------------------------------------------

  Future<({List<RemoteRow> rows, String? maxSynced})> _pull(String? cursor) async {
    final rows = <RemoteRow>[];
    var from = cursor ?? '1970-01-01T00:00:00Z';
    String? maxSynced;
    for (var page = 0; page < 500; page++) {
      final data = await _db
          .from(flavor.table)
          .select('coll,id,data,deleted,ts,synced_at')
          .gt('synced_at', from)
          .order('synced_at', ascending: true)
          .limit(_pageSize);
      if (data.isEmpty) break;
      for (final r in data) {
        rows.add(RemoteRow(coll: r['coll'] as String, id: r['id'] as String, data: r['data'], deleted: r['deleted'] == true, ts: (r['ts'] as num).toInt()));
      }
      maxSynced = data.last['synced_at'] as String;
      from = maxSynced;
      if (data.length < _pageSize) break;
    }
    return (rows: rows, maxSynced: maxSynced);
  }

  Future<void> _push(List<PushRow> rows) async {
    for (var i = 0; i < rows.length; i += _pushBatch) {
      final batch = rows.sublist(i, i + _pushBatch > rows.length ? rows.length : i + _pushBatch);
      await _db.rpc(flavor.pushRpc, params: {'records': batch.map((r) => r.toJson()).toList()});
    }
  }

  Future<bool> _runOnce() async {
    if (_auth.userId == null || _db.auth.currentSession == null || !_store.loaded || _store.accountId != _auth.userId) return false;

    final before = _loadMeta();
    final pulled = await _pull(before.cursor);

    // Everything from reading the device's records to writing them back is synchronous, so an edit made while
    // the download ran is stamped first and never overwritten.
    var meta = _loadMeta();
    final live = _readLive();
    final stamped = stampLocal(meta, live, _nextStamp());
    meta = stamped.meta;
    if (stamped.suspicious.isNotEmpty) meta.cursor = null;
    final merged = applyRemote(meta, live, pulled.rows);
    meta = merged.meta;
    meta.cursor = pulled.maxSynced != null ? DateTime.parse(pulled.maxSynced!).subtract(_overlap).toUtc().toIso8601String() : before.cursor;
    if (merged.changed.isNotEmpty) _writeBack(merged.changed, merged.live, meta);
    _saveMeta(meta);

    final dirty = dirtyRows(meta);
    if (dirty.isNotEmpty) {
      await _push(dirty);
      meta = markPushed(meta, dirty);
      _saveMeta(meta);
    }
    return true;
  }

  void _setState(SyncState s, {DateTime? at}) {
    state = s;
    if (at != null) lastSyncedAt = at;
    notifyListeners();
  }

  Future<void> syncNow() async {
    if (_running) {
      _rerun = true;
      return;
    }
    _running = true;
    _setState(SyncState.syncing);
    try {
      final synced = await _runOnce();
      _failures = 0;
      _nextRunAt = DateTime.now().millisecondsSinceEpoch + (synced ? _poll : _retry).inMilliseconds;
      _setState(SyncState.idle, at: synced ? DateTime.now() : null);
    } catch (_) {
      _failures += 1;
      final wait = (_retry.inMilliseconds * (1 << (_failures - 1).clamp(0, 4))).clamp(0, _poll.inMilliseconds);
      _nextRunAt = DateTime.now().millisecondsSinceEpoch + wait;
      _setState(SyncState.error);
    } finally {
      _running = false;
      if (_rerun) {
        _rerun = false;
        unawaited(syncNow());
      }
    }
  }

  /// Cheap check (no network): is there something edited here the cloud does not have yet?
  Future<void> _syncIfNeeded() async {
    if (_running) return;
    if (DateTime.now().millisecondsSinceEpoch >= _nextRunAt) return unawaited(syncNow());
    if (_auth.userId == null || !_store.loaded) return;
    final live = _readLive();
    final sig = '${live.length}:${live.values.fold<int>(0, (a, b) => a ^ b.hashCode)}';
    if (sig == _lastSig) return;
    _lastSig = sig;
    final stamped = stampLocal(_loadMeta(), live, _nextStamp());
    if (dirtyRows(stamped.meta).isNotEmpty || stamped.suspicious.isNotEmpty) unawaited(syncNow());
  }
}
