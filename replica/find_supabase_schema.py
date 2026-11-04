import re

bundle_path = r'output\SmartTickets\replica\temp_inspect\assets\index.android.bundle'
with open(bundle_path, 'r', encoding='utf-8', errors='ignore') as f:
    text = f.read()

# Search for supabase rest queries
queries = set()
for m in re.finditer(r'([a-zA-Z0-9_\-]+)\?select=([^"\'&\s]+)', text):
    queries.add(f"GET {m.group(1)}?select={m.group(2)}")

for m in re.finditer(r'from\(["\']([a-zA-Z0-9_\-]+)["\']\)', text):
    queries.add(f"from('{m.group(1)}')")

for m in re.finditer(r'rpc\(["\']([a-zA-Z0-9_\-]+)["\']', text):
    queries.add(f"rpc('{m.group(1)}')")

print("=== SUPABASE QUERIES & TABLES IN ORIGINAL APP ===")
for q in sorted(queries):
    print(q)
