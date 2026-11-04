import sys
import re

sys.stdout.reconfigure(encoding='utf-8')

strings_path = r'output\SmartTickets\replica\hermes_clean_strings.txt'
with open(strings_path, 'r', encoding='utf-8') as f:
    lines = [line.strip() for line in f if line.strip()]

out_report = r'output\SmartTickets\replica\original_app_analysis.txt'

with open(out_report, 'w', encoding='utf-8') as out:
    out.write("================ 1. EXPO ROUTER ROUTES & PATHS ================\n")
    for l in lines:
        if (l.startswith('/(app)/') or l.startswith('/(tabs)/') or l.startswith('/(auth)/') or
            l.endswith('.tsx') or l.endswith('.ts')):
            if len(l) < 80 and not any(k in l for k in ['node_modules', 'expo-router/build']):
                out.write(f"Route: {l}\n")

    out.write("\n================ 2. SPANISH UI TITLES & HEADINGS ================\n")
    spanish_keywords = [
        'Estadística', 'Estadísticas', 'Gasto', 'Gastos', 'Presupuesto', 'Presupuestos',
        'Ticket', 'Tickets', 'Escanear', 'Cámara', 'Galería', 'Comercio', 'Tienda',
        'Categoría', 'Categorías', 'Total', 'Mes', 'Año', 'Semana', 'Día',
        'Producto', 'Productos', 'Comparador', 'Comparar', 'Precio', 'Precios',
        'Historial', 'Ahorro', 'Impuesto', 'IVA', 'Desglose', 'Exportar', 'CSV',
        'Perfil', 'Configuración', 'Alerta', 'Límite', 'Filtro', 'Filtrar', 'Buscar'
    ]

    seen = set()
    for l in lines:
        if 2 < len(l) < 90 and not l.startswith('http') and not l.startswith('android.') and not l.startswith('com.'):
            for kw in spanish_keywords:
                if re.search(r'\b' + re.escape(kw) + r'\b', l, re.IGNORECASE):
                    if l not in seen and any(c.isalpha() for c in l):
                        seen.add(l)
                        out.write(f"[{kw}] {l}\n")
                    break

print(f"Report written to {out_report}")
