bundle_path = r'output\SmartTickets\replica\temp_inspect\assets\index.android.bundle'
with open(bundle_path, 'rb') as f:
    data = f.read()

storage_size = 1666338
known_str = b'/(app)/(tabs)/index.tsx'
known_pos = data.find(known_str)

# We know known_pos is inside stringStorage.
# So storage_start <= known_pos and storage_start + storage_size > known_pos.
# Therefore: known_pos - storage_size < storage_start <= known_pos.
min_start = max(0, known_pos - storage_size)
max_start = known_pos

print(f"Known pos: {known_pos}")
print(f"Candidate storage_start between {min_start} and {max_start}")

# In Hermes, string storage is preceded by the overflow table, which is preceded by the string table.
# String table size = 60303 * 4 = 241212.
# Overflow table size = 788 * 8 = 6304.
# Total tables size = 247516.
# If storage starts at S, then table starts at S - 247516.
# Let's search for S such that the string table contains valid offsets into [0, storage_size).

found_s = None
for s in range(min_start, max_start + 1, 4):
    tbl_start = s - 247516
    if tbl_start < 128:
        continue
    # Check if first entry has offset 0
    import struct
    e0, = struct.unpack_from('<I', data, tbl_start)
    off0 = e0 & 0x7FFFFF
    len0 = (e0 >> 23) & 0xFF
    if off0 == 0 and 0 < len0 < 50:
        # Check next 5 entries
        valid = True
        prev_off = 0
        for j in range(1, 10):
            ej, = struct.unpack_from('<I', data, tbl_start + j * 4)
            off_j = ej & 0x7FFFFF
            len_j = (ej >> 23) & 0xFF
            if off_j < prev_off or off_j > storage_size or len_j > 255:
                valid = False
                break
            prev_off = off_j
        if valid:
            print(f"Found storage start at {s}, table start at {tbl_start}!")
            found_s = s
            break

if found_s:
    tbl_start = found_s - 247516
    strings = []
    for i in range(60303):
        e, = struct.unpack_from('<I', data, tbl_start + i * 4)
        off = e & 0x7FFFFF
        length = (e >> 23) & 0xFF
        is_utf16 = (e >> 31) & 1
        s_bytes = data[found_s + off : found_s + off + (length * 2 if is_utf16 else length)]
        try:
            if is_utf16:
                strings.append(s_bytes.decode('utf-16le', errors='ignore'))
            else:
                strings.append(s_bytes.decode('utf-8', errors='ignore'))
        except:
            strings.append('')
    
    print(f"Successfully extracted {len(strings)} strings!")
    with open(r'output\SmartTickets\replica\hermes_all_strings.txt', 'w', encoding='utf-8') as out:
        for s in strings:
            out.write(s + '\n')
    print("Saved to hermes_all_strings.txt")
