# Justificaciones técnicas — PapeleriaClick

## 1. Normalización de la base de datos (3FN)

El modelo está compuesto por 25 tablas y se diseñó siguiendo los principios de la Tercera Forma Normal (3FN), con redundancias controladas para atender las necesidades del negocio.

- **1FN:** los atributos almacenan valores individuales y los grupos repetitivos se representan en tablas independientes, como DetallePedido e ImagenProducto.
- **2FN:** los atributos que no forman parte de la clave dependen de la clave completa. Por ejemplo, la cantidad en DetalleCarrito depende de la combinación de cliente y producto.
- **3FN:** se separan los datos que dependen de otras entidades. La ubicación se estructura mediante Provincia, Canton y Distrito, evitando repetir los nombres geográficos en cada dirección.

### Redundancias controladas

- **Pedido:** se conservan IdCliente e IdDireccionCliente para facilitar el análisis de compras por cliente. La clave foránea compuesta garantiza que la dirección pertenezca al cliente seleccionado. IdDistritoEntrega y DireccionExactaEntrega conservan el destino histórico. TotalPedido e IdEstadoPedido se mantienen junto con los detalles y el historial de estados para facilitar las consultas; los procedimientos operativos mantienen su consistencia.
- **Pago:** Revertido se almacena junto con FechaReversion. Una restricción CHECK garantiza la coherencia entre ambos atributos.
- **Inventario:** StockActual conserva el saldo disponible, mientras que MovimientoInventario registra sus variaciones. Los procedimientos operativos actualizan ambos dentro de la misma transacción.

El diseño reduce la redundancia innecesaria y conserva la trazabilidad histórica de las operaciones.

## 2. Justificación de los índices no agrupados

Se crearon cuatro índices no agrupados tomando en cuenta las consultas habituales de la base de datos.

| Índice | Columnas | Justificación |
| --- | --- | --- |
| IX_Producto_Categoria_Activo | IdCategoria, Activo | Permite buscar productos activos por categoría. |
| IX_Pedido_Fecha | FechaPedido | Facilita las consultas de pedidos por fechas. |
| IX_Pedido_Cliente | IdCliente | Facilita la consulta de los pedidos de un cliente. |
| IX_DetallePedido_Producto | IdProducto | Permite localizar los pedidos en los que se incluye un producto. |

Para comprobar su funcionamiento se realizaron cuatro consultas y se revisaron los planes de ejecución en SQL Server.

```sql
SELECT IdProducto, IdCategoria, Activo
FROM Producto WHERE IdCategoria = 1 AND Activo = 1;

SELECT IdPedido, FechaPedido
FROM Pedido WHERE FechaPedido >= '20260101' AND FechaPedido < '20260201';

SELECT IdPedido, IdCliente
FROM Pedido WHERE IdCliente = 1;

SELECT IdDetallePedido, IdProducto
FROM DetallePedido WHERE IdProducto = 1;
```

Aunque no se observó una reducción en las lecturas lógicas de las consultas originales, al seleccionar únicamente las columnas necesarias se comprobó que los cuatro índices fueron utilizados mediante la operación `Index Seek (NonClustered)`. Esto demuestra su utilización, no una mejora cuantificada del rendimiento.

## 3. Justificación de los triggers

| Trigger | Justificación |
| --- | --- |
| tr_AuditoriaProducto | Registra automáticamente los cambios efectivos del precio de venta y costo unitario de los productos. Conserva los valores anteriores y nuevos, la fecha y el usuario original de SQL Server. Utiliza las tablas inserted y deleted para registrar cada producto afectado, incluso cuando una actualización modifica múltiples filas. |
| tr_ProtegerDetallePedido | Impide modificar o eliminar los detalles históricos de los pedidos. Protege las cantidades, precios, costos y descuentos registrados al momento de la compra, preservando la información utilizada en los reportes comerciales y analíticos. Ante una modificación o eliminación de filas, genera el error 51001. |

Ambos triggers se encuentran en `sql/04_triggers.sql` y se ejecutan como parte de la transacción que origina la operación.
