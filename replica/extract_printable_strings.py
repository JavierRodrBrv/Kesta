import re

bundle_path = r'output\SmartTickets\replica\temp_inspect\assets\index.android.bundle'
with open(bundle_path, 'rb') as f:
    raw_data = f.read()

# In Hermes, strings can be UTF-8
# Let's find all sequences of printable ASCII and Latin-1 supplement (Spanish chars)
# \x20-\x7E (ASCII printable)
# \xC0-\xFF (UTF-8 lead and continuation bytes)
regex = re.compile(rb'[\x20-\x7E\xC2-\xFD]{3,}')
raw_matches = regex.findall(raw_data)

clean_strings = []
for m in raw_matches:
    try:
        s = m.decode('utf-8')
        s_clean = s.strip()
        if len(s_clean) >= 3:
            clean_strings.append(s_clean)
    except:
        pass

out_path = r'output\SmartTickets\replica\extracted_strings_all.txt'
with open(out_path, 'w', encoding='utf-8') as f:
    for s in clean_strings:
        f.write(s + '\n')

print(f"Extracted {len(clean_strings)} strings to {out_path}")

# Now let's find all lines containing interesting keywords
keywords = [
    'gasto', 'ticket', 'presupuesto', 'categor', 'tienda', 'estadistica', 'estadística',
    'mes', 'año', 'semana', 'producto', 'precio', 'iva', 'resumen', 'analytics',
    'spending', 'budget', 'receipt', 'chart', 'summary', 'filter', 'store'
]

matches_file = r'output\SmartTickets\replica\matched_features.txt'
matched_lines = []
for s in clean_strings:
    s_lower = s.lower()
    if any(k in s_lower for k in keywords):
        if len(s) < 150 and not s.startswith('http') and not s.startswith('com.') and not s.startswith('android.'):
            matched_lines.append(s)

with open(matches_file, 'w', encoding='utf-8') as f:
    for m in matched_lines:
        f.write(m + '\n')

print(f"Found {len(matched_lines)} matching feature strings saved to {matches_file}")
