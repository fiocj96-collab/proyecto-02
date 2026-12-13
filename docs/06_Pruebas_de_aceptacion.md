# Pruebas de aceptación — PapeleriaClick

Las pruebas se ejecutaron en SQL Server sobre la base de datos con la carga de datos ficticios. El código de ejecución y las consultas de control se encuentran en [07_pruebas_exec.sql](../sql/07_pruebas_exec.sql). Los resultados obtenidos corresponden al registro de la ejecución previa; no constituyen una nueva ejecución. Los identificadores y conteos corresponden a esa corrida y pueden variar si se repiten las pruebas sobre una base modificada.

Se recomienda ejecutar las pruebas sobre una base recién instalada, siguiendo el orden del script. La prueba 5 se ejecuta antes de la 4; las pruebas 6 y 8 se realizan conjuntamente y la prueba 9 requiere dos sesiones independientes.

## 1. Compra válida

- **Estado inicial:** cliente 16, dirección 16, producto 50 con dos unidades disponibles.
- **EXEC o acción:**

```sql
DECLARE @Pedido INT;
EXEC AgregarLineaCarrito 16, 50, 1;
EXEC RealizarCompra 16, 16, 1, 1, @Pedido OUTPUT;
```

- **Resultado esperado:** creación de un pedido confirmado, con detalle, pago y movimiento de salida; reducción del inventario en una unidad.
- **Resultado obtenido:** pedido 31, estado Confirmado (2), una unidad del producto 50, precio histórico de ₡6.000, costo de ₡3.100, descuento de ₡0 y envío de ₡1.500. Total y pago de ₡7.500. Movimiento 270 de salida por una unidad. Inventario de 2 a 1.

## 2. Compra sin stock

- **Estado inicial:** cliente 17, producto 49 con cero unidades y 31 pedidos registrados.
- **EXEC o acción:**

```sql
EXEC AgregarLineaCarrito 17, 49, 1;
DECLARE @Pedido INT;
EXEC RealizarCompra 17, 17, 1, 1, @Pedido OUTPUT;
```

- **Resultado esperado:** rechazo de la compra sin crear un pedido ni modificar las existencias.
- **Resultado obtenido:** error «Stock insuficiente». Se conservaron los 31 pedidos y el inventario del producto 49 permaneció en cero. Se retiró posteriormente la línea del carrito.

## 3. Pedido de dos productos con uno agotado

- **Estado inicial:** cliente 18; producto 49 con cero unidades y producto 50 con una unidad. Existían 31 pedidos, 91 líneas de pedido, 31 pagos y 270 movimientos de inventario.
- **EXEC o acción:**

```sql
EXEC AgregarLineaCarrito 18, 49, 1;
EXEC AgregarLineaCarrito 18, 50, 1;
DECLARE @Pedido INT;
EXEC RealizarCompra 18, 18, 1, 1, @Pedido OUTPUT;
```

- **Resultado esperado:** rechazo de toda la compra, sin pedidos parciales, pagos, movimientos ni cambios de inventario.
- **Resultado obtenido:** error «Stock insuficiente». Los cuatro conteos permanecieron en 31, 91, 31 y 270, respectivamente. Las existencias permanecieron en cero y una unidad. Se retiraron las dos líneas del carrito.

## 4. Cancelación y segundo intento

- **Estado inicial:** pedido 31 confirmado, producto 50 con una unidad disponible y pago registrado. Se ejecuta después de la prueba 5.
- **EXEC o acción:**

```sql
DECLARE @Pedido INT;
SELECT @Pedido = MAX(IdPedido) FROM Pedido WHERE IdCliente = 16;
EXEC CancelarPedido @Pedido, 1, N'Prueba de cancelación';
EXEC CancelarPedido @Pedido, 1, N'Segunda cancelación';
```

- **Resultado esperado:** primera cancelación exitosa, reversión del pago y reintegro de una unidad. Segundo intento rechazado sin un nuevo reintegro.
- **Resultado obtenido:** pedido 31 en estado Cancelado (6), pago revertido y existencias de 1 a 2. El segundo intento produjo el error «El pedido no puede cancelarse» y el saldo permaneció en 2. Se registraron los movimientos 270 (Salida, -1) y 271 (Entrada, +1).

## 5. Transición inválida

- **Estado inicial:** pedido 31 en estado Confirmado (2), antes de su cancelación.
- **EXEC o acción:**

```sql
DECLARE @Pedido INT;
SELECT @Pedido = MAX(IdPedido) FROM Pedido WHERE IdCliente = 16;
EXEC CambiarEstadoPedido @Pedido, 5, 1;
```

- **Resultado esperado:** rechazo del cambio directo de Confirmado a Entregado (5), conservando el estado original.
- **Resultado obtenido:** error «Transición no válida». El pedido permaneció en estado Confirmado (2).

## 6. Cambio de precio sin alterar el historial

- **Estado inicial:** productos 1 y 2 con precios de catálogo de ₡1.100 y ₡1.200, respectivamente, y líneas de pedidos históricos asociadas.
- **EXEC o acción:** dentro de una transacción, consultar los detalles históricos antes y después de la actualización:

```sql
BEGIN TRAN;
SELECT * FROM DetallePedido WHERE IdProducto IN (1, 2);
UPDATE Producto SET PrecioVenta = PrecioVenta + 100
WHERE IdProducto IN (1, 2);
SELECT * FROM AuditoriaProducto WHERE IdProducto IN (1, 2);
SELECT * FROM DetallePedido WHERE IdProducto IN (1, 2);
ROLLBACK;
```

- **Resultado esperado:** incremento del precio de catálogo sin alterar el precio, costo o descuento histórico de las líneas de pedido.
- **Resultado obtenido:** los precios de catálogo aumentaron a ₡1.200 y ₡1.300; los detalles históricos permanecieron sin cambios. Se revirtió la transacción al finalizar.

## 7. Duplicado rechazado

- **Estado inicial:** existe una marca denominada Marca 01.
- **EXEC o acción:**

```sql
DECLARE @Marca INT;
EXEC InsertarMarca N'Marca 01', @IdMarca = @Marca OUTPUT;
```

- **Resultado esperado:** rechazo de la inserción por la restricción de unicidad.
- **Resultado obtenido:** error de clave duplicada. La consulta por nombre devolvió un único registro de Marca 01.

## 8. Trigger sobre múltiples filas

- **Estado inicial:** productos 1 y 2 con precios de ₡1.100 y ₡1.200 y costos de ₡650 y ₡700, respectivamente.
- **EXEC o acción:** actualización conjunta de los dos productos y consulta de AuditoriaProducto dentro de la misma transacción de la prueba 6.
- **Resultado esperado:** un registro de auditoría por cada producto modificado, con valores anteriores y nuevos, fecha y usuario SQL.
- **Resultado obtenido:** se generaron dos registros de auditoría. Para el producto 1, el precio cambió de ₡1.100 a ₡1.200 y el costo permaneció en ₡650. Para el producto 2, el precio cambió de ₡1.200 a ₡1.300 y el costo permaneció en ₡700. La transacción se revirtió al finalizar la comprobación.

## 9. Dos compras simultáneas de la última unidad

- **Estado inicial:** producto 48 con una unidad disponible; clientes 19 y 20 con una unidad del mismo producto en sus respectivos carritos.
- **EXEC o acción:** preparar ambos carritos según el script y ejecutar los siguientes bloques en sesiones independientes. Iniciar la sesión 2 durante la espera de la sesión 1.

**Sesión 1:**

```sql
BEGIN TRAN;
DECLARE @Pedido INT;
EXEC RealizarCompra 19, 19, 1, 1, @Pedido OUTPUT;
WAITFOR DELAY '00:00:15';
COMMIT;
```

**Sesión 2:**

```sql
DECLARE @Pedido INT;
EXEC RealizarCompra 20, 20, 1, 1, @Pedido OUTPUT;
```

- **Resultado esperado:** una sola compra exitosa, rechazo de la otra, inventario final en cero y ausencia de pedidos parciales para la compra rechazada.
- **Resultado obtenido:** la sesión 1 completó la compra y la sesión 2 recibió el error «Stock insuficiente». Se creó únicamente el pedido 32 para el cliente 19, en estado Confirmado (2), con una línea del producto 48, cantidad 1, precio de ₡5.800 y total de ₡7.300 incluyendo el envío. El inventario final fue cero y no se creó un pedido para el cliente 20.

## Evidencias

Los nueve casos cuentan con resultados registrados durante las pruebas previas. Las consultas de verificación y los bloques TRY/CATCH están incluidos en el script 07. Las capturas específicas de aceptación todavía deben incorporarse a la carpeta `evidencias` y cotejarse con los resultados aquí documentados; no se presentan como archivos ya adjuntos.
