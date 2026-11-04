import re

bundle_path = r'output\SmartTickets\replica\temp_inspect\assets\index.android.bundle'
with open(bundle_path, 'r', encoding='utf-8', errors='ignore') as f:
    text = f.read()

def search_around_string(target, before=500, after=2000):
    pos = 0
    found = []
    while True:
        idx = text.find(target, pos)
        if idx == -1:
            break
        found.append(idx)
        pos = idx + len(target)
    print(f"Found {len(found)} occurrences of '{target}'")
    for i, idx in enumerate(found):
        print(f"\n--- Occurrence {i+1} at {idx} ---")
        start = max(0, idx - before)
        end = min(len(text), idx + after)
        print(text[start:end])

print("=== SEARCHING FOR TABS / INDEX ===")
search_around_string('/(app)/(tabs)/index.tsx', 100, 1000)
search_around_string('/(app)/(tabs)/_layout.tsx', 100, 1000)
search_around_string('/(app)/(tabs)/tickets.tsx', 100, 1000)
search_around_string('/category-analysis.tsx', 100, 1000)
search_around_string('/calendar-view.tsx', 100, 1000)
