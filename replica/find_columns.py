import re

strings_file = r'output\SmartTickets\replica\hermes_exact_strings.txt'
with open(strings_file, 'r', encoding='utf-8') as f:
    strings = [l.strip() for l in f if l.strip()]

print(f"Loaded {len(strings)} strings.")

matches = []
for s in strings:
    if any(k in s.lower() for k in ['store_name', 'purchase_date', 'total_amount', 'user_id', 'ticket_id', 'product_id', 'category_id', 'select', 'insert', 'rpc', 'tickets', 'receipts']):
        if len(s) < 150:
            matches.append(s)

print(f"Found {len(matches)} schema / query strings:")
for m in matches:
    print(f"  {m}")
