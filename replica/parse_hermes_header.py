import struct

bundle_path = r'output\SmartTickets\replica\temp_inspect\assets\index.android.bundle'
with open(bundle_path, 'rb') as f:
    data = f.read()

# Check magic
magic, version = struct.unpack_from('<II', data, 0)
print(f"Magic: {hex(magic)}, Version: {version}")

# In Hermes v89-98:
# Header:
# 0: magic (4)
# 4: version (4)
# 8: sha1/hash (32 or 20)
# Let's inspect fields after byte 40
fields = struct.unpack_from('<12I', data, 40)
for i, val in enumerate(fields):
    print(f"Field {i} (offset {40 + i*4}): {val} ({hex(val)})")
