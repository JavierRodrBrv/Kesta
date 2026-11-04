bundle_path = r'output\SmartTickets\replica\temp_inspect\assets\index.android.bundle'
with open(bundle_path, 'rb') as f:
    data = f.read()

# Split by null bytes
raw_parts = data.split(b'\x00')
strings = []
for p in raw_parts:
    try:
        decoded = p.decode('utf-8', errors='ignore').strip()
        if len(decoded) >= 3 and any(c.isalnum() for c in decoded):
            strings.append(decoded)
    except:
        pass

print(f"Extracted {len(strings)} null-delimited strings.")

# Write all to hermes_clean_strings.txt
with open(r'output\SmartTickets\replica\hermes_clean_strings.txt', 'w', encoding='utf-8') as f:
    for s in strings:
        f.write(s + '\n')

print("Saved to hermes_clean_strings.txt")
