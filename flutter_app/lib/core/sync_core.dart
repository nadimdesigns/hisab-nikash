// Pure logic of the cloud sync (no network, no storage): which records changed on this device, how records
// from the cloud are merged in, and what still has to be pushed. A port of the web app's cloudSyncCore.ts,
// so both apps settle conflicts the same way: per record, the later edit (`ts`) wins, deletes are tombstones.
import 'dart:convert';

import 'models.dart';

const colls = ['products', 'sales', 'purchases', 'dues', 'payments', 'profiles', 'meta'];

/// What this device knows about one record. `json` is the record as stable JSON (null when deleted).
class Tracked {
  Tracked({required this.ts, required this.json, required this.deleted, required this.dirty});
  int ts;
  String? json;
  bool deleted;
  bool dirty;

  Tracked copy({bool? dirty}) => Tracked(ts: ts, json: json, deleted: deleted, dirty: dirty ?? this.dirty);

  Map<String, dynamic> toJson() => {'ts': ts, 'json': json, 'deleted': deleted, 'dirty': dirty};
  factory Tracked.fromJson(Map<String, dynamic> j) => Tracked(
        ts: (j['ts'] as num?)?.toInt() ?? 0,
        json: j['json'] as String?,
        deleted: j['deleted'] == true,
        dirty: j['dirty'] == true,
      );
}

class SyncMeta {
  SyncMeta({this.cursor, Map<String, Tracked>? records, this.project}) : records = records ?? {};

  /// Latest server time (`synced_at`) seen when pulling; the next pull asks for newer rows.
  String? cursor;
  Map<String, Tracked> records;

  /// The Supabase project these marks belong to; marks from another project are not valid here.
  String? project;

  Map<String, dynamic> toJson() => {'cursor': cursor, 'project': project, 'records': records.map((k, v) => MapEntry(k, v.toJson()))};

  factory SyncMeta.fromJson(Map<String, dynamic> j) => SyncMeta(
        cursor: j['cursor'] as String?,
        project: j['project'] as String?,
        records: ((j['records'] as Map?) ?? {}).map((k, v) => MapEntry(k.toString(), Tracked.fromJson((v as Map).cast<String, dynamic>()))),
      );

  SyncMeta copy() => SyncMeta(cursor: cursor, project: project, records: {for (final e in records.entries) e.key: e.value.copy()});
}

/// A row as stored in the cloud.
class RemoteRow {
  RemoteRow({required this.coll, required this.id, required this.data, required this.deleted, required this.ts});
  final String coll;
  final String id;
  final Object? data;
  final bool deleted;
  final int ts;
}

class PushRow {
  PushRow({required this.coll, required this.id, required this.data, required this.deleted, required this.ts});
  final String coll;
  final String id;
  final Object? data;
  final bool deleted;
  final int ts;

  Map<String, dynamic> toJson() => {'coll': coll, 'id': id, 'data': data, 'deleted': deleted, 'ts': ts};
}

/// Records currently on this device: `coll:id` -> stable JSON.
typedef Live = Map<String, String>;

String keyOf(String coll, String id) => '$coll:$id';

({String coll, String id}) splitKey(String key) {
  final i = key.indexOf(':');
  return (coll: key.substring(0, i), id: key.substring(i + 1));
}

/// A collection suddenly losing most of its records (storage cleared, store not loaded) is not a user's delete.
const _massLossMin = 6;
const _massLossShare = 0.5;

class StampResult {
  StampResult(this.meta, this.suspicious);
  final SyncMeta meta;
  final List<String> suspicious;
}

/// Compares the records on the device with what was last seen: new / changed -> `ts = now`, dirty;
/// gone -> tombstone with `ts = now`, dirty.
StampResult stampLocal(SyncMeta prev, Live live, int now) {
  final records = {for (final e in prev.records.entries) e.key: e.value};

  final gone = <String>[];
  final trackedLive = <String, int>{};
  for (final e in prev.records.entries) {
    if (e.value.deleted) continue;
    final coll = splitKey(e.key).coll;
    trackedLive[coll] = (trackedLive[coll] ?? 0) + 1;
    if (!live.containsKey(e.key)) gone.add(e.key);
  }
  final goneByColl = <String, List<String>>{};
  for (final key in gone) {
    goneByColl.putIfAbsent(splitKey(key).coll, () => []).add(key);
  }

  final suspicious = <String>[];
  for (final e in goneByColl.entries) {
    final keys = e.value;
    if (keys.length >= _massLossMin && keys.length >= (trackedLive[e.key] ?? 0) * _massLossShare) {
      suspicious.add(e.key);
      // Forget them: the cloud copy (if there is one) comes back as "new" on the next pull.
      for (final key in keys) {
        records.remove(key);
      }
    } else {
      for (final key in keys) {
        records[key] = Tracked(ts: now, json: null, deleted: true, dirty: true);
      }
    }
  }

  for (final e in live.entries) {
    final t = records[e.key];
    if (t == null || t.deleted || t.json != e.value) {
      records[e.key] = Tracked(ts: now, json: e.value, deleted: false, dirty: true);
    }
  }
  return StampResult(SyncMeta(cursor: prev.cursor, project: prev.project, records: records), suspicious);
}

class MergeResult {
  MergeResult(this.meta, this.live, this.changed);
  final SyncMeta meta;
  final Live live;
  final Set<String> changed;
}

/// Merges rows from the cloud into the device's records. A newer edit wins; on an equal time the cloud's
/// version wins (so every device ends up with the same data).
MergeResult applyRemote(SyncMeta prev, Live live, List<RemoteRow> rows) {
  final records = {for (final e in prev.records.entries) e.key: e.value};
  final nextLive = {...live};
  final changed = <String>{};

  for (final row in rows) {
    if (!colls.contains(row.coll)) continue;
    final key = keyOf(row.coll, row.id);
    final t = records[key];
    final json = row.deleted ? null : stableJson(row.data);
    if (t != null) {
      if (t.ts > row.ts) continue; // this device's edit is newer; it gets pushed
      if (t.ts == row.ts && t.json == json && t.deleted == row.deleted) {
        records[key] = t.copy(dirty: false);
        continue;
      }
    }
    records[key] = Tracked(ts: row.ts, json: json, deleted: row.deleted, dirty: false);
    if (row.deleted) {
      if (nextLive.containsKey(key)) {
        nextLive.remove(key);
        changed.add(row.coll);
      }
    } else if (nextLive[key] != json) {
      nextLive[key] = json!;
      changed.add(row.coll);
    }
  }
  return MergeResult(SyncMeta(cursor: prev.cursor, project: prev.project, records: records), nextLive, changed);
}

/// Records edited on this device that the cloud has not got yet.
List<PushRow> dirtyRows(SyncMeta meta) {
  final rows = <PushRow>[];
  for (final e in meta.records.entries) {
    if (!e.value.dirty) continue;
    final k = splitKey(e.key);
    rows.add(PushRow(coll: k.coll, id: k.id, data: e.value.json == null ? null : jsonDecode(e.value.json!), deleted: e.value.deleted, ts: e.value.ts));
  }
  return rows;
}

/// After a successful push: records that were not edited again meanwhile are in sync.
SyncMeta markPushed(SyncMeta meta, List<PushRow> sent) {
  final records = {for (final e in meta.records.entries) e.key: e.value};
  for (final row in sent) {
    final key = keyOf(row.coll, row.id);
    final t = records[key];
    if (t != null && t.dirty && t.ts == row.ts) records[key] = t.copy(dirty: false);
  }
  return SyncMeta(cursor: meta.cursor, project: meta.project, records: records);
}

/// Marks from another project (or written before the project was recorded) are not valid: everything is uploaded again.
SyncMeta adoptMeta(SyncMeta meta, String project) {
  if (meta.project == project) return meta;
  return SyncMeta(cursor: null, project: project, records: {for (final e in meta.records.entries) e.key: e.value.copy(dirty: true)});
}

class RecordOf {
  RecordOf(this.id, this.value, this.ts);
  final String id;
  final Object? value;
  final int ts;
}

/// The records of one collection as parsed objects (for rebuilding the local lists).
List<RecordOf> recordsOf(Live live, SyncMeta meta, String coll) {
  final prefix = '$coll:';
  final out = <RecordOf>[];
  for (final e in live.entries) {
    if (!e.key.startsWith(prefix)) continue;
    out.add(RecordOf(e.key.substring(prefix.length), jsonDecode(e.value), meta.records[e.key]?.ts ?? 0));
  }
  return out;
}

int _dateMs(Object? v) {
  final d = v is Map ? v['date'] : null;
  final t = d is String ? DateTime.tryParse(d)?.millisecondsSinceEpoch : null;
  return t ?? 0;
}

/// Newest first, the way the app keeps its lists. Items: most recently added/edited first.
List<Object?> sortNewestFirst(String coll, List<RecordOf> items) {
  final sorted = [...items];
  if (coll == 'products') {
    sorted.sort((a, b) => b.ts.compareTo(a.ts));
  } else {
    sorted.sort((a, b) {
      final c = _dateMs(b.value).compareTo(_dateMs(a.value));
      return c != 0 ? c : b.ts.compareTo(a.ts);
    });
  }
  return sorted.map((e) => e.value).toList();
}
