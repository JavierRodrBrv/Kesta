import re

strings_file = r'output\SmartTickets\replica\hermes_exact_strings.txt'
with open(strings_file, 'r', encoding='utf-8') as f:
    strings = [l.strip() for l in f if l.strip()]

print(f"Loaded {len(strings)} strings.")

screens_info = {
    'Analytics & Statistics': ['gasto', 'estadistica', 'estadística', 'spending', 'chart', 'categor', 'tienda', 'mensual', 'anual', 'semana', 'media', 'medio', 'analisis', 'análisis'],
    'Budgets / Presupuestos': ['presupuesto', 'budget', 'límite', 'limite', 'alerta', 'excedido', 'restante'],
    'Products & Price Comparison': ['comparador', 'comparar', 'precio', 'producto', 'barato', 'caro', 'ahorro', 'tracking', 'evolución', 'evolucion'],
    'Tickets List & Filters': ['ticket', 'recibo', 'filtro', 'filtrar', 'ordenar', 'fecha', 'comercio', 'buscar', 'búsqueda'],
    'Ticket Details & Editing': ['desglose', 'iva', 'impuesto', 'unidades', 'precio unitario', 'total', 'subtotal', 'editar ticket', 'eliminar ticket'],
    'Profile & Settings': ['perfil', 'cuenta', 'moneda', 'idioma', 'exportar', 'csv', 'premium', 'suscripción']
}

report_path = r'output\SmartTickets\replica\screen_by_screen_parity_report.txt'
with open(report_path, 'w', encoding='utf-8') as out:
    for category, kws in screens_info.items():
        out.write(f"\n{'='*30} {category.upper()} {'='*30}\n")
        matched = []
        for s in strings:
            # Filter out code fragments like function calls or CSS
            if any(k in s.lower() for k in kws) and not any(bad in s for bad in ['{', '}', '()', '=>', 'function', ';', 'px', 'http', 'margin', 'padding']):
                if 2 < len(s) < 120 and s not in matched:
                    matched.append(s)
        for m in sorted(matched, key=lambda x: (len(x), x)):
            out.write(f"- {m}\n")
        print(f"{category}: {len(matched)} strings")

print(f"\nReport written to {report_path}")
