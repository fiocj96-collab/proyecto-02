USE PapeleriaClick;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;

-- Ejecutar una sola vez sobre la base sin datos.
BEGIN TRY
    BEGIN TRAN;
    IF EXISTS (SELECT 1 FROM Marca) OR EXISTS (SELECT 1 FROM Cliente) OR EXISTS (SELECT 1 FROM Rol) OR EXISTS (SELECT 1 FROM Provincia) OR EXISTS (SELECT 1 FROM EstadoPedido) OR EXISTS (SELECT 1 FROM MetodoPago)
        THROW 51100, N'La carga requiere una base vacía.', 1;

    DECLARE @Id INT, @Rol INT, @Usuario INT, @Provincia INT, @Canton INT, @Distrito INT, @Metodo INT, @Marca INT, @Categoria INT, @Producto INT, @Cliente INT, @Direccion INT, @Pedido INT;
    DECLARE @i INT, @j INT, @g INT, @Nombre NVARCHAR(150), @SKU VARCHAR(30), @Correo NVARCHAR(150), @Texto NVARCHAR(300), @Precio DECIMAL(12,2), @Costo DECIMAL(12,2), @Stock INT, @Fecha DATETIME2(0), @Guia VARCHAR(50);
    DECLARE @Alta DATETIME2(0) = '20251201';
    DECLARE @Marcas TABLE (Numero INT PRIMARY KEY, Id INT);
    DECLARE @Categorias TABLE (Numero INT PRIMARY KEY, Id INT, Nombre NVARCHAR(100));
    DECLARE @Productos TABLE (Numero INT PRIMARY KEY, Id INT);
    DECLARE @Clientes TABLE (Numero INT PRIMARY KEY, Id INT, Direccion INT);

    -- Datos maestros
    EXEC InsertarRol N'Sistema', N'Operaciones automáticas', @Rol OUTPUT;
    EXEC InsertarUsuario @Rol, N'Sistema', N'Papelería', N'sistema', N'sistema@example.invalid', @IdUsuario=@Usuario OUTPUT, @FechaRegistro=@Alta;
    EXEC InsertarProvincia N'Heredia', @Provincia OUTPUT;
    EXEC InsertarCanton @Provincia, N'Heredia', @Canton OUTPUT;
    EXEC InsertarDistrito @Canton, N'Heredia', @Distrito OUTPUT;
    EXEC InsertarMetodoPago N'Tarjeta de crédito', @IdMetodoPago=@Metodo OUTPUT, @FechaRegistro=@Alta;
    EXEC InsertarEstadoPedido 1, N'Pendiente', N'Estado Pendiente del pedido';
    EXEC InsertarEstadoPedido 2, N'Confirmado', N'Estado Confirmado del pedido';
    EXEC InsertarEstadoPedido 3, N'En preparación', N'Estado En preparación del pedido';
    EXEC InsertarEstadoPedido 4, N'Enviado', N'Estado Enviado del pedido';
    EXEC InsertarEstadoPedido 5, N'Entregado', N'Estado Entregado del pedido';
    EXEC InsertarEstadoPedido 6, N'Cancelado', N'Estado Cancelado del pedido';

    -- Marcas y categorías
    EXEC InsertarMarca N'Marca 01', @IdMarca=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Marcas VALUES (1, @Id);
    EXEC InsertarCategoria N'Cuadernos', @IdCategoria=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Categorias VALUES (1, @Id, N'Cuadernos');
    EXEC InsertarMarca N'Marca 02', @IdMarca=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Marcas VALUES (2, @Id);
    EXEC InsertarCategoria N'Lápices', @IdCategoria=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Categorias VALUES (2, @Id, N'Lápices');
    EXEC InsertarMarca N'Marca 03', @IdMarca=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Marcas VALUES (3, @Id);
    EXEC InsertarCategoria N'Bolígrafos', @IdCategoria=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Categorias VALUES (3, @Id, N'Bolígrafos');
    EXEC InsertarMarca N'Marca 04', @IdMarca=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Marcas VALUES (4, @Id);
    EXEC InsertarCategoria N'Marcadores', @IdCategoria=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Categorias VALUES (4, @Id, N'Marcadores');
    EXEC InsertarMarca N'Marca 05', @IdMarca=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Marcas VALUES (5, @Id);
    EXEC InsertarCategoria N'Papel', @IdCategoria=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Categorias VALUES (5, @Id, N'Papel');
    EXEC InsertarMarca N'Marca 06', @IdMarca=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Marcas VALUES (6, @Id);
    EXEC InsertarCategoria N'Carpetas', @IdCategoria=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Categorias VALUES (6, @Id, N'Carpetas');
    EXEC InsertarMarca N'Marca 07', @IdMarca=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Marcas VALUES (7, @Id);
    EXEC InsertarCategoria N'Pegamento', @IdCategoria=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Categorias VALUES (7, @Id, N'Pegamento');
    EXEC InsertarMarca N'Marca 08', @IdMarca=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Marcas VALUES (8, @Id);
    EXEC InsertarCategoria N'Tijeras', @IdCategoria=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Categorias VALUES (8, @Id, N'Tijeras');
    EXEC InsertarMarca N'Marca 09', @IdMarca=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Marcas VALUES (9, @Id);
    EXEC InsertarCategoria N'Reglas', @IdCategoria=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Categorias VALUES (9, @Id, N'Reglas');
    EXEC InsertarMarca N'Marca 10', @IdMarca=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Marcas VALUES (10, @Id);
    EXEC InsertarCategoria N'Borradores', @IdCategoria=@Id OUTPUT, @FechaRegistro=@Alta;
    INSERT INTO @Categorias VALUES (10, @Id, N'Borradores');

    -- Productos e inventario inicial
    SET @i=1;
    WHILE @i<=50
    BEGIN
        SET @g=(@i-1)%10+1;
        SELECT @Marca=Id FROM @Marcas WHERE Numero=@g;
        SELECT @Categoria=Id, @Nombre=Nombre FROM @Categorias WHERE Numero=@g;
        SET @SKU='P'+RIGHT('000'+CAST(@i AS VARCHAR(3)),3);
        SET @Nombre=@Nombre+N' / modelo '+CAST(@i AS NVARCHAR(3));
        SET @Precio=1000+@i*100;
        SET @Costo=600+@i*50;
        EXEC InsertarProducto @Marca,@Categoria,@SKU,@Nombre,@Precio,@Costo,@StockMinimo=5,@IdProducto=@Producto OUTPUT,@FechaRegistro=@Alta;
        INSERT INTO @Productos VALUES (@i,@Producto);
        SET @Texto=N'https://example.invalid/'+@SKU+N'.jpg';
        EXEC InsertarImagenProducto @Producto,@Texto,@IdImagenProducto=@Id OUTPUT,@FechaRegistro=@Alta;
        SET @Stock=CASE @i WHEN 48 THEN 1 WHEN 49 THEN 0 WHEN 50 THEN 2 ELSE 100 END;
        IF @Stock>0 EXEC RegistrarMovimientoInventario @Producto,@Usuario,'Entrada',@Stock,N'Carga inicial',@FechaMovimiento=@Alta;
        SET @i=@i+1;
    END;

    -- Promociones
    SELECT @Producto=Id FROM @Productos WHERE Numero=1;
    EXEC InsertarPromocion @Producto,N'Promoción 1',10,'20260101','20991231',@FechaRegistro=@Alta;
    SELECT @Producto=Id FROM @Productos WHERE Numero=1;
    EXEC InsertarPromocion @Producto,N'Promoción 2',5,'20260101','20260131',@FechaRegistro=@Alta;
    SELECT @Producto=Id FROM @Productos WHERE Numero=2;
    EXEC InsertarPromocion @Producto,N'Promoción 3',15,'20250101','20251231',@FechaRegistro=@Alta;
    SELECT @Producto=Id FROM @Productos WHERE Numero=18;
    EXEC InsertarPromocion @Producto,N'Promoción 4',20,'20260101','20261231',@FechaRegistro=@Alta;
    SELECT @Producto=Id FROM @Productos WHERE Numero=19;
    EXEC InsertarPromocion @Producto,N'Promoción 5',25,'20260101','20261231',@FechaRegistro=@Alta;

    -- Clientes y direcciones
    SET @i=1;
    WHILE @i<=20
    BEGIN
        SET @Nombre=N'Cliente '+RIGHT('00'+CAST(@i AS VARCHAR(2)),2);
        SET @Correo=N'cliente'+CAST(@i AS NVARCHAR(2))+N'@example.invalid';
        EXEC InsertarCliente @Nombre,N'Prueba',@Correo,@IdCliente=@Cliente OUTPUT,@FechaRegistro=@Alta;
        SET @Texto=N'Dirección ficticia '+CAST(@i AS NVARCHAR(2));
        EXEC InsertarDireccionCliente @Cliente,@Distrito,@Texto,@Direccion OUTPUT,@FechaRegistro=@Alta;
        INSERT INTO @Clientes VALUES (@i,@Cliente,@Direccion);
        SET @i=@i+1;
    END;

    -- Compras y seguimiento: enero, febrero y abril de 2026
    SET @j=1;
    WHILE @j<=2
    BEGIN
        SET @i=1;
        WHILE @i<=15
        BEGIN
            SELECT @Cliente=Id,@Direccion=Direccion FROM @Clientes WHERE Numero=@i;
            SET @Fecha=DATEFROMPARTS(2026,CASE WHEN @j=1 THEN 1 WHEN @i<=10 THEN 2 ELSE 4 END,@i);
            SELECT @Producto=Id FROM @Productos WHERE Numero=1;
            EXEC AgregarLineaCarrito @Cliente,@Producto,2;
            SELECT @Producto=Id FROM @Productos WHERE Numero=2;
            EXEC AgregarLineaCarrito @Cliente,@Producto,1;
            SELECT @Producto=Id FROM @Productos WHERE Numero=@i+2;
            EXEC AgregarLineaCarrito @Cliente,@Producto,1;
            EXEC RealizarCompra @Cliente,@Direccion,@Metodo,@Usuario,@Pedido OUTPUT,@Fecha;
            EXEC CambiarEstadoPedido @Pedido,3,@Usuario,@FechaCambio=@Fecha;
            SET @Guia='GUIA-'+CAST(@Pedido AS VARCHAR(20));
            EXEC CambiarEstadoPedido @Pedido,4,@Usuario,@NumeroGuia=@Guia,@Transportista=N'Transporte ficticio',@FechaCambio=@Fecha;
            EXEC CambiarEstadoPedido @Pedido,5,@Usuario,@FechaCambio=@Fecha;
            IF @j=1
            BEGIN
                SELECT @Producto=Id FROM @Productos WHERE Numero=1;
                EXEC InsertarResena @Cliente,@Producto,5,N'Producto de prueba';
                IF @i<=5
                BEGIN
                    SELECT @Producto=Id FROM @Productos WHERE Numero=2;
                    EXEC InsertarResena @Cliente,@Producto,4,N'Producto de prueba';
                END;
            END;
            SET @i=@i+1;
        END;
        SET @j=@j+1;
    END;
    COMMIT;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    THROW;
END CATCH;
GO



-- Carga ampliada

USE PapeleriaClick;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRY
    BEGIN TRAN;
    DECLARE @i INT, @Id INT, @Marca INT, @Categoria INT, @Producto INT,
        @Cliente INT, @Direccion INT, @Distrito INT, @Usuario INT,
        @Nombre NVARCHAR(150), @Apellido NVARCHAR(60), @Correo NVARCHAR(150),
        @Texto NVARCHAR(300), @SKU VARCHAR(30), @Precio DECIMAL(12,2),
        @Costo DECIMAL(12,2), @Minimo INT, @Stock INT;
    DECLARE @Alta DATETIME2(0) = '20260501';
    DECLARE @Marcas TABLE (Numero INT PRIMARY KEY, Id INT);
    DECLARE @Categorias TABLE (Numero INT PRIMARY KEY, Id INT);
    SELECT @Usuario = IdUsuario FROM Usuario WHERE NombreUsuario = N'sistema' AND Activo = 1;
    SELECT @Distrito = MIN(IdDistrito) FROM Distrito;
    IF @Usuario IS NULL OR @Distrito IS NULL OR NOT EXISTS (SELECT 1 FROM Producto WHERE SKU = 'P001')
        THROW 51101, N'Primero se requiere la carga inicial.', 1;

    -- Diez marcas adicionales
    SET @i = 11;
    WHILE @i <= 20
    BEGIN
        SET @Nombre = N'Marca ' + CAST(@i AS NVARCHAR(3));
        IF NOT EXISTS (SELECT 1 FROM Marca WHERE Nombre = @Nombre)
            EXEC InsertarMarca @Nombre, @IdMarca=@Id OUTPUT, @FechaRegistro=@Alta;
        SET @i += 1;
    END;
    -- Cinco categorías adicionales
    SET @i = 11;
    WHILE @i <= 15
    BEGIN
        SET @Nombre = N'Categoría ' + CAST(@i AS NVARCHAR(3));
        IF NOT EXISTS (SELECT 1 FROM Categoria WHERE Nombre = @Nombre)
            EXEC InsertarCategoria @Nombre, @IdCategoria=@Id OUTPUT, @FechaRegistro=@Alta;
        SET @i += 1;
    END;
    INSERT INTO @Marcas SELECT ROW_NUMBER() OVER (ORDER BY IdMarca), IdMarca FROM Marca WHERE Activo=1;
    INSERT INTO @Categorias SELECT ROW_NUMBER() OVER (ORDER BY IdCategoria), IdCategoria FROM Categoria WHERE Activo=1;
    DECLARE @NumMarcas INT, @NumCategorias INT;
    SELECT @NumMarcas=COUNT(*) FROM @Marcas;
    SELECT @NumCategorias=COUNT(*) FROM @Categorias;

    -- 130 productos adicionales con SKU propios, inventario e imágenes
    SET @i = 51;
    WHILE @i <= 180
    BEGIN
        SET @SKU = 'SKU-' + RIGHT('0000' + CAST(@i AS VARCHAR(4)),4);
        IF NOT EXISTS (SELECT 1 FROM Producto WHERE SKU=@SKU)
        BEGIN
            SELECT @Marca=Id FROM @Marcas WHERE Numero=(@i-1)%@NumMarcas+1;
            SELECT @Categoria=Id FROM @Categorias WHERE Numero=(@i-1)%@NumCategorias+1;
            SET @Nombre=N'Producto de papelería ' + RIGHT('0000'+CAST(@i AS VARCHAR(4)),4);
            SET @Precio=500+(@i*137)%14500;
            SET @Costo=ROUND(@Precio*0.6,2);
            SET @Minimo=5+@i%16;
            SET @Stock=20+(@i*7)%181;
            EXEC InsertarProducto @Marca,@Categoria,@SKU,@Nombre,@Precio,@Costo,@StockMinimo=@Minimo,@IdProducto=@Producto OUTPUT,@FechaRegistro=@Alta;
            EXEC RegistrarMovimientoInventario @Producto,@Usuario,'Entrada',@Stock,N'Carga complementaria',@FechaMovimiento=@Alta;
            IF @i<=83
            BEGIN
                SET @Texto=N'https://example.invalid/'+@SKU+N'.jpg';
                EXEC InsertarImagenProducto @Producto,@Texto,@IdImagenProducto=@Id OUTPUT,@FechaRegistro=@Alta;
            END;
        END;
        SET @i+=1;
    END;

    -- 230 clientes adicionales, cada uno con una dirección
    SET @i=21;
    WHILE @i<=250
    BEGIN
        SET @Correo=N'cliente'+RIGHT('0000'+CAST(@i AS VARCHAR(4)),4)+N'@example.invalid';
        IF NOT EXISTS (SELECT 1 FROM Cliente WHERE CorreoElectronico=@Correo)
        BEGIN
            SET @Nombre=N'Cliente '+CAST(@i AS NVARCHAR(4));
            SET @Apellido=N'Apellido '+CAST((@i-1)%40+1 AS NVARCHAR(4));
            EXEC InsertarCliente @Nombre,@Apellido,@Correo,@IdCliente=@Cliente OUTPUT,@FechaRegistro=@Alta;
            SET @Texto=N'Casa '+CAST(@i AS NVARCHAR(4))+N', dirección ficticia';
            EXEC InsertarDireccionCliente @Cliente,@Distrito,@Texto,@Direccion OUTPUT,@FechaRegistro=@Alta;
        END;
        SET @i+=1;
    END;
    COMMIT;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    THROW;
END CATCH;
GO
SELECT N'Marca' AS Tabla, COUNT(*) AS Cantidad FROM Marca
UNION ALL SELECT N'Categoria', COUNT(*) FROM Categoria
UNION ALL SELECT N'Producto', COUNT(*) FROM Producto
UNION ALL SELECT N'Cliente', COUNT(*) FROM Cliente
UNION ALL SELECT N'Pedido', COUNT(*) FROM Pedido
UNION ALL SELECT N'DetallePedido', COUNT(*) FROM DetallePedido
UNION ALL SELECT N'Promocion', COUNT(*) FROM Promocion
UNION ALL SELECT N'Resena', COUNT(*) FROM Resena
UNION ALL SELECT N'MovimientoInventario', COUNT(*) FROM MovimientoInventario;
GO