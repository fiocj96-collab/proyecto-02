USE PapeleriaClick;
GO

-- TRIGGERS

-- Auditoría de cambios de precio y costo de productos
CREATE TRIGGER tr_AuditoriaProducto
ON Producto
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO AuditoriaProducto (
        IdProducto,
        PrecioVentaAnterior,
        PrecioVentaNuevo,
        CostoUnitarioAnterior,
        CostoUnitarioNuevo,
        FechaCambio,
        UsuarioSQL
    )
    SELECT
        i.IdProducto,
        d.PrecioVenta,
        i.PrecioVenta,
        d.CostoUnitario,
        i.CostoUnitario,
        SYSDATETIME(),
        ORIGINAL_LOGIN()
    FROM inserted i
    INNER JOIN deleted d
        ON i.IdProducto = d.IdProducto
    WHERE i.PrecioVenta <> d.PrecioVenta
        OR i.CostoUnitario <> d.CostoUnitario;
END;
GO

-- Protección del detalle de pedido
CREATE TRIGGER tr_ProtegerDetallePedido
ON DetallePedido
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM deleted)
    BEGIN
        THROW 51001,
            'No se permite modificar o eliminar los detalles históricos de un pedido.',
            1;
    END;
END;
GO