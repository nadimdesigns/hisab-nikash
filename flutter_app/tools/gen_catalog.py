import re, subprocess, json, sys
def show(path):
    return subprocess.check_output(["git","-C","/home/user/hisab-nikash","show",f"origin/main:{path}"]).decode("utf-8")

def esc(s): return s.replace("\\","\\\\").replace("'","\\'").replace("$","\\$")
def num(x): 
    x=float(x); return str(int(x)) if x==int(x) else repr(x)

# ---------- shop catalog (retail types: categories of items, multi-select on the items page) ----------
cat_src = show("src/lib/shopCatalog.ts")
body = cat_src[cat_src.index("export const SHOP_CATALOG"):cat_src.index("export function getCurrentShopType")]
catalog = {}
cur_type = None; cur_cat = None; cur_prefix=None
for line in body.split("\n"):
    m = re.match(r"^  (\w+): \[\s*$", line)
    if m: cur_type = m.group(1); catalog[cur_type] = []; continue
    m = re.match(r'^    cat\("([^"]+)", "([^"]+)", \[\s*$', line)
    if m: cur_prefix, cur_cat = m.group(1), m.group(2); catalog[cur_type].append((cur_prefix, cur_cat, [])); continue
    m = re.match(r'^      \["([^"]+)", "(\w+)", ([\d.]+), ([\d.]+), (\d+), (\d+)\],?\s*$', line)
    if m and cur_type: catalog[cur_type][-1][2].append(m.groups()); continue
print({k: [(c, len(r)) for _, c, r in v] for k, v in catalog.items()}, file=sys.stderr)

# ---------- starter items (new accounts of the non-shop types) ----------
od = show("src/lib/onboardingData.ts")
body = od[od.index("export const STARTER_ITEMS"):od.index("export function starterItems")]
starter = {}
cur = None
for line in body.split("\n"):
    m = re.match(r"^  (\w+): \[\s*$", line)
    if m: cur = m.group(1); starter[cur] = []; continue
    m = re.match(r'^    \.\.\.group\("([^"]+)", "([^"]+)", \[(.*)\]\),\s*$', line)
    if m and cur:
        prefix, category, rows = m.groups()
        items = []
        for r in re.finditer(r'\["([^"]+)", "(\w+)", ([\d.]+), ([\d.]+), (\d+), (\d+)\]', rows):
            items.append(r.groups())
        for r in re.finditer(r'svc\("([^"]+)", ([\d.]+), ([\d.]+)\)', rows):
            n, c, s_ = r.groups(); items.append((n, "piece", c, s_, "999", "5"))
        starter[cur].append((prefix, category, items))
print({k: sum(len(i) for _,_,i in v) for k, v in starter.items()}, file=sys.stderr)

def item_dart(idp, cat, row):
    n,u,c,s_,st,ro = row
    return f"TemplateItem(id: '{idp}', name: '{esc(n)}', category: '{esc(cat)}', unit: '{u}', costPrice: {num(c)}, sellPrice: {num(s_)}, initialStock: {num(st)}, reorderLevel: {num(ro)})"

out = ["// GENERATED from the web app's src/lib/shopCatalog.ts and src/lib/onboardingData.ts. Do not edit by hand;",
       "// regenerate with tools/gen_catalog.py (see flutter_app/README.md).",
       "// ignore_for_file: lines_longer_than_80_chars",
       "import 'models.dart';","",
       "class CatalogCategory {","  const CatalogCategory(this.category, this.items);","  final String category;","  final List<TemplateItem> items;","}",""]
out.append("const Map<String, List<CatalogCategory>> shopCatalog = {")
for t, cats in catalog.items():
    out.append(f"  '{t}': [")
    for prefix, cat, rows in cats:
        out.append(f"    CatalogCategory('{esc(cat)}', [")
        for i, r in enumerate(rows):
            out.append("      " + item_dart(f"{prefix}-{cat}-{i+1}", cat, r) + ",")
        out.append("    ]),")
    out.append("  ],")
out.append("};\n")
out.append("const Map<String, List<TemplateItem>> starterItemsByType = {")
for t, groups in starter.items():
    out.append(f"  '{t}': [")
    for prefix, cat, rows in groups:
        for i, r in enumerate(rows):
            out.append("    " + item_dart(f"{prefix}-{cat}-{i+1}", cat, r) + ",")
    out.append("  ],")
out.append("};")
open(sys.argv[1], "w", encoding="utf-8").write("\n".join(out) + "\n")
