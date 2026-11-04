import struct

bundle_path = r'output\SmartTickets\replica\temp_inspect\assets\index.android.bundle'
with open(bundle_path, 'rb') as f:
    data = f.read()

# Let's inspect header around byte 88
# In Hermes:
# magic: 8 bytes (magic + version)
# sourceHash: 20 bytes (SHA1) or 32 bytes (SHA256)
# fileLength: 4 bytes
# globalCodeIndex: 4 bytes
# functionCount: 4 bytes (40731)
# stringKindCount: 4 bytes
# identifierCount: 4 bytes
# stringCount: 4 bytes (60303)
# overflowStringCount: 4 bytes (788)
# stringStorageSize: 4 bytes (1666338)

string_count = 60303
overflow_count = 788
storage_size = 1666338

# Let's find where the string storage starts.
# We know the string storage contains known strings like 'spendingByMonth' or '/(app)/(tabs)/index.tsx'
known_str = b'/(app)/(tabs)/index.tsx'
known_pos = data.find(known_str)
print(f"Known string '{known_str.decode()}' found at offset {known_pos}")

# If string storage ends around known_pos, let's see where string storage begins
# The SmallStringTable has 60303 * 4 bytes = 241,212 bytes.
# OverflowStringTable has 788 * 8 bytes = 6,304 bytes.
# Total table size ~ 247,516 bytes.
# Let's check table start offset:
# Header is at 0..128
# Let's search table offset:
table_start = 128
table_data = data[table_start : table_start + string_count * 4]

# Let's verify if table_start is 128 or what:
# Each entry in SmallStringTable:
# offset: 23 bits, length: 8 bits, isUTF16: 1 bit
# Entry = offset | (length << 23) | (isUTF16 << 31)
# Let's test a few candidate header sizes:
for hdr_size in [88, 96, 104, 112, 120, 128, 136, 144, 160]:
    candidate_table = data[hdr_size : hdr_size + string_count * 4]
    storage_start = hdr_size + string_count * 4 + overflow_count * 8
    # Let's test entry 0, 1, 2
    e0, = struct.unpack_from('<I', candidate_table, 0)
    len0 = (e0 >> 23) & 0xFF
    off0 = e0 & 0x7FFFFF
    if off0 == 0 and 0 < len0 < 50:
        s0 = data[storage_start + off0 : storage_start + off0 + len0]
        print(f"Success! Hdr size: {hdr_size}, Storage start: {storage_start}, First string: {s0}")
        # Extract all strings!
        all_strings = []
        for i in range(string_count):
            e, = struct.unpack_from('<I', candidate_table, i * 4)
            s_len = (e >> 23) & 0xFF
            s_off = e & 0x7FFFFF
            is_utf16 = (e >> 31) & 1
            if is_utf16 == 0:
                s_bytes = data[storage_start + s_off : storage_start + s_off + s_len]
                try:
                    all_strings.append(s_bytes.decode('utf-8'))
                except:
                    all_strings.append(s_bytes.decode('latin-1'))
            else:
                s_bytes = data[storage_start + s_off : storage_start + s_off + s_len * 2]
                try:
                    all_strings.append(s_bytes.decode('utf-16le'))
                except:
                    pass
        print(f"Extracted {len(all_strings)} strings!")
        with open(r'output\SmartTickets\replica\hermes_all_strings.txt', 'w', encoding='utf-8') as out:
            for s in all_strings:
                out.write(s + '\n')
        break
