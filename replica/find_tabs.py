import re

strings_file = r'output\SmartTickets\replica\hermes_exact_strings.txt'
with open(strings_file, 'r', encoding='utf-8') as f:
    strings = [l.strip() for l in f if l.strip()]

tab_strings = []
for s in strings:
    if any(k in s.lower() for k in ['tabbar', 'tab_bar', 'tabbaricon', 'tabbarlabel', 'maintabs', 'bottomtab']):
        tab_strings.append(s)

print(f"Found {len(tab_strings)} tab strings:")
for t in tab_strings[:30]:
    print(f"  {t}")
