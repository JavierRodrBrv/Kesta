bundle_path = r'output\SmartTickets\replica\temp_inspect\assets\index.android.bundle'
with open(bundle_path, 'rb') as f:
    data = f.read()

known_str = b'/(app)/(tabs)/index.tsx'
known_pos = data.find(known_str)

# In stringStorage, strings are stored sequentially without null terminators, but length-delimited in the table.
# Let's see the bytes around known_pos:
chunk = data[known_pos - 500 : known_pos + 500]
print("Around known_pos:")
# Let's decode as latin-1 or utf-8
print(chunk.decode('latin-1', errors='replace'))
