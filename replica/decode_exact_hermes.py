import struct

bundle_path = r'output\SmartTickets\replica\temp_inspect\assets\index.android.bundle'
with open(bundle_path, 'rb') as f:
    data = f.read()

storage_start = 888156
overflow_count = 788
string_count = 60303

overflow_table_start = storage_start - overflow_count * 8
small_table_start = overflow_table_start - string_count * 4

print(f"Small table start: {small_table_start}")
print(f"Overflow table start: {overflow_table_start}")
print(f"Storage start: {storage_start}")

# Check first 5 entries of small table
for i in range(5):
    entry, = struct.unpack_from('<I', data, small_table_start + i * 4)
    off = entry & 0x7FFFFF
    length = (entry >> 23) & 0xFF
    is_utf16 = (entry >> 31) & 1
    s_bytes = data[storage_start + off : storage_start + off + length]
    print(f"Entry {i}: off={off}, len={length}, utf16={is_utf16}, str={s_bytes}")

strings = []
for i in range(string_count):
    entry, = struct.unpack_from('<I', data, small_table_start + i * 4)
    off = entry & 0x7FFFFF
    length = (entry >> 23) & 0xFF
    is_utf16 = (entry >> 31) & 1
    if length == 255: # Overflow entry!
        # Handled in overflow table
        pass
    s_bytes = data[storage_start + off : storage_start + off + (length * 2 if is_utf16 else length)]
    try:
        s = s_bytes.decode('utf-16le' if is_utf16 else 'utf-8')
    except:
        s = s_bytes.decode('latin-1', errors='replace')
    strings.append(s)

# Also decode overflow strings
for j in range(overflow_count):
    off, length = struct.unpack_from('<II', data, overflow_table_start + j * 8)
    s_bytes = data[storage_start + off : storage_start + off + length]
    try:
        s = s_bytes.decode('utf-8')
    except:
        s = s_bytes.decode('latin-1', errors='replace')
    strings.append(s)

print(f"Total extracted strings: {len(strings)}")
out_file = r'output\SmartTickets\replica\hermes_exact_strings.txt'
with open(out_file, 'w', encoding='utf-8') as f:
    for s in strings:
        f.write(s + '\n')
print(f"Saved to {out_file}!")
