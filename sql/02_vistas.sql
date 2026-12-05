USE PapeleriaClick;
GO


-- Creación de la vista de catálogo de productos

CREATE VIEW vw_CatalogoProductos AS
SELECT
    p.IdProducto,
    p.SKU,
    p.Nombre AS NombreProducto,
    p.Descripcion,
    p.IdMarca,
    m.Nombre AS Marca,
    p.IdCategoria,
    c.Nombre AS Categoria,
    p.PrecioVenta,
    i.StockActual,
    i.StockMinimo,
    ISNULL(pr.PorcentajeDescuento, 0) AS PorcentajeDescuento,
    CAST(p.PrecioVenta *
        (1 - ISNULL(pr.PorcentajeDescuento, 0) / 100.0)
        AS DECIMAL(12,2)) AS PrecioFinal,
    r.CalificacionPromedio,
    p.Activo
FROM Producto p
INNER JOIN Marca m ON p.IdMarca = m.IdMarca
INNER JOIN Categoria c ON p.IdCategoria = c.IdCategoria
LEFT JOIN Inventario i ON p.IdProducto = i.IdProducto
LEFT JOIN (
    SELECT
        IdProducto,
        MAX(PorcentajeDescuento) AS PorcentajeDescuento
    FROM Promocion
    WHERE Activo = 1
        AND CAST(GETDATE() AS DATE) BETWEEN FechaInicio AND FechaFin
    GROUP BY IdProducto
) pr ON p.IdProducto = pr.IdProducto
LEFT JOIN (
    SELECT
        IdProducto,
        AVG(CAST(Calificacion AS DECIMAL(4,2))) AS CalificacionPromedio
    FROM Resena
    WHERE Activo = 1
    GROUP BY IdProducto
) r ON p.IdProducto = r.IdProducto;
GO


-- Creación de la vista de detalle de ventas

CREATE VIEW vw_DetalleVentas AS
SELECT
    p.IdPedido,
    d.IdDetallePedido,
    p.FechaPedido,
    p.IdCliente,
    cl.Nombre + ' ' + cl.PrimerApellido
        + ISNULL(' ' + cl.SegundoApellido, '') AS NombreCliente,
    d.IdProducto,
    pr.SKU,
    pr.Nombre AS NombreProducto,
    pr.IdMarca,
    m.Nombre AS Marca,
    pr.IdCategoria,
    c.Nombre AS Categoria,
    e.Nombre AS EstadoPedido,
    d.Cantidad,
    d.PrecioUnitario,
    d.CostoUnitario,
    d.Descuento,
    d.Cantidad * d.PrecioUnitario AS IngresoBruto,
    (d.Cantidad * d.PrecioUnitario)
        - d.Descuento AS IngresoNeto,
    d.Cantidad * d.CostoUnitario AS CostoTotal,
    (d.Cantidad * d.PrecioUnitario)
        - d.Descuento
        - (d.Cantidad * d.CostoUnitario) AS UtilidadBruta
FROM DetallePedido d
INNER JOIN Pedido p ON d.IdPedido = p.IdPedido
INNER JOIN Cliente cl ON p.IdCliente = cl.IdCliente
INNER JOIN EstadoPedido e ON p.IdEstadoPedido = e.IdEstadoPedido
INNER JOIN Producto pr ON d.IdProducto = pr.IdProducto
INNER JOIN Marca m ON pr.IdMarca = m.IdMarca
INNER JOIN Categoria c ON pr.IdCategoria = c.IdCategoria
WHERE e.Nombre IN (
    N'Confirmado',
    N'En preparación',
    N'Enviado',
    N'Entregado'
);
GO


-- Creación de la vista de resumen de pedidos

CREATE VIEW vw_ResumenPedidos AS
SELECT
    p.IdPedido,
    p.FechaPedido,
    p.IdCliente,
    cl.Nombre + ' ' + cl.PrimerApellido
        + ISNULL(' ' + cl.SegundoApellido, '') AS NombreCliente,
    p.IdEstadoPedido,
    e.Nombre AS EstadoPedido,
    ISNULL(d.CantidadProductos, 0) AS CantidadProductos,
    ISNULL(d.CantidadUnidades, 0) AS CantidadUnidades,
    ISNULL(d.Subtotal, 0) AS Subtotal,
    ISNULL(d.DescuentoTotal, 0) AS DescuentoTotal,
    p.CostoEnvio,
    p.TotalPedido,
    mp.Nombre AS MetodoPago,
    pa.MontoPago,
    pa.FechaPago,
    pa.Revertido,
    pa.FechaReversion,
    prov.Nombre AS ProvinciaEntrega,
    ca.Nombre AS CantonEntrega,
    di.Nombre AS DistritoEntrega,
    p.DireccionExactaEntrega,
    en.NumeroGuia,
    en.Transportista,
    en.FechaEnvio
FROM Pedido p
INNER JOIN Cliente cl ON p.IdCliente = cl.IdCliente
INNER JOIN EstadoPedido e ON p.IdEstadoPedido = e.IdEstadoPedido
INNER JOIN Distrito di ON p.IdDistritoEntrega = di.IdDistrito
INNER JOIN Canton ca ON di.IdCanton = ca.IdCanton
INNER JOIN Provincia prov ON ca.IdProvincia = prov.IdProvincia
LEFT JOIN Pago pa ON p.IdPedido = pa.IdPedido
LEFT JOIN MetodoPago mp ON pa.IdMetodoPago = mp.IdMetodoPago
LEFT JOIN Envio en ON p.IdPedido = en.IdPedido
LEFT JOIN (
    SELECT
        IdPedido,
        COUNT(*) AS CantidadProductos,
        SUM(Cantidad) AS CantidadUnidades,
        SUM(Cantidad * PrecioUnitario) AS Subtotal,
        SUM(Descuento) AS DescuentoTotal
    FROM DetallePedido
    GROUP BY IdPedido
) d ON p.IdPedido = d.IdPedido;
GO


-- Verificación de las vistas

SELECT * FROM vw_CatalogoProductos;

SELECT * FROM vw_DetalleVentas;

SELECT * FROM vw_ResumenPedidos;