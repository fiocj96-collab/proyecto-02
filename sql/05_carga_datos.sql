USE PapeleriaClick;
GO

/*
    CARGA MASIVA DE DATOS DE PRUEBA - PAPELERIACLICK
    -------------------------------------------------
    Ejecuta exactamente 1,000 llamadas a procedimientos almacenados:
      3 roles + 10 usuarios + 7 provincias + 14 cantones + 28 distritos
      + 6 estados + 4 metodos de pago + 20 marcas + 15 categorias
      + 250 clientes + 250 direcciones + 180 productos
      + 180 movimientos de inventario + 33 imagenes = 1,000 llamadas.

    Importante:
    - InsertarProducto también crea una fila en Inventario internamente.
    - El script está pensado para una base recién creada y vacía.
    - Se utilizan sufijos únicos para SKU, usuarios y correos.
    - Todo se ejecuta en una transacción. Si ocurre un error, se revierte.
*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRAN;

    DECLARE
        @i INT,
        @IdRolAdmin INT,
        @IdRolBodega INT,
        @IdRolVentas INT,
        @IdUsuario INT,
        @IdProvincia INT,
        @IdCanton INT,
        @IdDistrito INT,
        @IdEstadoPedido INT,
        @IdMetodoPago INT,
        @IdMarca INT,
        @IdCategoria INT,
        @IdCliente INT,
        @IdDireccionCliente INT,
        @IdProducto INT,
        @IdImagenProducto INT;

    DECLARE @Usuarios TABLE (Numero INT PRIMARY KEY, IdUsuario INT NOT NULL);
    DECLARE @Distritos TABLE (Numero INT PRIMARY KEY, IdDistrito INT NOT NULL);
    DECLARE @Marcas TABLE (Numero INT PRIMARY KEY, IdMarca INT NOT NULL);
    DECLARE @Categorias TABLE (Numero INT PRIMARY KEY, IdCategoria INT NOT NULL);
    DECLARE @Clientes TABLE (Numero INT PRIMARY KEY, IdCliente INT NOT NULL);
    DECLARE @Productos TABLE (Numero INT PRIMARY KEY, IdProducto INT NOT NULL);

    /* 1) ROLES: 3 */
    EXEC InsertarRol N'Administrador', N'Administración general del sistema', @IdRolAdmin OUTPUT;
    EXEC InsertarRol N'Bodega', N'Control de inventario y despacho', @IdRolBodega OUTPUT;
    EXEC InsertarRol N'Ventas', N'Atención de clientes y pedidos', @IdRolVentas OUTPUT;

    /* 2) USUARIOS: 10 */
    SET @i = 1;
    WHILE @i <= 10
    BEGIN
        DECLARE @RolUsuario INT = CASE WHEN @i <= 2 THEN @IdRolAdmin WHEN @i <= 6 THEN @IdRolBodega ELSE @IdRolVentas END;
        EXEC InsertarUsuario
            @IdRol = @RolUsuario,
            @Nombre = CONCAT(N'Usuario', @i),
            @PrimerApellido = CONCAT(N'Apellido', @i),
            @NombreUsuario = CONCAT(N'usuario', RIGHT('00' + CAST(@i AS VARCHAR(2)), 2)),
            @CorreoElectronico = CONCAT(N'usuario', RIGHT('00' + CAST(@i AS VARCHAR(2)), 2), N'@papeleriaclick.cr'),
            @SegundoApellido = N'Pruebas',
            @IdUsuario = @IdUsuario OUTPUT;
        INSERT INTO @Usuarios VALUES (@i, @IdUsuario);
        SET @i += 1;
    END;

    /* 3) PROVINCIAS: 7; CANTONES: 14; DISTRITOS: 28 */
    DECLARE @Provincias TABLE (Numero INT PRIMARY KEY, Nombre NVARCHAR(30));
    INSERT INTO @Provincias VALUES
      (1,N'San José'),(2,N'Alajuela'),(3,N'Cartago'),(4,N'Heredia'),
      (5,N'Guanacaste'),(6,N'Puntarenas'),(7,N'Limón');

    SET @i = 1;
    WHILE @i <= 7
    BEGIN
        DECLARE @NombreProvincia NVARCHAR(30);
        SELECT @NombreProvincia = Nombre FROM @Provincias WHERE Numero = @i;
        EXEC InsertarProvincia @NombreProvincia, @IdProvincia OUTPUT;

        DECLARE @j INT = 1;
        WHILE @j <= 2
        BEGIN
            EXEC InsertarCanton @IdProvincia, CONCAT(N'Cantón ', @i, N'-', @j), @IdCanton OUTPUT;

            DECLARE @k INT = 1;
            WHILE @k <= 2
            BEGIN
                EXEC InsertarDistrito @IdCanton, CONCAT(N'Distrito ', @i, N'-', @j, N'-', @k), @IdDistrito OUTPUT;
                INSERT INTO @Distritos VALUES (((@i - 1) * 4) + ((@j - 1) * 2) + @k, @IdDistrito);
                SET @k += 1;
            END;
            SET @j += 1;
        END;
        SET @i += 1;
    END;

    /* 4) ESTADOS DE PEDIDO: 6 */
    EXEC InsertarEstadoPedido 1, N'Confirmado', N'Pedido confirmado';
    EXEC InsertarEstadoPedido 2, N'En preparación', N'Pedido en preparación';
    EXEC InsertarEstadoPedido 3, N'Preparado', N'Pedido listo para envío';
    EXEC InsertarEstadoPedido 4, N'Enviado', N'Pedido entregado al transportista';
    EXEC InsertarEstadoPedido 5, N'Entregado', N'Pedido entregado al cliente';
    EXEC InsertarEstadoPedido 6, N'Cancelado', N'Pedido cancelado';

    /* 5) MÉTODOS DE PAGO: 4 */
    EXEC InsertarMetodoPago N'Tarjeta', N'Tarjeta de crédito o débito', @IdMetodoPago OUTPUT;
    EXEC InsertarMetodoPago N'SINPE Móvil', N'Pago mediante SINPE Móvil', @IdMetodoPago OUTPUT;
    EXEC InsertarMetodoPago N'Transferencia', N'Transferencia bancaria', @IdMetodoPago OUTPUT;
    EXEC InsertarMetodoPago N'Efectivo', N'Pago en efectivo contra entrega', @IdMetodoPago OUTPUT;

    /* 6) MARCAS: 20 */
    SET @i = 1;
    WHILE @i <= 20
    BEGIN
        EXEC InsertarMarca
            @Nombre = CONCAT(N'Marca ', RIGHT('00' + CAST(@i AS VARCHAR(2)), 2)),
            @Descripcion = CONCAT(N'Marca de prueba número ', @i),
            @IdMarca = @IdMarca OUTPUT;
        INSERT INTO @Marcas VALUES (@i, @IdMarca);
        SET @i += 1;
    END;

    /* 7) CATEGORÍAS: 15 */
    SET @i = 1;
    WHILE @i <= 15
    BEGIN
        EXEC InsertarCategoria
            @Nombre = CONCAT(N'Categoría ', RIGHT('00' + CAST(@i AS VARCHAR(2)), 2)),
            @Descripcion = CONCAT(N'Categoría de prueba número ', @i),
            @IdCategoria = @IdCategoria OUTPUT;
        INSERT INTO @Categorias VALUES (@i, @IdCategoria);
        SET @i += 1;
    END;

    /* 8) CLIENTES: 250 */
    SET @i = 1;
    WHILE @i <= 250
    BEGIN
        EXEC InsertarCliente
            @Nombre = CONCAT(N'Cliente', @i),
            @PrimerApellido = CONCAT(N'Apellido', ((@i - 1) % 40) + 1),
            @CorreoElectronico = CONCAT(N'cliente', RIGHT('0000' + CAST(@i AS VARCHAR(4)), 4), N'@correo.cr'),
            @SegundoApellido = CONCAT(N'Segundo', ((@i - 1) % 30) + 1),
            @Telefono = CONCAT('8', RIGHT('0000000' + CAST(1000000 + @i AS VARCHAR(7)), 7)),
            @IdCliente = @IdCliente OUTPUT;
        INSERT INTO @Clientes VALUES (@i, @IdCliente);
        SET @i += 1;
    END;

    /* 9) DIRECCIONES: 250, una por cliente */
    SET @i = 1;
    WHILE @i <= 250
    BEGIN
        SELECT @IdCliente = IdCliente FROM @Clientes WHERE Numero = @i;
        SELECT @IdDistrito = IdDistrito FROM @Distritos WHERE Numero = ((@i - 1) % 28) + 1;

        EXEC InsertarDireccionCliente
            @IdCliente = @IdCliente,
            @IdDistrito = @IdDistrito,
            @DireccionExacta = CONCAT(N'Casa ', @i, N', 100 metros norte de la escuela, datos de prueba'),
            @IdDireccionCliente = @IdDireccionCliente OUTPUT;
        SET @i += 1;
    END;

    /* 10) PRODUCTOS: 180. InsertarProducto crea también su Inventario. */
    SET @i = 1;
    WHILE @i <= 180
    BEGIN
        SELECT @IdMarca = IdMarca FROM @Marcas WHERE Numero = ((@i - 1) % 20) + 1;
        SELECT @IdCategoria = IdCategoria FROM @Categorias WHERE Numero = ((@i - 1) % 15) + 1;

        EXEC InsertarProducto
            @IdMarca = @IdMarca,
            @IdCategoria = @IdCategoria,
            @SKU = CONCAT('SKU-', RIGHT('0000' + CAST(@i AS VARCHAR(4)), 4)),
            @Nombre = CONCAT(N'Producto de papelería ', RIGHT('0000' + CAST(@i AS VARCHAR(4)), 4)),
            @PrecioVenta = CAST(500 + ((@i * 137) % 14500) AS DECIMAL(12,2)),
            @CostoUnitario = CAST(250 + ((@i * 83) % 7000) AS DECIMAL(12,2)),
            @Descripcion = CONCAT(N'Producto generado para pruebas. Registro ', @i),
            @StockMinimo = 5 + (@i % 16),
            @IdProducto = @IdProducto OUTPUT;
        INSERT INTO @Productos VALUES (@i, @IdProducto);
        SET @i += 1;
    END;

    /* 11) MOVIMIENTOS DE INVENTARIO: 180, uno por producto */
    SELECT @IdUsuario = IdUsuario FROM @Usuarios WHERE Numero = 3;
    SET @i = 1;
    WHILE @i <= 180
    BEGIN
        SELECT @IdProducto = IdProducto FROM @Productos WHERE Numero = @i;
        EXEC RegistrarMovimientoInventario
            @IdProducto = @IdProducto,
            @IdUsuario = @IdUsuario,
            @TipoMovimiento = 'Entrada',
            @Cantidad = 20 + ((@i * 7) % 181),
            @Motivo = N'Carga inicial de datos de prueba';
        SET @i += 1;
    END;

    /* 12) IMÁGENES: 33 */
    SET @i = 1;
    WHILE @i <= 33
    BEGIN
        SELECT @IdProducto = IdProducto FROM @Productos WHERE Numero = @i;
        EXEC InsertarImagenProducto
            @IdProducto = @IdProducto,
            @URL = CONCAT(N'https://ejemplo.local/productos/', RIGHT('0000' + CAST(@i AS VARCHAR(4)), 4), N'.jpg'),
            @Orden = 1,
            @TextoAlternativo = CONCAT(N'Imagen del producto ', @i),
            @IdImagenProducto = @IdImagenProducto OUTPUT;
        SET @i += 1;
    END;

    COMMIT;

    PRINT N'Carga completada correctamente: 1,000 llamadas a procedimientos almacenados.';

    /* Verificación de las filas principales generadas */
    SELECT N'Rol' AS Tabla, COUNT(*) AS Cantidad FROM Rol
    UNION ALL SELECT N'Usuario', COUNT(*) FROM Usuario
    UNION ALL SELECT N'Provincia', COUNT(*) FROM Provincia
    UNION ALL SELECT N'Canton', COUNT(*) FROM Canton
    UNION ALL SELECT N'Distrito', COUNT(*) FROM Distrito
    UNION ALL SELECT N'EstadoPedido', COUNT(*) FROM EstadoPedido
    UNION ALL SELECT N'MetodoPago', COUNT(*) FROM MetodoPago
    UNION ALL SELECT N'Marca', COUNT(*) FROM Marca
    UNION ALL SELECT N'Categoria', COUNT(*) FROM Categoria
    UNION ALL SELECT N'Cliente', COUNT(*) FROM Cliente
    UNION ALL SELECT N'DireccionCliente', COUNT(*) FROM DireccionCliente
    UNION ALL SELECT N'Producto', COUNT(*) FROM Producto
    UNION ALL SELECT N'Inventario', COUNT(*) FROM Inventario
    UNION ALL SELECT N'MovimientoInventario', COUNT(*) FROM MovimientoInventario
    UNION ALL SELECT N'ImagenProducto', COUNT(*) FROM ImagenProducto;

    SELECT TOP (20) * FROM vw_CatalogoProductos ORDER BY IdProducto;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;

    SELECT
        ERROR_NUMBER() AS NumeroError,
        ERROR_LINE() AS LineaError,
        ERROR_PROCEDURE() AS Procedimiento,
        ERROR_MESSAGE() AS MensajeError;

    THROW;
END CATCH;
GO
