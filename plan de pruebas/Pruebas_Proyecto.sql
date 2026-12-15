-- Bloque 1: Preparacion y carga de datos

SELECT N'Marca' AS Tabla, COUNT(*) AS Cantidad FROM Marca
UNION ALL SELECT N'Categoria', COUNT(*) FROM Categoria
UNION ALL SELECT N'Producto', COUNT(*) FROM Producto
UNION ALL SELECT N'Cliente', COUNT(*) FROM Cliente
UNION ALL SELECT N'Pedido', COUNT(*) FROM Pedido
UNION ALL SELECT N'DetallePedido', COUNT(*) FROM DetallePedido
UNION ALL SELECT N'Promocion', COUNT(*) FROM Promocion
UNION ALL SELECT N'Resena', COUNT(*) FROM Resena
UNION ALL SELECT N'MovimientoInventario', COUNT(*) FROM MovimientoInventario;

-- 2. Conciliación de inventario: StockActual vs suma de movimientos registrados
SELECT
    i.IdProducto,
    p.SKU,
    i.StockActual,
    ISNULL(m.TotalMovimientos, 0) AS SumaMovimientos,
    i.StockActual - ISNULL(m.TotalMovimientos, 0) AS Diferencia
FROM Inventario i
INNER JOIN Producto p ON i.IdProducto = p.IdProducto
LEFT JOIN (
    SELECT IdProducto, SUM(Cantidad) AS TotalMovimientos
    FROM MovimientoInventario
    GROUP BY IdProducto
) m ON i.IdProducto = m.IdProducto
WHERE i.StockActual <> ISNULL(m.TotalMovimientos, 0)
   OR i.IdProducto IN (48, 49, 50);
GO


SELECT IdProducto, StockActual, StockMinimo
FROM Inventario
WHERE IdProducto IN (48, 49, 50);

-- Bloque 2: Modelo Entidad - Relacion y Diccionario de datos

-- Bloque 3: Restricciones y duplicados e indices y permisos

-- E1: Intento de insertar un SKU duplicado ('P001' ya existe en la carga inicial)
DECLARE @IdProd INT;
BEGIN TRY
    EXEC dbo.InsertarProducto
        @IdMarca = 1,
        @IdCategoria = 1,
        @SKU = 'P001',
        @Nombre = N'Cuaderno duplicado prueba',
        @PrecioVenta = 2500.00,
        @CostoUnitario = 1500.00,
        @IdProducto = @IdProd OUTPUT;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS ErrorNum, ERROR_MESSAGE() AS MensajeError;
END CATCH;

SELECT COUNT(*) AS TotalP001 FROM Producto WHERE SKU = 'P001';

-- E2: Lecturas lógicas y verificación de los 4 índices no agrupados
SET STATISTICS IO ON;

SELECT IdProducto, Nombre, PrecioVenta
FROM Producto
WHERE IdCategoria = 1 AND Activo = 1;

SELECT IdPedido, FechaPedido, TotalPedido
FROM Pedido
WHERE FechaPedido >= '2026-02-01' AND FechaPedido < '2026-03-01';

SELECT IdPedido, FechaPedido, TotalPedido
FROM Pedido
WHERE IdCliente = 1;

SELECT IdDetallePedido, IdPedido, Cantidad
FROM DetallePedido
WHERE IdProducto = 1;

SET STATISTICS IO OFF;

SELECT name AS Indice, OBJECT_NAME(object_id) AS Tabla, type_desc
FROM sys.indexes
WHERE object_id IN (OBJECT_ID('Producto'), OBJECT_ID('Pedido'), OBJECT_ID('DetallePedido'))
  AND index_id > 0;
GO

-- Bloque 4: SP Operativos

-- S1: Alta de marca con OUTPUT, consulta filtrada y desactivación
DECLARE @IdMarcaNueva INT;
EXEC dbo.InsertarMarca
    @Nombre = N'Marca Prueba S1',
    @Descripcion = N'Temporal defensa',
    @IdMarca = @IdMarcaNueva OUTPUT;

SELECT @IdMarcaNueva AS IdMarcaCreado;
EXEC dbo.ConsultarMarca @IdMarca = @IdMarcaNueva;
EXEC dbo.DesactivarMarca @IdMarca = @IdMarcaNueva;

-- S2: Carrito (agregar, actualizar cantidad, consultar totales y retirar)
EXEC dbo.AgregarLineaCarrito @IdCliente = 16, @IdProducto = 1, @Cantidad = 2;
EXEC dbo.ActualizarLineaCarrito @IdCliente = 16, @IdProducto = 1, @Cantidad = 1;
EXEC dbo.ConsultarCarrito @IdCliente = 16;
EXEC dbo.RetirarLineaCarrito @IdCliente = 16, @IdProducto = 1;

-- S3: Stock bajo mínimo y reseña inválida (producto 50 no entregado por cliente 16)
EXEC dbo.ConsultarStockBajoMinimo;
BEGIN TRY
    EXEC dbo.InsertarResena @IdCliente = 16, @IdProducto = 50, @Calificacion = 5, @Comentario = N'Sin entrega';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS ErrorNum, ERROR_MESSAGE() AS MensajeError;
END CATCH;
GO

-- Bloque 5: Transacciones

-- T1: Compra válida (cliente 16, producto 50 que tiene stock 2 -> compramos 1)
SELECT IdProducto, StockActual FROM Inventario WHERE IdProducto = 50;

DECLARE @PedidoT1 INT;
EXEC dbo.AgregarLineaCarrito @IdCliente = 16, @IdProducto = 50, @Cantidad = 1;
EXEC dbo.RealizarCompra
    @IdCliente = 16,
    @IdDireccionCliente = 16,
    @IdMetodoPago = 1,
    @IdUsuario = 1,
    @IdPedido = @PedidoT1 OUTPUT;

SELECT @PedidoT1 AS PedidoCreado_T1;
SELECT * FROM Pedido WHERE IdPedido = @PedidoT1;
SELECT * FROM DetallePedido WHERE IdPedido = @PedidoT1;
SELECT * FROM Pago WHERE IdPedido = @PedidoT1;
SELECT * FROM MovimientoInventario WHERE IdPedido = @PedidoT1;
SELECT IdProducto, StockActual FROM Inventario WHERE IdProducto = 50;

-- T2A: Compra con un solo SKU sin stock (producto 49 tiene stock 0)
SELECT COUNT(*) AS PedidosAntes_T2A FROM Pedido;
EXEC dbo.AgregarLineaCarrito @IdCliente = 17, @IdProducto = 49, @Cantidad = 1;

DECLARE @PedidoT2A INT;
BEGIN TRY
    EXEC dbo.RealizarCompra
        @IdCliente = 17,
        @IdDireccionCliente = 17,
        @IdMetodoPago = 1,
        @IdUsuario = 1,
        @IdPedido = @PedidoT2A OUTPUT;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS ErrorNum_T2A, ERROR_MESSAGE() AS ErrorMsg_T2A;
END CATCH;

SELECT COUNT(*) AS PedidosDespues_T2A FROM Pedido;
SELECT IdProducto, StockActual FROM Inventario WHERE IdProducto = 49;
EXEC dbo.RetirarLineaCarrito @IdCliente = 17, @IdProducto = 49;

-- T2B: Pedido de dos SKU donde uno está agotado (49 tiene 0, 50 tiene 1) -> atomicidad
SELECT COUNT(*) AS PedidosAntes_T2B FROM Pedido;
SELECT IdProducto, StockActual FROM Inventario WHERE IdProducto IN (49, 50);

EXEC dbo.AgregarLineaCarrito @IdCliente = 18, @IdProducto = 49, @Cantidad = 1;
EXEC dbo.AgregarLineaCarrito @IdCliente = 18, @IdProducto = 50, @Cantidad = 1;

DECLARE @PedidoT2B INT;
BEGIN TRY
    EXEC dbo.RealizarCompra
        @IdCliente = 18,
        @IdDireccionCliente = 18,
        @IdMetodoPago = 1,
        @IdUsuario = 1,
        @IdPedido = @PedidoT2B OUTPUT;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS ErrorNum_T2B, ERROR_MESSAGE() AS ErrorMsg_T2B;
END CATCH;

SELECT COUNT(*) AS PedidosDespues_T2B FROM Pedido;
SELECT IdProducto, StockActual FROM Inventario WHERE IdProducto IN (49, 50);
EXEC dbo.RetirarLineaCarrito @IdCliente = 18, @IdProducto = 49;
EXEC dbo.RetirarLineaCarrito @IdCliente = 18, @IdProducto = 50;
GO

-- T3: Transición inválida, cancelación de pedido 31, re-cancelación e historial
SELECT IdPedido, IdEstadoPedido, TotalPedido FROM Pedido WHERE IdPedido = 31;
SELECT IdProducto, StockActual FROM Inventario WHERE IdProducto = 50;
SELECT IdPedido, IdMetodoPago, MontoPago, FechaPago, Revertido, FechaReversion FROM Pago WHERE IdPedido = 31

-- 1. Intento de transición inválida (ej. pasar directo de Confirmado [2] a Entregado [5])
BEGIN TRY
    EXEC dbo.CambiarEstadoPedido
        @IdPedido = 31,
        @IdEstadoPedido = 5,
        @IdUsuario = 1,
        @Observacion = N'Intento de salto inválido';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS ErrorNum_Transicion, ERROR_MESSAGE() AS ErrorMsg_Transicion;
END CATCH;

-- 2. Cancelación válida del pedido 31
EXEC dbo.CancelarPedido
    @IdPedido = 31,
    @IdUsuario = 1,
    @Motivo = N'Cancelación de prueba T3';

SELECT IdPedido, IdEstadoPedido FROM Pedido WHERE IdPedido = 31;
SELECT IdProducto, StockActual FROM Inventario WHERE IdProducto = 50;
SELECT * FROM HistorialEstadoPedido WHERE IdPedido = 31 ORDER BY IdHistorialEstadoPedido;
SELECT * FROM MovimientoInventario WHERE IdPedido = 31 ORDER BY IdMovimientoInventario;
SELECT IdPedido, IdMetodoPago, MontoPago, FechaPago, Revertido, FechaReversion FROM Pago WHERE IdPedido = 31

-- 3. Segunda cancelación sobre el mismo pedido 31 (debe fallar)
BEGIN TRY
    EXEC dbo.CancelarPedido
        @IdPedido = 31,
        @IdUsuario = 1,
        @Motivo = N'Doble cancelación prueba T3';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS ErrorNum_DobleCancel, ERROR_MESSAGE() AS ErrorMsg_DobleCancel;
END CATCH;
GO

SELECT IdPedido, IdMetodoPago, MontoPago, FechaPago, Revertido, FechaReversion FROM Pago WHERE IdPedido = 31

-- Verificación rápida de cierre de T3
SELECT IdPedido, IdEstadoPedido FROM Pedido WHERE IdPedido = 31;
SELECT IdProducto, StockActual FROM Inventario WHERE IdProducto = 50; 

-- Preparación T4: agregar 1 unidad del producto 48 (stock actual = 1)
EXEC dbo.AgregarLineaCarrito @IdCliente = 19, @IdProducto = 48, @Cantidad = 1;
-- En la otra pestaña/sesión usa @IdCliente = 20:
EXEC dbo.AgregarLineaCarrito @IdCliente = 20, @IdProducto = 48, @Cantidad = 1;
GO


BEGIN TRAN;
    DECLARE @PedidoS1 INT;
    EXEC dbo.RealizarCompra
        @IdCliente = 19,
        @IdDireccionCliente = 19,
        @IdMetodoPago = 1,
        @IdUsuario = 1,
        @IdPedido = @PedidoS1 OUTPUT;

    SELECT N'Sesión 1 ganó' AS Resultado, @PedidoS1 AS IdPedidoCreado;
    WAITFOR DELAY '00:00:10';
COMMIT TRAN;
GO

SELECT IdProducto, StockActual FROM Inventario WHERE IdProducto = 48;
SELECT * FROM Pedido WHERE IdCliente IN (19, 20);
SELECT * FROM DetallePedido WHERE IdProducto = 48;

-- Bloque 6: Vistas y Triggers

-- V1: Verificar las 3 vistas y los 2 triggers existentes
SELECT TABLE_NAME AS Vista FROM INFORMATION_SCHEMA.VIEWS ORDER BY TABLE_NAME;

SELECT name AS TriggerNombre, OBJECT_NAME(parent_id) AS TablaAsociada
FROM sys.triggers
WHERE parent_class = 1
ORDER BY name;

-- Prueba multifila sobre Producto (2 productos a la vez) dentro de transacción reversible
BEGIN TRAN;
    UPDATE Producto
    SET PrecioVenta = PrecioVenta + 100.00
    WHERE IdProducto IN (1, 2);

    SELECT
        IdAuditoriaProducto,
        IdProducto,
        PrecioVentaAnterior,
        PrecioVentaNuevo,
        CostoUnitarioAnterior,
        CostoUnitarioNuevo,
        FechaCambio,
        UsuarioSQL
    FROM AuditoriaProducto
    WHERE IdProducto IN (1, 2)
    ORDER BY IdAuditoriaProducto;
ROLLBACK TRAN;
GO

-- Bloque 7: Reportes Vigentes

-- R1: Top 5 clientes
EXEC dbo.R1_Top5Clientes @FechaInicio = '2026-01-01', @FechaFin = '2026-12-31';

-- R2: Matriz cliente / categoría
EXEC dbo.R2_MatrizClienteCategoria;

-- R3: Ventas mensuales por marca (probar año con meses vacíos)
EXEC dbo.R3_VentasMensualesMarca @Anio = 2026;

-- R4: Evolución mensual (ventas netas sin envío, pedidos distintos, ticket promedio)
EXEC dbo.R4_EvolucionMensual @Anio = 2026;

-- R7: Rentabilidad histórica
EXEC dbo.R7_Rentabilidad @Nivel = 'PRODUCTO';

-- R9: Comparación temporal con mes calendario anterior (LAG)
EXEC dbo.R9_ComparacionTemporal @Anio = 2026;
GO

-- Bloque 8: Extracciones de datos

-- A1: Detalle plano de ventas (1 fila por línea, sin nombre/correo de cliente, suma = R4)
EXEC dbo.A1_DetalleVentasPlano @FechaInicio = '2026-01-01', @FechaFin = '2026-12-31';

-- A2: Serie mensual larga por categoría (mes x categoría, con ceros sin ventas)
EXEC dbo.A2_SerieMensualCategoria @Anio = 2026;

-- A3: Perfil de clientes al corte (probar antes y después de una compra o mes con/sin compras)
EXEC dbo.A3_PerfilClientesCorte @FechaCorte = '2026-01-31';

-- A4: Canasta de productos (pares ordenados SKU_A < SKU_B, pedidos distintos válidos)
EXEC dbo.A4_CanastaProductos @FechaInicio = '2026-01-01', @FechaFin = '2026-12-31';
GO

-- Opcionales de reportes
EXEC dbo.R5_ProductosMasVendidos @FechaInicio = '2026-01-01', @FechaFin = '2026-12-31';
EXEC dbo.R6_InventarioCritico;
EXEC dbo.R8_ClientesSinCompras;
EXEC dbo.R10_ResumenPedidos;

-- Opcional de extracción
EXEC dbo.A5_CalidadDatos;
GO