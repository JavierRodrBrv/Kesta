import struct

bundle_path = r'output\SmartTickets\replica\temp_inspect\assets\index.android.bundle'
with open(bundle_path, 'rb') as f:
    data = f.read(256)

print("Header (first 256 bytes hex):")
for i in range(0, 256, 16):
    line_bytes = data[i:i+16]
    hex_str = ' '.join(f'{b:02x}' for b in line_bytes)
    ascii_str = ''.join(chr(b) if 32 <= b <= 126 else '.' for b in line_bytes)
    print(f"{i:04x}: {hex_str:<48}  {ascii_str}")

# Let's inspect 32-bit uints in the first 128 bytes
uints = struct.unpack('<32I', data[:128])
for i, u in enumerate(uints):
    print(f"[{i*4:03d}]: {u} (0x{u:08x})")
