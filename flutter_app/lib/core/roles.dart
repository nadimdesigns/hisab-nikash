// The four kinds of people around a shop (the shop app only):
//   admin    the account owner (phone + PIN, exists already)
//   customer সদস্য: the shop's customers (kept as customer profiles, with what each owes)
//   employee কর্মচারী: staff the admin lists
//   supplier সরবরাহকারী: sellers the shop buys from (past purchases are listed too)
// The admin creates the people. Own logins for the customer / employee / supplier roles come later; for now a role
// is the kind of person in the admin's lists. The employee and supplier lists sync in the `meta` records
// (`person:<role>:<name>`), which the web app ignores, so they never show up as customers there.

enum AccountRole {
  admin('admin', 'অ্যাডমিন', 'অ্যাডমিন', '🛡️'),
  customer('customer', 'সদস্য', 'সদস্য', '👥'),
  employee('employee', 'কর্মচারী', 'কর্মচারী', '🧑‍💼'),
  supplier('supplier', 'সরবরাহকারী', 'সরবরাহকারী', '🚚');

  const AccountRole(this.id, this.label, this.plural, this.icon);
  final String id;
  final String label;
  final String plural;
  final String icon;

  /// The people lists in the order of the tabs.
  static const listed = [customer, employee, supplier];

  static AccountRole? byId(String? id) {
    for (final r in values) {
      if (r.id == id) return r;
    }
    return null;
  }
}

/// An employee or a supplier the admin keeps in the lists (customers stay `CustomerProfile`s).
class RolePerson {
  RolePerson({required this.role, required this.name, this.phone, this.address, this.title, this.notes, Map<String, dynamic>? extra})
      : extra = extra ?? const {};

  final AccountRole role; // employee or supplier
  final String name;
  String? phone;
  String? address;

  /// Employee: the job (দায়িত্ব / পদ). Supplier: the company.
  String? title;
  String? notes;
  final Map<String, dynamic> extra;

  static const _known = {'role', 'name', 'phone', 'address', 'title', 'notes'};

  /// The id of this person's `meta` record.
  String get recordId => recordIdOf(role, name);
  static String recordIdOf(AccountRole role, String name) => 'person:${role.id}:${name.trim()}';

  static bool isRecordId(String id) => id.startsWith('person:');

  static RolePerson? fromJson(Map<String, dynamic> j) {
    final role = AccountRole.byId(j['role'] as String?);
    final name = (j['name'] is String ? j['name'] as String : '').trim();
    if ((role != AccountRole.employee && role != AccountRole.supplier) || name.isEmpty) return null;
    String? s(String k) => j[k] is String && (j[k] as String).trim().isNotEmpty ? j[k] as String : null;
    return RolePerson(
      role: role!,
      name: name,
      phone: s('phone'),
      address: s('address'),
      title: s('title'),
      notes: s('notes'),
      extra: {for (final e in j.entries) if (!_known.contains(e.key)) e.key: e.value},
    );
  }

  Map<String, dynamic> toJson() => {
        ...extra,
        'role': role.id,
        'name': name,
        if (phone != null) 'phone': phone,
        if (address != null) 'address': address,
        if (title != null) 'title': title,
        if (notes != null) 'notes': notes,
      };
}

/// What the shop has bought from one supplier.
class SupplierRow {
  SupplierRow(this.name);
  final String name;
  int purchases = 0;
  double total = 0;
  String? lastDate;
  RolePerson? person;
}
