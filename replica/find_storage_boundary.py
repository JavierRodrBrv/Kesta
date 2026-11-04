bundle_path = r'output\SmartTickets\replica\temp_inspect\assets\index.android.bundle'
with open(bundle_path, 'rb') as f:
    data = f.read()

storage_size = 1666338
known_pos = data.find(b'/(app)/(tabs)/index.tsx')

# Let's search backward from known_pos for where strings begin
# Strings are mostly ASCII letters and punctuation (bytes 32..126)
# Non-strings (bytecode, offsets, tables) have lots of binary bytes (< 32, > 127)
pos = known_pos
while pos > 0:
    # check 64 bytes
    block = data[pos-64:pos]
    printable = sum(1 for b in block if 32 <= b <= 126)
    if printable < 40: # too many non-printable bytes
        break
    pos -= 64

print(f"Strings transition around pos: {pos}")

# Now let's refine:
for p in range(max(0, pos - 128), pos + 128):
    # check if from p to p+storage_size is the storage
    if p <= known_pos < p + storage_size:
        block_before = data[p-16:p]
        block_after = data[p:p+16]
        # print candidate
        pass

print(f"Candidate storage start ~ {pos}")
# Let's inspect data[pos-64 : pos+64]
print("Bytes around transition:")
for i in range(pos-32, pos+64, 16):
    line = data[i:i+16]
    hex_s = ' '.join(f'{b:02x}' for b in line)
    asc_s = ''.join(chr(b) if 32 <= b <= 126 else '.' for b in line)
    print(f"{i:06x}: {hex_s:<48}  {asc_s}")
