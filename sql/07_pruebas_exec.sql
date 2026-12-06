USE PapeleriaClick;
GO

-- PRUEBAS DE ACEPTACIÓN

-- 1. Compra válida
SELECT * FROM Inventario WHERE IdProducto = 50;
DECLARE @Pedido INT;
EXEC AgregarLineaCarrito 16, 50, 1;
EXEC RealizarCompra 16, 16, 1, 1, @Pedido OUTPUT;
SELECT @Pedido AS PedidoCreado;
SELECT * FROM Pedido WHERE IdPedido = @Pedido;
SELECT * FROM DetallePedido WHERE IdPedido = @Pedido;
SELECT * FROM Pago WHERE IdPedido = @Pedido;
SELECT * FROM MovimientoInventario WHERE IdPedido = @Pedido;
SELECT * FROM Inventario WHERE IdProducto = 50;
GO

-- 2. Compra sin stock
SELECT COUNT(*) AS Pedidos FROM Pedido;
SELECT * FROM Inventario WHERE IdProducto = 49;
EXEC AgregarLineaCarrito 17, 49, 1;
DECLARE @Pedido INT;
BEGIN TRY
    EXEC RealizarCompra 17, 17, 1, 1, @Pedido OUTPUT;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS Error;
END CATCH;
SELECT COUNT(*) AS Pedidos FROM Pedido;
SELECT * FROM Inventario WHERE IdProducto = 49;
EXEC RetirarLineaCarrito 17, 49;
GO

-- 3. Compra con un producto agotado
SELECT COUNT(*) AS Pedidos FROM Pedido;
SELECT COUNT(*) AS Lineas FROM DetallePedido;
SELECT COUNT(*) AS Pagos FROM Pago;
SELECT COUNT(*) AS Movimientos FROM MovimientoInventario;
SELECT * FROM Inventario WHERE IdProducto IN (49, 50);
EXEC AgregarLineaCarrito 18, 49, 1;
EXEC AgregarLineaCarrito 18, 50, 1;
DECLARE @Pedido INT;
BEGIN TRY
    EXEC RealizarCompra 18, 18, 1, 1, @Pedido OUTPUT;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS Error;
END CATCH;
SELECT COUNT(*) AS Pedidos FROM Pedido;
SELECT COUNT(*) AS Lineas FROM DetallePedido;
SELECT COUNT(*) AS Pagos FROM Pago;
SELECT COUNT(*) AS Movimientos FROM MovimientoInventario;
SELECT * FROM Inventario WHERE IdProducto IN (49, 50);
EXEC RetirarLineaCarrito 18, 49;
EXEC RetirarLineaCarrito 18, 50;
GO

-- 5. Transición inválida (antes de cancelar)
DECLARE @Pedido INT;
SELECT @Pedido = MAX(IdPedido) FROM Pedido WHERE IdCliente = 16;
BEGIN TRY
    EXEC CambiarEstadoPedido @Pedido, 5, 1;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS Error;
END CATCH;
SELECT * FROM Pedido WHERE IdPedido = @Pedido;
GO

-- 4. Cancelación
DECLARE @Pedido INT;
SELECT @Pedido = MAX(IdPedido) FROM Pedido WHERE IdCliente = 16;
SELECT * FROM Inventario WHERE IdProducto = 50;
EXEC CancelarPedido @Pedido, 1, N'Prueba de cancelación';
SELECT * FROM Inventario WHERE IdProducto = 50;
BEGIN TRY
    EXEC CancelarPedido @Pedido, 1, N'Segunda cancelación';
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS Error;
END CATCH;
SELECT * FROM Inventario WHERE IdProducto = 50;
SELECT * FROM Pago WHERE IdPedido = @Pedido;
SELECT * FROM MovimientoInventario WHERE IdPedido = @Pedido;
SELECT * FROM Pedido WHERE IdPedido = @Pedido;
GO

-- 6 y 8. Precio histórico y auditoría
BEGIN TRAN;
SELECT * FROM DetallePedido WHERE IdProducto IN (1, 2);
UPDATE Producto SET PrecioVenta = PrecioVenta + 100 WHERE IdProducto IN (1, 2);
SELECT * FROM AuditoriaProducto WHERE IdProducto IN (1, 2);
SELECT * FROM DetallePedido WHERE IdProducto IN (1, 2);
ROLLBACK;
GO

-- 7. Marca duplicada
DECLARE @Marca INT;
BEGIN TRY
    EXEC InsertarMarca N'Marca 01', @IdMarca = @Marca OUTPUT;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS Error;
END CATCH;
SELECT * FROM Marca WHERE Nombre = N'Marca 01';
GO

-- 9. Concurrencia

-- Preparación
SELECT * FROM Inventario WHERE IdProducto = 48;

EXEC AgregarLineaCarrito 19, 48, 1;
EXEC AgregarLineaCarrito 20, 48, 1;
GO

-- Verificación
SELECT * FROM DetalleCarrito
WHERE IdCliente IN (19, 20);

-- Sesión 1
BEGIN TRAN;

DECLARE @Pedido INT;
EXEC RealizarCompra 19, 19, 1, 1, @Pedido OUTPUT;

WAITFOR DELAY '00:00:15';

COMMIT;
GO

-- Sesión 2
DECLARE @Pedido INT;
EXEC RealizarCompra 20, 20, 1, 1, @Pedido OUTPUT;
GO

-- Verificación
SELECT * FROM Inventario WHERE IdProducto = 48;

SELECT * FROM Pedido WHERE IdCliente IN (19, 20);

SELECT * FROM DetallePedido WHERE IdProducto = 48;
GO


-- REPORTES COMERCIALES
EXEC R1_Top5Clientes '20260101', '20261231';
EXEC R2_MatrizClienteCategoria;
EXEC R3_VentasMensualesMarca 2026;
EXEC R4_EvolucionMensual 2026;
EXEC R5_ProductosMasVendidos '20260101', '20261231';
EXEC R6_InventarioCritico;
EXEC R7_Rentabilidad 'PRODUCTO';
EXEC R8_ClientesSinCompras;
EXEC R9_ComparacionTemporal 2026;
EXEC R10_ResumenPedidos;
GO


-- EXTRACCIONES ANALÍTICAS
EXEC A1_DetalleVentasPlano '20260101', '20261231';
SELECT COUNT(*) AS Lineas, SUM(IngresoNeto) AS Total FROM vw_DetalleVentas
WHERE FechaPedido >= '20260101' AND FechaPedido < '20270101';
EXEC A2_SerieMensualCategoria 2026;
SELECT COUNT(*) * 12 AS FilasEsperadas FROM Categoria;
EXEC A3_PerfilClientesCorte '20260131';
EXEC A3_PerfilClientesCorte '20260228';
EXEC A4_CanastaProductos '20260101', '20261231';
SELECT * FROM DetallePedido WHERE IdPedido = 1;
EXEC A5_CalidadDatos;
GO


-- A5. Total incorrecto
BEGIN TRAN;
UPDATE Pedido SET TotalPedido = TotalPedido + 100 WHERE IdPedido = 1;
EXEC A5_CalidadDatos;
ROLLBACK;
GO
