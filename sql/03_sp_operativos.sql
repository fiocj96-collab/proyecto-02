USE PapeleriaClick;
GO

-- CATÁLOGOS

-- Marca

-- InsertarMarca

CREATE PROCEDURE InsertarMarca
    @Nombre NVARCHAR(100),
    @Descripcion NVARCHAR(250) = NULL,
    @IdMarca INT OUTPUT,
    @FechaRegistro DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Marca (Nombre, Descripcion, FechaRegistro)
    VALUES (@Nombre, @Descripcion, ISNULL(@FechaRegistro, SYSDATETIME()));
    SET @IdMarca = SCOPE_IDENTITY();
END;
GO

-- ConsultarMarca
CREATE PROCEDURE ConsultarMarca
    @IdMarca INT = NULL,
    @Nombre NVARCHAR(100) = NULL,
    @Activo BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM Marca
    WHERE (@IdMarca IS NULL OR IdMarca = @IdMarca)
      AND (@Nombre IS NULL OR Nombre LIKE N'%' + @Nombre + N'%')
      AND (@Activo IS NULL OR Activo = @Activo);
END;
GO

-- ActualizarMarca
CREATE PROCEDURE ActualizarMarca
    @IdMarca INT,
    @Nombre NVARCHAR(100),
    @Descripcion NVARCHAR(250) = NULL,
    @Activo BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Marca SET Nombre = @Nombre, Descripcion = @Descripcion, Activo = @Activo
    WHERE IdMarca = @IdMarca;
    IF @@ROWCOUNT = 0
    THROW 50001, N'Registro no encontrado.', 1;
END;
GO

-- DesactivarMarca
CREATE PROCEDURE DesactivarMarca
    @IdMarca INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Marca SET Activo = 0 WHERE IdMarca = @IdMarca;
    IF @@ROWCOUNT = 0
    THROW 50001, N'Registro no encontrado.', 1;
END;
GO

-- Categoria

-- InsertarCategoria

CREATE PROCEDURE InsertarCategoria
    @Nombre NVARCHAR(100),
    @Descripcion NVARCHAR(250) = NULL,
    @IdCategoria INT OUTPUT,
    @FechaRegistro DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Categoria (Nombre, Descripcion, FechaRegistro)
    VALUES (@Nombre, @Descripcion, ISNULL(@FechaRegistro, SYSDATETIME()));
    SET @IdCategoria = SCOPE_IDENTITY();
END;
GO

-- ConsultarCategoria
CREATE PROCEDURE ConsultarCategoria
    @IdCategoria INT = NULL,
    @Nombre NVARCHAR(100) = NULL,
    @Activo BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM Categoria
    WHERE (@IdCategoria IS NULL OR IdCategoria = @IdCategoria)
      AND (@Nombre IS NULL OR Nombre LIKE N'%' + @Nombre + N'%')
      AND (@Activo IS NULL OR Activo = @Activo);
END;
GO

-- ActualizarCategoria
CREATE PROCEDURE ActualizarCategoria
    @IdCategoria INT,
    @Nombre NVARCHAR(100),
    @Descripcion NVARCHAR(250) = NULL,
    @Activo BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Categoria SET Nombre = @Nombre, Descripcion = @Descripcion, Activo = @Activo
    WHERE IdCategoria = @IdCategoria;
    IF @@ROWCOUNT = 0
    THROW 50001, N'Registro no encontrado.', 1;
END;
GO

-- DesactivarCategoria
CREATE PROCEDURE DesactivarCategoria
    @IdCategoria INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Categoria SET Activo = 0 WHERE IdCategoria = @IdCategoria;
    IF @@ROWCOUNT = 0
    THROW 50001, N'Registro no encontrado.', 1;
END;
GO

-- Producto

-- InsertarProducto

CREATE PROCEDURE InsertarProducto
    @IdMarca INT,
    @IdCategoria INT,
    @SKU VARCHAR(30),
    @Nombre NVARCHAR(150),
    @PrecioVenta DECIMAL(12,2),
    @CostoUnitario DECIMAL(12,2),
    @Descripcion NVARCHAR(500) = NULL,
    @StockMinimo INT = 0,
    @IdProducto INT OUTPUT,
    @FechaRegistro DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Marca WITH (UPDLOCK, HOLDLOCK) WHERE IdMarca = @IdMarca AND Activo = 1)
            THROW 50001, N'Marca no disponible.', 1;
        IF NOT EXISTS (SELECT 1 FROM Categoria WITH (UPDLOCK, HOLDLOCK) WHERE IdCategoria = @IdCategoria AND Activo = 1)
            THROW 50001, N'Categoría no disponible.', 1;
        INSERT INTO Producto (IdMarca, IdCategoria, SKU, Nombre, PrecioVenta, CostoUnitario, Descripcion, FechaRegistro)
        VALUES (@IdMarca, @IdCategoria, @SKU, @Nombre, @PrecioVenta, @CostoUnitario, @Descripcion, ISNULL(@FechaRegistro, SYSDATETIME()));
        SET @IdProducto = SCOPE_IDENTITY();
        INSERT INTO Inventario (IdProducto, StockMinimo, FechaActualizacion) VALUES (@IdProducto, @StockMinimo, ISNULL(@FechaRegistro, SYSDATETIME()));
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

-- ConsultarProducto
CREATE PROCEDURE ConsultarProducto
    @IdProducto INT = NULL,
    @SKU VARCHAR(30) = NULL,
    @Nombre NVARCHAR(150) = NULL,
    @IdMarca INT = NULL,
    @IdCategoria INT = NULL,
    @Activo BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT v.*, p.CostoUnitario FROM vw_CatalogoProductos v
    INNER JOIN Producto p ON v.IdProducto = p.IdProducto
    WHERE (@IdProducto IS NULL OR v.IdProducto = @IdProducto)
      AND (@SKU IS NULL OR v.SKU = @SKU)
      AND (@Nombre IS NULL OR v.NombreProducto LIKE N'%' + @Nombre + N'%')
      AND (@IdMarca IS NULL OR v.IdMarca = @IdMarca)
      AND (@IdCategoria IS NULL OR v.IdCategoria = @IdCategoria)
      AND (@Activo IS NULL OR v.Activo = @Activo);
END;
GO

-- ActualizarProducto
CREATE PROCEDURE ActualizarProducto
    @IdProducto INT,
    @Nombre NVARCHAR(150),
    @PrecioVenta DECIMAL(12,2),
    @CostoUnitario DECIMAL(12,2),
    @Descripcion NVARCHAR(500) = NULL,
    @Activo BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Producto SET Nombre = @Nombre, PrecioVenta = @PrecioVenta,
        CostoUnitario = @CostoUnitario, Descripcion = @Descripcion, Activo = @Activo
    WHERE IdProducto = @IdProducto;
    IF @@ROWCOUNT = 0 THROW 50001, N'Producto no encontrado.', 1;
END;
GO

-- DesactivarProducto
CREATE PROCEDURE DesactivarProducto
    @IdProducto INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Producto SET Activo = 0 WHERE IdProducto = @IdProducto;
    IF @@ROWCOUNT = 0 THROW 50001, N'Producto no encontrado.', 1;
END;
GO

-- Cliente

-- InsertarCliente

CREATE PROCEDURE InsertarCliente
    @Nombre NVARCHAR(60),
    @PrimerApellido NVARCHAR(60),
    @CorreoElectronico NVARCHAR(150),
    @SegundoApellido NVARCHAR(60) = NULL,
    @Telefono VARCHAR(20) = NULL,
    @IdCliente INT OUTPUT,
    @FechaRegistro DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Cliente (Nombre, PrimerApellido, CorreoElectronico, SegundoApellido, Telefono, FechaRegistro)
    VALUES (@Nombre, @PrimerApellido, @CorreoElectronico, @SegundoApellido, @Telefono, ISNULL(@FechaRegistro, SYSDATETIME()));
    SET @IdCliente = SCOPE_IDENTITY();
END;
GO

-- ConsultarCliente
CREATE PROCEDURE ConsultarCliente
    @IdCliente INT = NULL,
    @Nombre NVARCHAR(60) = NULL,
    @CorreoElectronico NVARCHAR(150) = NULL,
    @Activo BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM Cliente WHERE (@IdCliente IS NULL OR IdCliente = @IdCliente)
      AND (@Nombre IS NULL OR Nombre LIKE N'%' + @Nombre + N'%')
      AND (@CorreoElectronico IS NULL OR CorreoElectronico = @CorreoElectronico)
      AND (@Activo IS NULL OR Activo = @Activo);
END;
GO

-- ActualizarCliente
CREATE PROCEDURE ActualizarCliente
    @IdCliente INT,
    @Nombre NVARCHAR(60),
    @PrimerApellido NVARCHAR(60),
    @CorreoElectronico NVARCHAR(150),
    @SegundoApellido NVARCHAR(60) = NULL,
    @Telefono VARCHAR(20) = NULL,
    @Activo BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Cliente SET Nombre = @Nombre, PrimerApellido = @PrimerApellido,
        CorreoElectronico = @CorreoElectronico, SegundoApellido = @SegundoApellido,
        Telefono = @Telefono, Activo = @Activo WHERE IdCliente = @IdCliente;
    IF @@ROWCOUNT = 0 THROW 50001, N'Cliente no encontrado.', 1;
END;
GO

-- DesactivarCliente
CREATE PROCEDURE DesactivarCliente
    @IdCliente INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Cliente SET Activo = 0 WHERE IdCliente = @IdCliente;
    IF @@ROWCOUNT = 0 THROW 50001, N'Cliente no encontrado.', 1;
END;
GO

-- ConsultarCatalogo
CREATE PROCEDURE ConsultarCatalogo
    @Nombre NVARCHAR(150) = NULL,
    @IdMarca INT = NULL,
    @IdCategoria INT = NULL,
    @PrecioMaximo DECIMAL(12,2) = NULL,
    @Disponible BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM vw_CatalogoProductos
    WHERE Activo = 1
      AND (@Nombre IS NULL OR NombreProducto LIKE N'%' + @Nombre + N'%')
      AND (@IdMarca IS NULL OR IdMarca = @IdMarca)
      AND (@IdCategoria IS NULL OR IdCategoria = @IdCategoria)
      AND (@PrecioMaximo IS NULL OR PrecioFinal <= @PrecioMaximo)
      AND (@Disponible IS NULL OR CASE WHEN StockActual > 0 THEN 1 ELSE 0 END = @Disponible);
END;
GO

-- ConsultarDetalleProducto
CREATE PROCEDURE ConsultarDetalleProducto
    @IdProducto INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM vw_CatalogoProductos WHERE IdProducto = @IdProducto AND Activo = 1;
    SELECT URL, TextoAlternativo, Orden FROM ImagenProducto
    WHERE IdProducto = @IdProducto AND Activo = 1
      AND EXISTS (SELECT 1 FROM Producto WHERE IdProducto = @IdProducto AND Activo = 1)
    ORDER BY Orden;
END;
GO

-- CARRITO Y PROMOCIONES

-- AgregarLineaCarrito
CREATE PROCEDURE AgregarLineaCarrito
    @IdCliente INT,
    @IdProducto INT,
    @Cantidad INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Cliente WITH (UPDLOCK, HOLDLOCK) WHERE IdCliente = @IdCliente AND Activo = 1)
            THROW 50001, N'Cliente no disponible.', 1;
        IF @Cantidad IS NULL OR @Cantidad <= 0 THROW 50001, N'Cantidad inválida.', 1;
        IF NOT EXISTS (SELECT 1 FROM Producto WHERE IdProducto = @IdProducto AND Activo = 1) THROW 50001, N'Producto no disponible.', 1;
        IF NOT EXISTS (SELECT 1 FROM Carrito WHERE IdCliente = @IdCliente)
            INSERT INTO Carrito (IdCliente) VALUES (@IdCliente);
        IF EXISTS (SELECT 1 FROM DetalleCarrito WHERE IdCliente = @IdCliente AND IdProducto = @IdProducto)
            UPDATE DetalleCarrito SET Cantidad = Cantidad + @Cantidad, FechaActualizacion = SYSDATETIME()
            WHERE IdCliente = @IdCliente AND IdProducto = @IdProducto;
        ELSE
            INSERT INTO DetalleCarrito (IdCliente, IdProducto, Cantidad) VALUES (@IdCliente, @IdProducto, @Cantidad);
        UPDATE Carrito SET FechaActualizacion = SYSDATETIME() WHERE IdCliente = @IdCliente;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

-- ActualizarLineaCarrito
CREATE PROCEDURE ActualizarLineaCarrito
    @IdCliente INT,
    @IdProducto INT,
    @Cantidad INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Cliente WITH (UPDLOCK, HOLDLOCK) WHERE IdCliente = @IdCliente AND Activo = 1)
            THROW 50001, N'Cliente no disponible.', 1;
        IF @Cantidad IS NULL OR @Cantidad <= 0 THROW 50001, N'Cantidad inválida.', 1;
        IF NOT EXISTS (SELECT 1 FROM Producto WHERE IdProducto = @IdProducto AND Activo = 1) THROW 50001, N'Producto no disponible.', 1;
        UPDATE DetalleCarrito SET Cantidad = @Cantidad, FechaActualizacion = SYSDATETIME()
        WHERE IdCliente = @IdCliente AND IdProducto = @IdProducto;
        IF @@ROWCOUNT = 0 THROW 50001, N'Línea no encontrada.', 1;
        UPDATE Carrito SET FechaActualizacion = SYSDATETIME() WHERE IdCliente = @IdCliente;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

-- RetirarLineaCarrito
CREATE PROCEDURE RetirarLineaCarrito
    @IdCliente INT,
    @IdProducto INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Cliente WITH (UPDLOCK, HOLDLOCK) WHERE IdCliente = @IdCliente AND Activo = 1)
            THROW 50001, N'Cliente no disponible.', 1;
        DELETE FROM DetalleCarrito WHERE IdCliente = @IdCliente AND IdProducto = @IdProducto;
        IF @@ROWCOUNT = 0 THROW 50001, N'Línea no encontrada.', 1;
        UPDATE Carrito SET FechaActualizacion = SYSDATETIME() WHERE IdCliente = @IdCliente;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

-- ConsultarCarrito
CREATE PROCEDURE ConsultarCarrito
    @IdCliente INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT d.IdProducto, v.NombreProducto, d.Cantidad, v.PrecioVenta,
        v.PorcentajeDescuento, v.StockActual, v.Activo,
        d.Cantidad * v.PrecioVenta AS Subtotal,
        ROUND(d.Cantidad * v.PrecioVenta * v.PorcentajeDescuento / 100.0, 2) AS Descuento
    FROM DetalleCarrito d INNER JOIN vw_CatalogoProductos v ON d.IdProducto = v.IdProducto
    WHERE d.IdCliente = @IdCliente;

    SELECT ISNULL(SUM(d.Cantidad * v.PrecioVenta), 0) AS Subtotal,
        ISNULL(SUM(ROUND(d.Cantidad * v.PrecioVenta * v.PorcentajeDescuento / 100.0, 2)), 0) AS Descuento,
        CASE WHEN COUNT(*) > 0 THEN 1500 ELSE 0 END AS CostoEnvio,
        ISNULL(SUM(d.Cantidad * v.PrecioVenta - ROUND(d.Cantidad * v.PrecioVenta * v.PorcentajeDescuento / 100.0, 2)), 0)
            + CASE WHEN COUNT(*) > 0 THEN 1500 ELSE 0 END AS Total
    FROM DetalleCarrito d INNER JOIN vw_CatalogoProductos v ON d.IdProducto = v.IdProducto
    WHERE d.IdCliente = @IdCliente;
END;
GO

-- InsertarPromocion

CREATE PROCEDURE InsertarPromocion
    @IdProducto INT,
    @Nombre NVARCHAR(100),
    @PorcentajeDescuento DECIMAL(5,2),
    @FechaInicio DATE,
    @FechaFin DATE,
    @Descripcion NVARCHAR(250) = NULL,
    @FechaRegistro DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Producto WHERE IdProducto = @IdProducto AND Activo = 1)
        THROW 50001, N'Producto no disponible.', 1;
    INSERT INTO Promocion (IdProducto, Nombre, PorcentajeDescuento, FechaInicio, FechaFin, Descripcion, FechaRegistro)
    VALUES (@IdProducto, @Nombre, @PorcentajeDescuento, @FechaInicio, @FechaFin, @Descripcion, ISNULL(@FechaRegistro, SYSDATETIME()));
END;
GO

-- DesactivarPromocion
CREATE PROCEDURE DesactivarPromocion
    @IdPromocion INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Promocion SET Activo = 0 WHERE IdPromocion = @IdPromocion;
    IF @@ROWCOUNT = 0 THROW 50001, N'Promoción no encontrada.', 1;
END;
GO

-- COMPRA

-- RealizarCompra
CREATE PROCEDURE RealizarCompra
    @IdCliente INT,
    @IdDireccionCliente INT,
    @IdMetodoPago INT,
    @IdUsuario INT,
    @IdPedido INT OUTPUT,
    @FechaPedido DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Cliente WITH (UPDLOCK, HOLDLOCK) WHERE IdCliente = @IdCliente AND Activo = 1)
            THROW 50001, N'Cliente no disponible.', 1;
        IF NOT EXISTS (SELECT 1 FROM Usuario u INNER JOIN Rol r ON u.IdRol = r.IdRol WHERE u.IdUsuario = @IdUsuario AND u.Activo = 1 AND r.Activo = 1)
            THROW 50001, N'Usuario responsable no válido.', 1;
        SET @FechaPedido = ISNULL(@FechaPedido, SYSDATETIME());
        IF @FechaPedido > CAST(SYSDATETIME() AS DATETIME2(0))
            THROW 50001, N'Fecha futura no válida.', 1;
        DECLARE @IdDistrito INT, @Direccion NVARCHAR(300), @Total DECIMAL(16,2);
        SELECT @IdDistrito = IdDistrito, @Direccion = DireccionExacta
        FROM DireccionCliente WITH (UPDLOCK, HOLDLOCK)
        WHERE IdDireccionCliente = @IdDireccionCliente AND IdCliente = @IdCliente AND Activo = 1;
        IF @IdDistrito IS NULL THROW 50001, N'Dirección no válida.', 1;
        IF NOT EXISTS (SELECT 1 FROM MetodoPago WITH (UPDLOCK, HOLDLOCK) WHERE IdMetodoPago = @IdMetodoPago AND Activo = 1)
            THROW 50001, N'Medio de pago no válido.', 1;
        IF NOT EXISTS (SELECT 1 FROM DetalleCarrito WHERE IdCliente = @IdCliente)
            THROW 50001, N'Carrito vacío.', 1;
        IF EXISTS (SELECT 1 FROM DetalleCarrito d INNER JOIN Producto p WITH (UPDLOCK, HOLDLOCK)
            ON d.IdProducto = p.IdProducto WHERE d.IdCliente = @IdCliente AND p.Activo = 0)
            THROW 50001, N'Producto inactivo.', 1;
        
        -- Guardar los valores históricos antes de registrar el pedido.
        DECLARE @Lineas TABLE (IdProducto INT PRIMARY KEY, Cantidad INT,
            PrecioUnitario DECIMAL(12,2), CostoUnitario DECIMAL(12,2), Descuento DECIMAL(16,2));
        INSERT INTO @Lineas
        SELECT d.IdProducto, d.Cantidad, p.PrecioVenta, p.CostoUnitario,
            ROUND(d.Cantidad * p.PrecioVenta * ISNULL(pr.Porcentaje, 0) / 100.0, 2)
        FROM DetalleCarrito d INNER JOIN Producto p WITH (UPDLOCK, HOLDLOCK) ON d.IdProducto = p.IdProducto
        LEFT JOIN (SELECT IdProducto, MAX(PorcentajeDescuento) AS Porcentaje FROM Promocion
            WHERE Activo = 1 AND CAST(@FechaPedido AS DATE) BETWEEN FechaInicio AND FechaFin
            GROUP BY IdProducto) pr ON p.IdProducto = pr.IdProducto
        WHERE d.IdCliente = @IdCliente;
        
        -- Descontar solo cuando existe stock suficiente. Si falla una línea, revertir todo.
        DECLARE @CantidadLineas INT;
        SELECT @CantidadLineas = COUNT(*) FROM @Lineas;
        UPDATE i SET StockActual = i.StockActual - l.Cantidad, FechaActualizacion = SYSDATETIME()
        FROM Inventario i INNER JOIN @Lineas l ON i.IdProducto = l.IdProducto
        WHERE i.StockActual >= l.Cantidad;
        IF @@ROWCOUNT <> @CantidadLineas THROW 50001, N'Stock insuficiente.', 1;
        
        SELECT @Total = SUM(Cantidad * PrecioUnitario - Descuento) + 1500 FROM @Lineas;
        INSERT INTO Pedido (IdCliente, IdDireccionCliente, IdEstadoPedido, IdDistritoEntrega,
            DireccionExactaEntrega, CostoEnvio, TotalPedido, FechaPedido)
        VALUES (@IdCliente, @IdDireccionCliente, 1, @IdDistrito, @Direccion, 1500, @Total, @FechaPedido);
        SET @IdPedido = SCOPE_IDENTITY();
        INSERT INTO DetallePedido (IdPedido, IdProducto, Cantidad, PrecioUnitario, CostoUnitario, Descuento)
        SELECT @IdPedido, IdProducto, Cantidad, PrecioUnitario, CostoUnitario, Descuento FROM @Lineas;
        INSERT INTO HistorialEstadoPedido (IdPedido, IdEstadoPedido, IdUsuario, FechaCambio)
        VALUES (@IdPedido, 1, @IdUsuario, @FechaPedido);
        INSERT INTO Pago (IdPedido, IdMetodoPago, MontoPago, FechaPago)
        VALUES (@IdPedido, @IdMetodoPago, @Total, @FechaPedido);
        INSERT INTO MovimientoInventario (IdProducto, IdUsuario, IdPedido, TipoMovimiento, Cantidad, Motivo, FechaMovimiento)
        SELECT IdProducto, @IdUsuario, @IdPedido, 'Salida', -Cantidad, N'Compra confirmada', @FechaPedido FROM @Lineas;
        UPDATE Pedido SET IdEstadoPedido = 2 WHERE IdPedido = @IdPedido;
        INSERT INTO HistorialEstadoPedido (IdPedido, IdEstadoPedido, IdUsuario, FechaCambio)
        VALUES (@IdPedido, 2, @IdUsuario, @FechaPedido);
        DELETE FROM DetalleCarrito WHERE IdCliente = @IdCliente;
        UPDATE Carrito SET FechaActualizacion = SYSDATETIME() WHERE IdCliente = @IdCliente;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

-- SEGUIMIENTO

-- CambiarEstadoPedido
CREATE PROCEDURE CambiarEstadoPedido
    @IdPedido INT,
    @IdEstadoPedido INT,
    @IdUsuario INT,
    @Observacion NVARCHAR(250) = NULL,
    @NumeroGuia VARCHAR(50) = NULL,
    @Transportista NVARCHAR(100) = NULL,
    @FechaCambio DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Usuario u INNER JOIN Rol r ON u.IdRol = r.IdRol WHERE u.IdUsuario = @IdUsuario AND u.Activo = 1 AND r.Activo = 1)
            THROW 50001, N'Usuario responsable no válido.', 1;
        DECLARE @EstadoActual INT;
        SELECT @EstadoActual = IdEstadoPedido FROM Pedido WITH (UPDLOCK, HOLDLOCK) WHERE IdPedido = @IdPedido;
        IF @EstadoActual IS NULL OR @IdEstadoPedido IS NULL OR @EstadoActual NOT IN (2,3,4)
            OR @IdEstadoPedido <> @EstadoActual + 1
            THROW 50001, N'Transición no válida.', 1;
        SET @FechaCambio = ISNULL(@FechaCambio, SYSDATETIME());
        IF @FechaCambio > SYSDATETIME() OR EXISTS (SELECT 1 FROM HistorialEstadoPedido WHERE IdPedido = @IdPedido AND FechaCambio > @FechaCambio)
            THROW 50001, N'Fecha de cambio no válida.', 1;
        IF @IdEstadoPedido = 4
        BEGIN
            IF NULLIF(LTRIM(RTRIM(@NumeroGuia)), '') IS NULL OR NULLIF(LTRIM(RTRIM(@Transportista)), '') IS NULL
                THROW 50001, N'Datos de envío requeridos.', 1;
            INSERT INTO Envio (IdPedido, NumeroGuia, Transportista, FechaEnvio)
            VALUES (@IdPedido, @NumeroGuia, @Transportista, @FechaCambio);
        END;
        UPDATE Pedido SET IdEstadoPedido = @IdEstadoPedido WHERE IdPedido = @IdPedido;
        INSERT INTO HistorialEstadoPedido (IdPedido, IdEstadoPedido, IdUsuario, FechaCambio, Observacion)
        VALUES (@IdPedido, @IdEstadoPedido, @IdUsuario, @FechaCambio, @Observacion);
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

-- ConsultarHistorialCliente
CREATE PROCEDURE ConsultarHistorialCliente
    @IdCliente INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM vw_ResumenPedidos WHERE IdCliente = @IdCliente ORDER BY FechaPedido, IdPedido;
    SELECT h.IdPedido, e.Nombre AS EstadoPedido, h.FechaCambio,
        u.NombreUsuario, h.Observacion
    FROM HistorialEstadoPedido h INNER JOIN Pedido p ON h.IdPedido = p.IdPedido
    INNER JOIN EstadoPedido e ON h.IdEstadoPedido = e.IdEstadoPedido
    INNER JOIN Usuario u ON h.IdUsuario = u.IdUsuario
    WHERE p.IdCliente = @IdCliente ORDER BY h.IdPedido, h.FechaCambio, h.IdHistorialEstadoPedido;
END;
GO

-- CancelarPedido
CREATE PROCEDURE CancelarPedido
    @IdPedido INT,
    @IdUsuario INT,
    @Motivo NVARCHAR(250),
    @FechaCambio DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Usuario u INNER JOIN Rol r ON u.IdRol = r.IdRol WHERE u.IdUsuario = @IdUsuario AND u.Activo = 1 AND r.Activo = 1)
            THROW 50001, N'Usuario responsable no válido.', 1;
        DECLARE @EstadoActual INT;
        SELECT @EstadoActual = IdEstadoPedido FROM Pedido WITH (UPDLOCK, HOLDLOCK) WHERE IdPedido = @IdPedido;
        IF @EstadoActual IS NULL OR @EstadoActual NOT IN (1,2,3)
            THROW 50001, N'El pedido no puede cancelarse.', 1;
        IF NULLIF(LTRIM(RTRIM(@Motivo)), '') IS NULL THROW 50001, N'Motivo requerido.', 1;
        SET @FechaCambio = ISNULL(@FechaCambio, SYSDATETIME());
        IF @FechaCambio > SYSDATETIME() OR EXISTS (SELECT 1 FROM HistorialEstadoPedido WHERE IdPedido = @IdPedido AND FechaCambio > @FechaCambio)
            THROW 50001, N'Fecha de cancelación no válida.', 1;
        -- Reintegrar únicamente las salidas registradas para este pedido.
        DECLARE @Reintegro TABLE (IdProducto INT PRIMARY KEY, Cantidad INT);
        INSERT INTO @Reintegro SELECT IdProducto, -SUM(Cantidad) FROM MovimientoInventario
        WHERE IdPedido = @IdPedido AND TipoMovimiento = 'Salida' GROUP BY IdProducto;
        UPDATE i SET StockActual = i.StockActual + r.Cantidad, FechaActualizacion = SYSDATETIME()
        FROM Inventario i INNER JOIN @Reintegro r ON i.IdProducto = r.IdProducto;
        INSERT INTO MovimientoInventario (IdProducto, IdUsuario, IdPedido, TipoMovimiento, Cantidad, Motivo, FechaMovimiento)
        SELECT IdProducto, @IdUsuario, @IdPedido, 'Entrada', Cantidad, @Motivo, @FechaCambio FROM @Reintegro;
        UPDATE Pago SET Revertido = 1, FechaReversion = @FechaCambio WHERE IdPedido = @IdPedido AND Revertido = 0;
        UPDATE Pedido SET IdEstadoPedido = 6 WHERE IdPedido = @IdPedido;
        INSERT INTO HistorialEstadoPedido (IdPedido, IdEstadoPedido, IdUsuario, FechaCambio, Observacion)
        VALUES (@IdPedido, 6, @IdUsuario, @FechaCambio, @Motivo);
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

-- INVENTARIO Y RESEÑAS

-- RegistrarMovimientoInventario

CREATE PROCEDURE RegistrarMovimientoInventario
    @IdProducto INT,
    @IdUsuario INT,
    @TipoMovimiento VARCHAR(10),
    @Cantidad INT,
    @Motivo NVARCHAR(250),
    @FechaMovimiento DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Usuario u INNER JOIN Rol r ON u.IdRol = r.IdRol WHERE u.IdUsuario = @IdUsuario AND u.Activo = 1 AND r.Activo = 1)
            THROW 50001, N'Usuario responsable no válido.', 1;
        IF NULLIF(LTRIM(RTRIM(@Motivo)), '') IS NULL THROW 50001, N'Motivo requerido.', 1;
        UPDATE Inventario SET StockActual = StockActual + @Cantidad, FechaActualizacion = ISNULL(@FechaMovimiento, SYSDATETIME())
        WHERE IdProducto = @IdProducto AND StockActual + @Cantidad >= 0;
        IF @@ROWCOUNT = 0 THROW 50001, N'Inventario inexistente o stock insuficiente.', 1;
        INSERT INTO MovimientoInventario (IdProducto, IdUsuario, TipoMovimiento, Cantidad, Motivo, FechaMovimiento)
        VALUES (@IdProducto, @IdUsuario, @TipoMovimiento, @Cantidad, @Motivo, ISNULL(@FechaMovimiento, SYSDATETIME()));
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
-- ConsultarStockBajoMinimo
CREATE PROCEDURE ConsultarStockBajoMinimo
    @IdProducto INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.IdProducto, p.SKU, p.Nombre, i.StockActual, i.StockMinimo,
        i.StockMinimo - i.StockActual AS UnidadesFaltantes
    FROM Inventario i INNER JOIN Producto p ON i.IdProducto = p.IdProducto
    WHERE i.StockActual < i.StockMinimo AND (@IdProducto IS NULL OR p.IdProducto = @IdProducto);
END;
GO

-- ActualizarStockMinimo
CREATE PROCEDURE ActualizarStockMinimo
    @IdProducto INT,
    @StockMinimo INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Inventario SET StockMinimo = @StockMinimo, FechaActualizacion = SYSDATETIME() WHERE IdProducto = @IdProducto;
    IF @@ROWCOUNT = 0 THROW 50001, N'Inventario no encontrado.', 1;
END;
GO

-- InsertarResena
CREATE PROCEDURE InsertarResena
    @IdCliente INT,
    @IdProducto INT,
    @Calificacion TINYINT,
    @Comentario NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM vw_DetalleVentas WHERE IdCliente = @IdCliente
        AND IdProducto = @IdProducto AND EstadoPedido = N'Entregado')
        THROW 50001, N'Se requiere una compra entregada.', 1;
    INSERT INTO Resena (IdCliente, IdProducto, Calificacion, Comentario)
    VALUES (@IdCliente, @IdProducto, @Calificacion, @Comentario);
END;
GO

-- PROCEDIMIENTOS AUXILIARES PARA CARGA DE DATOS

-- InsertarRol
CREATE PROCEDURE InsertarRol
    @Nombre NVARCHAR(60),
    @Descripcion NVARCHAR(250),
    @IdRol INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Rol (Nombre, Descripcion)
    VALUES (@Nombre, @Descripcion);
    SET @IdRol = SCOPE_IDENTITY();
END;
GO

-- InsertarUsuario

CREATE PROCEDURE InsertarUsuario
    @IdRol INT,
    @Nombre NVARCHAR(60),
    @PrimerApellido NVARCHAR(60),
    @NombreUsuario NVARCHAR(128),
    @CorreoElectronico NVARCHAR(150),
    @SegundoApellido NVARCHAR(60) = NULL,
    @IdUsuario INT OUTPUT,
    @FechaRegistro DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Usuario (IdRol, Nombre, PrimerApellido, NombreUsuario, CorreoElectronico, SegundoApellido, FechaRegistro)
    VALUES (@IdRol, @Nombre, @PrimerApellido, @NombreUsuario, @CorreoElectronico, @SegundoApellido, ISNULL(@FechaRegistro, SYSDATETIME()));
    SET @IdUsuario = SCOPE_IDENTITY();
END;
GO

-- InsertarProvincia
CREATE PROCEDURE InsertarProvincia
    @Nombre NVARCHAR(30),
    @IdProvincia INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Provincia (Nombre)
    VALUES (@Nombre);
    SET @IdProvincia = SCOPE_IDENTITY();
END;
GO

-- InsertarCanton
CREATE PROCEDURE InsertarCanton
    @IdProvincia INT,
    @Nombre NVARCHAR(60),
    @IdCanton INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Canton (IdProvincia, Nombre)
    VALUES (@IdProvincia, @Nombre);
    SET @IdCanton = SCOPE_IDENTITY();
END;
GO

-- InsertarDistrito
CREATE PROCEDURE InsertarDistrito
    @IdCanton INT,
    @Nombre NVARCHAR(60),
    @IdDistrito INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Distrito (IdCanton, Nombre)
    VALUES (@IdCanton, @Nombre);
    SET @IdDistrito = SCOPE_IDENTITY();
END;
GO

-- InsertarDireccionCliente

CREATE PROCEDURE InsertarDireccionCliente
    @IdCliente INT,
    @IdDistrito INT,
    @DireccionExacta NVARCHAR(300),
    @IdDireccionCliente INT OUTPUT,
    @FechaRegistro DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO DireccionCliente (IdCliente, IdDistrito, DireccionExacta, FechaRegistro)
    VALUES (@IdCliente, @IdDistrito, @DireccionExacta, ISNULL(@FechaRegistro, SYSDATETIME()));
    SET @IdDireccionCliente = SCOPE_IDENTITY();
END;
GO

-- InsertarImagenProducto

CREATE PROCEDURE InsertarImagenProducto
    @IdProducto INT,
    @URL NVARCHAR(500),
    @Orden INT = 1,
    @TextoAlternativo NVARCHAR(200) = NULL,
    @IdImagenProducto INT OUTPUT,
    @FechaRegistro DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO ImagenProducto (IdProducto, URL, Orden, TextoAlternativo, FechaRegistro)
    VALUES (@IdProducto, @URL, @Orden, @TextoAlternativo, ISNULL(@FechaRegistro, SYSDATETIME()));
    SET @IdImagenProducto = SCOPE_IDENTITY();
END;
GO

-- InsertarMetodoPago

CREATE PROCEDURE InsertarMetodoPago
    @Nombre NVARCHAR(60),
    @Descripcion NVARCHAR(250) = NULL,
    @IdMetodoPago INT OUTPUT,
    @FechaRegistro DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO MetodoPago (Nombre, Descripcion, FechaRegistro)
    VALUES (@Nombre, @Descripcion, ISNULL(@FechaRegistro, SYSDATETIME()));
    SET @IdMetodoPago = SCOPE_IDENTITY();
END;
GO

-- InsertarEstadoPedido
CREATE PROCEDURE InsertarEstadoPedido
    @IdEstadoPedido INT,
    @Nombre NVARCHAR(50),
    @Descripcion NVARCHAR(250)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO EstadoPedido (IdEstadoPedido, Nombre, Descripcion)
    VALUES (@IdEstadoPedido, @Nombre, @Descripcion);
END;
GO
