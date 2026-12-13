# Reportes comerciales y extracciones analíticas — PapeleriaClick

Los procedimientos se encuentran en `sql/06_sp_comerciales_analiticos.sql` y los ejemplos de ejecución en `sql/07_pruebas_exec.sql`. Las ventas válidas corresponden a pedidos confirmados, en preparación, enviados o entregados. El ingreso neto es cantidad por precio histórico menos descuento de línea, sin envío. Los montos se expresan en CRC.

## 1. Reportes comerciales

| Reporte | Ejemplo de EXEC | Resultado esperado |
|---|---|---|
| R1 — Top 5 clientes | `EXEC R1_Top5Clientes '20260101', '20261231';` | Hasta cinco clientes ordenados por monto comprado descendente; incluye pedidos y productos distintos. Desempate por cantidad de pedidos descendente e identificador ascendente. |
| R2 — Matriz cliente-categoría | `EXEC R2_MatrizClienteCategoria;` | Una fila por cliente y una columna por categoría, con ingreso neto acumulado y cero cuando no hay compras. |
| R3 — Ventas mensuales por marca | `EXEC R3_VentasMensualesMarca 2026;` | Doce filas por marca, incluso meses sin ventas. Con 20 marcas, 240 filas. |
| R4 — Evolución mensual | `EXEC R4_EvolucionMensual 2026;` | Doce meses con ventas, pedidos distintos y ticket promedio. Sin ventas: cero ingresos, cero pedidos y ticket NULL. |
| R5 — Productos más vendidos | `EXEC R5_ProductosMasVendidos '20260101', '20261231';` | Dos resultados de hasta diez productos: por unidades y por ingresos, con marca y categoría. Desempate por la otra métrica descendente y luego IdProducto ascendente. |
| R6 — Inventario crítico | `EXEC R6_InventarioCritico;` | Productos con stock inferior al mínimo, unidades faltantes y costo estimado de reposición. |
| R7 — Rentabilidad | `EXEC R7_Rentabilidad 'PRODUCTO';` | Ingreso neto, costo histórico y utilidad bruta por producto, ordenados por utilidad descendente. Admite también `CATEGORIA`. |
| R8 — Clientes sin compras | `EXEC R8_ClientesSinCompras;` | Clientes sin pedidos válidos en todo el historial. Si se indican ambas fechas, clientes sin compras válidas en ese período. |
| R9 — Comparación temporal | `EXEC R9_ComparacionTemporal 2026;` | Doce meses con ventas actuales, anteriores y variaciones absoluta y porcentual. En enero no existe mes anterior; ambas variaciones son NULL. Si el mes anterior tiene ventas cero, la variación porcentual es NULL. |
| R10 — Resumen de pedidos | `EXEC R10_ResumenPedidos;` | Una fila por pedido, incluyendo pendientes y cancelados, con cliente, fecha, estado, número de líneas y total. Admite filtros de fecha y estado. |

### Técnicas SQL utilizadas

| Técnica | Reporte | Aplicación |
|---|---|---|
| HAVING | R6 | `HAVING i.StockActual<i.StockMinimo` identifica inventario crítico. |
| Subconsulta / EXISTS | R8 | `NOT EXISTS` identifica clientes sin compras válidas. |
| Función de ventana | R9 | `LAG(Ventas) OVER(ORDER BY Mes)` recupera ventas del mes anterior. |
| Agrupación de varias tablas | R9 | Agrupa por mes después de unir meses, Pedido y DetallePedido. |
| Resultado matricial | R2 | `PIVOT` dinámico de ingresos por cliente y categoría. |

Evidencias: [R1–R4](../evidencias/Reportes_R1_R4.png), [R5–R8](../evidencias/Reportes_R5_R8.png), [R9–R10](../evidencias/Reportes_R9_R10.png).

## 2. Extracciones analíticas

Los tipos indicados corresponden a las expresiones SQL de salida. Los identificadores y conteos no tienen unidad monetaria. Salvo donde se indica expresamente, no se esperan valores NULL en las salidas normales.

### A1 — Detalle de ventas plano

- SP: `A1_DetalleVentasPlano`.
- Granularidad: una línea de pedido válido.
- Clave: IdDetallePedido.
- Parámetros: @FechaInicio DATE y @FechaFin DATE, obligatorios, ambos inclusive.
- Ejemplo: `EXEC A1_DetalleVentasPlano '20260101', '20261231';`

| Columna | Tipo SQL | Unidad / significado |
|---|---|---|
| IdDetallePedido | INT | Identificador de línea |
| IdPedido | INT | Identificador de pedido |
| FechaPedido | DATETIME2(0) | Fecha y hora de compra |
| IdCliente | INT | Identificador de cliente |
| SKU | VARCHAR(30) | Código de producto |
| IdCategoria | INT | Identificador de categoría |
| Categoria | NVARCHAR(100) | Nombre de categoría |
| IdMarca | INT | Identificador de marca |
| Marca | NVARCHAR(100) | Nombre de marca |
| Cantidad | INT | Unidades adquiridas |
| PrecioHistorico | DECIMAL(12,2) | CRC por unidad |
| Descuento | DECIMAL(16,2) | CRC por línea |
| IngresoNeto | DECIMAL(16,2) | CRC por línea, sin envío |

**Comprobación:** clave única y suma de ingresos igual al total anual de R4. Esperado: sin duplicados y conciliación de ingresos. Obtenido en el CSV: 91 filas, 91 claves distintas y 161200.00 CRC. Los importes mensuales de R4 registrados son 77700.00, 49300.00, 28400.00 y 5800.00 (enero, febrero, abril y diciembre), con cero en los restantes meses; suman 161200.00 CRC.

CSV: [A1_DetalleVentas.csv](../exportaciones/A1_DetalleVentas.csv).

### A2 — Serie mensual por categoría

- SP: `A2_SerieMensualCategoria`.
- Granularidad: una categoría por mes.
- Clave: InicioMes + IdCategoria.
- Parámetro: @Anio INT, año calendario.
- Ejemplo: `EXEC A2_SerieMensualCategoria 2026;`

| Columna | Tipo SQL | Unidad / significado |
|---|---|---|
| InicioMes | DATE | Primer día del mes |
| IdCategoria | INT | Identificador de categoría |
| Unidades | INT | Unidades vendidas |
| IngresoNeto | DECIMAL(38,2) | CRC por categoría y mes |

Los meses sin ventas presentan cero, no NULL.

**Comprobación:** 12 meses por cada categoría. Esperado: 12 × 15 = 180 filas. Obtenido: 180 filas en el CSV, con ingresos acumulados de 161200.00 CRC. A diferencia de R2, que presenta categorías como columnas por cliente sin filtro temporal, A2 presenta categorías como filas por mes y año.

CSV: [A2_VentasCategoriaMes.csv](../exportaciones/A2_VentasCategoriaMes.csv).

### A3 — Perfil de clientes a fecha de corte

- SP: `A3_PerfilClientesCorte`.
- Granularidad: un cliente registrado hasta la fecha de corte.
- Clave: IdCliente + FechaCorte.
- Parámetro: @FechaCorte DATE, obligatorio e inclusive.
- Ejemplo: `EXEC A3_PerfilClientesCorte '20260228';`

| Columna | Tipo SQL | Unidad / significado |
|---|---|---|
| IdCliente | INT | Identificador de cliente |
| FechaCorte | DATE | Fecha de referencia |
| DiasDesdeUltimaCompra | INT | Días desde última compra válida; NULL si no existe |
| NumeroPedidos | INT | Pedidos válidos hasta el corte; cero si no existen |
| MontoAcumulado | DECIMAL(16,2) | CRC acumulados hasta el corte; cero si no existen |

Se utiliza el último estado del historial hasta el corte, no el estado actual del pedido.

**Comprobación:** clientes sin compras al corte y exclusión de compras posteriores. Esperado: cliente 19 sin compras al 28 de febrero, aunque realizó una compra en diciembre. Obtenido: cliente 19 con días NULL, cero pedidos y monto 0.00; el CSV contiene 20 clientes. La compra posterior figura en A1 con fecha 6 de diciembre y no se incorpora al perfil de febrero.

CSV: [A3_ComportamientoClientes.csv](../exportaciones/A3_ComportamientoClientes.csv).

### A4 — Canasta de productos

- SP: `A4_CanastaProductos`.
- Granularidad: un par no ordenado de SKU distintos comprado en uno o más pedidos válidos.
- Clave: SKU_A + SKU_B.
- Parámetros: @FechaInicio DATE y @FechaFin DATE, opcionales conjuntamente; ambos inclusive. Ambos NULL consultan todo el historial.
- Ejemplo: `EXEC A4_CanastaProductos '20260101', '20261231';`

| Columna | Tipo SQL | Unidad / significado |
|---|---|---|
| SKU_A | VARCHAR(30) | Primer SKU en orden ascendente |
| SKU_B | VARCHAR(30) | Segundo SKU en orden ascendente |
| PedidosConElPar | INT | Cantidad de pedidos distintos que contienen ambos productos |

**Comprobación:** un pedido con tres SKU distintos genera tres pares, independientemente de sus cantidades. Esperado para pedido 1: P001–P002, P001–P003 y P002–P003. Obtenido: las tres combinaciones están en el CSV; el par P001–P002 aparece en 30 pedidos. La salida contiene 31 pares. El conteo agregado incluye todos los pedidos del período, no solo el pedido 1.

CSV: [A4_ProductosCompradosJuntos.csv](../exportaciones/A4_ProductosCompradosJuntos.csv).

### A5 — Calidad de datos

- SP: `A5_CalidadDatos`.
- Granularidad: un control de calidad.
- Clave: Control.
- Parámetros: ninguno.
- Ejemplo: `EXEC A5_CalidadDatos;`

| Columna | Tipo SQL | Unidad / significado |
|---|---|---|
| Control | VARCHAR(23) | Código de control |
| RegistrosEvaluados | INT | Registros de la población evaluada |
| RegistrosConIncidencia | INT | Registros con defecto |
| PorcentajeIncidencia | DECIMAL(6,2) | Porcentaje; NULL si no hay registros evaluados |

| Control | Población | Incidencia |
|---|---|---|
| SKU_DUPLICADO | Producto | Producto cuyo SKU coincide con otro producto |
| CATEGORIA_AUSENTE | Producto | Producto sin categoría referenciada existente |
| TOTAL_PEDIDO_NO_CONCILIA | Pedido (todos los estados) | Diferencia absoluta mayor a 0.01 CRC entre total y neto de líneas más envío |
| STOCK_NEGATIVO | Inventario | Registro con stock inferior a cero |

**Comprobación:** esperado en datos válidos: cero incidencias. Obtenido en el CSV: cero incidencias en los cuatro controles; 180 productos, 180 registros de inventario y 32 pedidos evaluados según corresponda.

Para demostrar un defecto, `07_pruebas_exec.sql` incrementa temporalmente en 100 CRC el total del pedido 1 dentro de una transacción, ejecuta A5 y revierte con ROLLBACK, sin desactivar restricciones. Resultado esperado: una incidencia de conciliación entre 32 pedidos (3.13 %), y cero después de revertir. Resultado registrado durante las pruebas previas: una incidencia (3.13 %); el CSV de datos válidos presenta cero. Adjuntar la captura específica de la prueba del defecto si no está incluida en las evidencias.

CSV: [A5_CalidadDatos.csv](../exportaciones/A5_CalidadDatos.csv).

Evidencias analíticas: [A1–A4](../evidencias/Analiticas_A1_A4.png), [A2–A5](../evidencias/Analiticas_A2_A5.png).
