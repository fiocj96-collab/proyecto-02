USE PapeleriaClick;
GO

-- REPORTES COMERCIALES
-- Las ventas válidas se consultan en vw_DetalleVentas.

-- R1 - Top5Clientes
CREATE PROCEDURE R1_Top5Clientes
    @FechaInicio DATE = NULL,
    @FechaFin DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (5) IdCliente, NombreCliente AS Cliente,
        SUM(IngresoNeto) AS MontoComprado,
        COUNT(DISTINCT IdPedido) AS CantidadPedidos,
        COUNT(DISTINCT IdProducto) AS ProductosDistintos
    FROM vw_DetalleVentas
    WHERE (@FechaInicio IS NULL OR FechaPedido >= @FechaInicio)
        AND (@FechaFin IS NULL OR FechaPedido < DATEADD(DAY, 1, @FechaFin))
    GROUP BY IdCliente, NombreCliente
    ORDER BY MontoComprado DESC, CantidadPedidos DESC, IdCliente;
END;
GO

-- R2 - Matriz Cliente Categoria
CREATE PROCEDURE R2_MatrizClienteCategoria AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cols NVARCHAR(MAX),@cols0 NVARCHAR(MAX),@sql NVARCHAR(MAX);
    SELECT @cols=STRING_AGG(CAST(QUOTENAME(Nombre) AS NVARCHAR(MAX)),N',') FROM Categoria;
    SELECT @cols0 = STRING_AGG(CAST(N'ISNULL(' + QUOTENAME(Nombre) + N',0) AS ' + QUOTENAME(Nombre) AS NVARCHAR(MAX)), N',') FROM Categoria;
    IF @cols IS NULL BEGIN SELECT N'No existen categorias.' Mensaje; RETURN; END;
    SET @sql=N'
    SELECT IdCliente,Cliente,'+@cols0+N'
    FROM (
        SELECT c.IdCliente,
            c.Nombre + N'' '' + c.PrimerApellido + ISNULL(N'' '' + c.SegundoApellido,N'''') Cliente,
            ca.Nombre Categoria,
            v.IngresoNeto AS Monto
        FROM Cliente c CROSS JOIN Categoria ca
        LEFT JOIN vw_DetalleVentas v
            ON c.IdCliente=v.IdCliente AND ca.IdCategoria=v.IdCategoria
    ) f PIVOT(SUM(Monto) FOR Categoria IN ('+@cols+N')) pv
    ORDER BY IdCliente;';
    EXEC sys.sp_executesql @sql;
END;
GO

-- R3 - Ventas Mensuales Marca
CREATE PROCEDURE R3_VentasMensualesMarca
    @Anio INT
AS
BEGIN
    SET NOCOUNT ON;

    ;WITH Meses AS (
        SELECT 1 AS Mes
        UNION ALL
        SELECT Mes + 1 FROM Meses WHERE Mes < 12
    )
    SELECT ma.IdMarca, ma.Nombre AS Marca, m.Mes,
        ISNULL(SUM(v.IngresoNeto), 0) AS Ventas
    FROM Marca ma CROSS JOIN Meses m
    LEFT JOIN vw_DetalleVentas v ON ma.IdMarca = v.IdMarca
        AND MONTH(v.FechaPedido) = m.Mes
        AND v.FechaPedido >= DATEFROMPARTS(@Anio, 1, 1)
        AND v.FechaPedido < DATEFROMPARTS(@Anio + 1, 1, 1)
    GROUP BY ma.IdMarca, ma.Nombre, m.Mes
    ORDER BY ma.Nombre, m.Mes;
END;
GO

-- R4 - Evolucion Mensual
CREATE PROCEDURE R4_EvolucionMensual
    @Anio INT
AS
BEGIN
    SET NOCOUNT ON;

    ;WITH Meses AS (
        SELECT 1 AS Mes
        UNION ALL
        SELECT Mes + 1 FROM Meses WHERE Mes < 12
    )
    SELECT m.Mes, DATENAME(MONTH, DATEFROMPARTS(@Anio, m.Mes, 1)) AS NombreMes,
        ISNULL(SUM(v.IngresoNeto), 0) AS Ventas,
        COUNT(DISTINCT v.IdPedido) AS Pedidos,
        CAST(SUM(v.IngresoNeto) / NULLIF(COUNT(DISTINCT v.IdPedido), 0) AS DECIMAL(16,2)) AS TicketPromedio
    FROM Meses m
    LEFT JOIN vw_DetalleVentas v ON MONTH(v.FechaPedido) = m.Mes
        AND v.FechaPedido >= DATEFROMPARTS(@Anio, 1, 1)
        AND v.FechaPedido < DATEFROMPARTS(@Anio + 1, 1, 1)
    GROUP BY m.Mes
    ORDER BY m.Mes;
END;
GO

-- R5 - Productos Mas Vendidos
CREATE PROCEDURE R5_ProductosMasVendidos
    @FechaInicio DATE = NULL,
    @FechaFin DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (10) IdProducto, SKU, NombreProducto AS Producto, Marca, Categoria,
        SUM(Cantidad) AS Unidades, SUM(IngresoNeto) AS Ingresos
    FROM vw_DetalleVentas
    WHERE (@FechaInicio IS NULL OR FechaPedido >= @FechaInicio)
        AND (@FechaFin IS NULL OR FechaPedido < DATEADD(DAY, 1, @FechaFin))
    GROUP BY IdProducto, SKU, NombreProducto, Marca, Categoria
    ORDER BY Unidades DESC, Ingresos DESC, IdProducto;

    SELECT TOP (10) IdProducto, SKU, NombreProducto AS Producto, Marca, Categoria,
        SUM(Cantidad) AS Unidades, SUM(IngresoNeto) AS Ingresos
    FROM vw_DetalleVentas
    WHERE (@FechaInicio IS NULL OR FechaPedido >= @FechaInicio)
        AND (@FechaFin IS NULL OR FechaPedido < DATEADD(DAY, 1, @FechaFin))
    GROUP BY IdProducto, SKU, NombreProducto, Marca, Categoria
    ORDER BY Ingresos DESC, Unidades DESC, IdProducto;
END;
GO

-- R6 - Inventario Critico
CREATE PROCEDURE R6_InventarioCritico AS
BEGIN
    SET NOCOUNT ON;
    SELECT pr.IdProducto,pr.SKU,pr.Nombre Producto,i.StockActual,i.StockMinimo,
        i.StockMinimo-i.StockActual UnidadesFaltantes,
        CAST((i.StockMinimo-i.StockActual)*pr.CostoUnitario AS DECIMAL(16,2)) CostoEstimadoReposicion
    FROM Producto pr JOIN Inventario i ON pr.IdProducto=i.IdProducto
    GROUP BY pr.IdProducto,pr.SKU,pr.Nombre,pr.CostoUnitario,i.StockActual,i.StockMinimo
    HAVING i.StockActual<i.StockMinimo
    ORDER BY UnidadesFaltantes DESC,pr.IdProducto;
END;
GO

-- R7 - Rentabilidad
CREATE PROCEDURE R7_Rentabilidad
    @Nivel VARCHAR(10) = 'PRODUCTO'
AS
BEGIN
    SET NOCOUNT ON;

    IF @Nivel = 'PRODUCTO'
    BEGIN
        SELECT IdProducto AS Id, NombreProducto AS Elemento,
            SUM(IngresoNeto) AS IngresoNeto, SUM(CostoTotal) AS CostoHistorico,
            SUM(UtilidadBruta) AS UtilidadBruta
        FROM vw_DetalleVentas
        GROUP BY IdProducto, NombreProducto
        ORDER BY UtilidadBruta DESC, IdProducto;
    END
    ELSE IF @Nivel = 'CATEGORIA'
    BEGIN
        SELECT IdCategoria AS Id, Categoria AS Elemento,
            SUM(IngresoNeto) AS IngresoNeto, SUM(CostoTotal) AS CostoHistorico,
            SUM(UtilidadBruta) AS UtilidadBruta
        FROM vw_DetalleVentas
        GROUP BY IdCategoria, Categoria
        ORDER BY UtilidadBruta DESC, IdCategoria;
    END
    ELSE
        THROW 50001, 'Use PRODUCTO o CATEGORIA.', 1;
END;
GO

-- R8 - Clientes Sin Compras
CREATE PROCEDURE R8_ClientesSinCompras @FechaInicio DATE=NULL,@FechaFin DATE=NULL AS
BEGIN
    SET NOCOUNT ON;
    IF (@FechaInicio IS NULL AND @FechaFin IS NOT NULL) OR (@FechaInicio IS NOT NULL AND @FechaFin IS NULL)
                OR @FechaInicio>@FechaFin THROW 50001,N'Indique ambas fechas en orden correcto.',1;
    SELECT c.IdCliente,c.Nombre + N' ' + c.PrimerApellido + ISNULL(N' ' + c.SegundoApellido,N'') Cliente,
        c.CorreoElectronico,
        CASE WHEN @FechaInicio IS NULL THEN N'Nunca ha comprado' ELSE N'Sin compras en el periodo' END Motivo
    FROM Cliente c
    WHERE NOT EXISTS(SELECT 1 FROM Pedido p WHERE p.IdCliente=c.IdCliente
        AND p.IdEstadoPedido BETWEEN 2 AND 5
        AND (@FechaInicio IS NULL OR (p.FechaPedido>=@FechaInicio AND p.FechaPedido<DATEADD(DAY,1,@FechaFin))))
    ORDER BY c.IdCliente;
END;
GO

-- R9 - Comparacion Temporal
CREATE PROCEDURE R9_ComparacionTemporal @Anio INT AS
BEGIN
    SET NOCOUNT ON;
    IF @Anio IS NULL OR @Anio NOT BETWEEN 2000 AND 2100 THROW 50001,N'Anio fuera de rango.',1;
    ;WITH M AS (SELECT 1 Mes UNION ALL SELECT Mes+1 FROM M WHERE Mes<12),
    VM AS (
        SELECT m.Mes,CAST(ISNULL(SUM(d.Cantidad*d.PrecioUnitario-d.Descuento),0) AS DECIMAL(16,2)) Ventas
        FROM M m LEFT JOIN Pedido p ON MONTH(p.FechaPedido)=m.Mes
            AND p.FechaPedido>=DATEFROMPARTS(@Anio,1,1) AND p.FechaPedido<DATEFROMPARTS(@Anio+1,1,1)
            AND p.IdEstadoPedido BETWEEN 2 AND 5
        LEFT JOIN DetallePedido d ON p.IdPedido=d.IdPedido GROUP BY m.Mes
    ), C AS (SELECT Mes,Ventas,LAG(Ventas) OVER(ORDER BY Mes) VentasMesAnterior FROM VM)
    SELECT Mes,DATENAME(MONTH,DATEFROMPARTS(@Anio,Mes,1)) NombreMes,Ventas,VentasMesAnterior,
        CAST(Ventas-VentasMesAnterior AS DECIMAL(16,2)) VariacionAbsoluta,
        CAST((Ventas-VentasMesAnterior)*100.0/NULLIF(VentasMesAnterior,0) AS DECIMAL(10,2)) VariacionPorcentual
    FROM C ORDER BY Mes OPTION(MAXRECURSION 12);
END;
GO

-- R10 - Resumen Pedidos
CREATE PROCEDURE R10_ResumenPedidos
    @FechaInicio DATE=NULL,@FechaFin DATE=NULL,@IdEstadoPedido INT=NULL AS
BEGIN
    SET NOCOUNT ON;
    IF @FechaInicio IS NOT NULL AND @FechaFin IS NOT NULL AND @FechaInicio>@FechaFin
        THROW 50001,N'Fechas en orden incorrecto.',1;
    SELECT IdPedido,NombreCliente AS Cliente,FechaPedido,EstadoPedido AS Estado,
        CantidadProductos AS NumeroLineas,TotalPedido AS Total
    FROM vw_ResumenPedidos
    WHERE (@FechaInicio IS NULL OR FechaPedido>=@FechaInicio)
        AND (@FechaFin IS NULL OR FechaPedido<DATEADD(DAY,1,@FechaFin))
        AND (@IdEstadoPedido IS NULL OR IdEstadoPedido=@IdEstadoPedido)
    ORDER BY FechaPedido DESC,IdPedido DESC;
END;
GO

-- EXTRACCIONES ANALÍTICAS

-- A1 - Detalle Ventas Plano
CREATE PROCEDURE A1_DetalleVentasPlano
    @FechaInicio DATE,
    @FechaFin DATE
AS
BEGIN
    SET NOCOUNT ON;
    IF @FechaInicio IS NULL OR @FechaFin IS NULL OR @FechaInicio>@FechaFin
        THROW 50001,N'Indique un periodo valido.',1;

    SELECT IdDetallePedido,IdPedido,FechaPedido,IdCliente,
        SKU,IdCategoria,Categoria,IdMarca,Marca,Cantidad,
        PrecioUnitario AS PrecioHistorico,Descuento,
        CAST(IngresoNeto AS DECIMAL(16,2)) AS IngresoNeto
    FROM vw_DetalleVentas
    WHERE FechaPedido>=@FechaInicio
        AND FechaPedido<DATEADD(DAY,1,@FechaFin)
    ORDER BY FechaPedido,IdDetallePedido;
END;
GO

-- A2 - Serie Mensual Categoria
CREATE PROCEDURE A2_SerieMensualCategoria
    @Anio INT
AS
BEGIN
    SET NOCOUNT ON;

    ;WITH Meses AS (
        SELECT 1 AS Mes
        UNION ALL
        SELECT Mes + 1 FROM Meses WHERE Mes < 12
    )
    SELECT DATEFROMPARTS(@Anio, m.Mes, 1) AS InicioMes, c.IdCategoria,
        ISNULL(SUM(v.Cantidad), 0) AS Unidades,
        ISNULL(SUM(v.IngresoNeto), 0) AS IngresoNeto
    FROM Meses m CROSS JOIN Categoria c
    LEFT JOIN vw_DetalleVentas v ON c.IdCategoria = v.IdCategoria
        AND MONTH(v.FechaPedido) = m.Mes
        AND v.FechaPedido >= DATEFROMPARTS(@Anio, 1, 1)
        AND v.FechaPedido < DATEFROMPARTS(@Anio + 1, 1, 1)
    GROUP BY m.Mes, c.IdCategoria
    ORDER BY InicioMes, c.IdCategoria;
END;
GO

-- A3 - Perfil Clientes Corte
CREATE PROCEDURE A3_PerfilClientesCorte
    @FechaCorte DATE
AS
BEGIN
    SET NOCOUNT ON;
    IF @FechaCorte IS NULL THROW 50001,N'Fecha de corte requerida.',1;

    ;WITH CompraPedido AS
    (
        SELECT p.IdPedido,p.IdCliente,p.FechaPedido,
            SUM(d.Cantidad*d.PrecioUnitario-d.Descuento) MontoPedido
        FROM Pedido p JOIN DetallePedido d ON p.IdPedido=d.IdPedido
        CROSS APPLY (
            SELECT TOP (1) h.IdEstadoPedido
            FROM HistorialEstadoPedido h
            WHERE h.IdPedido=p.IdPedido
                AND h.FechaCambio<DATEADD(DAY,1,@FechaCorte)
            ORDER BY h.FechaCambio DESC,h.IdHistorialEstadoPedido DESC
        ) EstadoCorte
        WHERE EstadoCorte.IdEstadoPedido BETWEEN 2 AND 5
            AND p.FechaPedido<DATEADD(DAY,1,@FechaCorte)
        GROUP BY p.IdPedido,p.IdCliente,p.FechaPedido
    )
    SELECT c.IdCliente,@FechaCorte FechaCorte,
        DATEDIFF(DAY,CAST(MAX(cp.FechaPedido) AS DATE),@FechaCorte) DiasDesdeUltimaCompra,
        COUNT(cp.IdPedido) NumeroPedidos,
        CAST(ISNULL(SUM(cp.MontoPedido),0) AS DECIMAL(16,2)) MontoAcumulado
    FROM Cliente c LEFT JOIN CompraPedido cp ON c.IdCliente=cp.IdCliente
    WHERE c.FechaRegistro<DATEADD(DAY,1,@FechaCorte)
    GROUP BY c.IdCliente
    ORDER BY c.IdCliente;
END;
GO

-- A4 - Canasta Productos
CREATE PROCEDURE A4_CanastaProductos
    @FechaInicio DATE=NULL,
    @FechaFin DATE=NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF (@FechaInicio IS NULL AND @FechaFin IS NOT NULL)
        OR (@FechaInicio IS NOT NULL AND @FechaFin IS NULL)
        OR @FechaInicio>@FechaFin THROW 50001,N'Indique ambas fechas en orden correcto.',1;

    SELECT a.SKU AS SKU_A,b.SKU AS SKU_B,
        COUNT(DISTINCT p.IdPedido) AS PedidosConElPar
    FROM Pedido p
    JOIN DetallePedido da ON p.IdPedido=da.IdPedido
    JOIN Producto a ON da.IdProducto=a.IdProducto
    JOIN DetallePedido db ON p.IdPedido=db.IdPedido AND da.IdProducto<>db.IdProducto
    JOIN Producto b ON db.IdProducto=b.IdProducto AND a.SKU<b.SKU
    WHERE p.IdEstadoPedido BETWEEN 2 AND 5
        AND (@FechaInicio IS NULL OR
                        (p.FechaPedido>=@FechaInicio AND p.FechaPedido<DATEADD(DAY,1,@FechaFin)))
    GROUP BY a.SKU,b.SKU
    ORDER BY SKU_A,SKU_B;
END;
GO

-- A5 - Calidad Datos
CREATE PROCEDURE A5_CalidadDatos
AS
BEGIN
    SET NOCOUNT ON;


    ;WITH Totales AS
    (
        SELECT p.IdPedido,p.TotalPedido,p.CostoEnvio,
            ISNULL(SUM(d.Cantidad*d.PrecioUnitario-d.Descuento),0) NetoLineas
        FROM Pedido p LEFT JOIN DetallePedido d ON p.IdPedido=d.IdPedido
        GROUP BY p.IdPedido,p.TotalPedido,p.CostoEnvio
    ), Controles AS
    (
        SELECT 'SKU_DUPLICADO' Control,
            (SELECT COUNT(*) FROM Producto) Evaluados,
            (SELECT COUNT(*) FROM Producto pr WHERE EXISTS
                    (SELECT 1 FROM Producto x WHERE x.SKU=pr.SKU AND x.IdProducto<>pr.IdProducto)) Incidencias
        UNION ALL
        SELECT 'CATEGORIA_AUSENTE',(SELECT COUNT(*) FROM Producto),
            (SELECT COUNT(*) FROM Producto p WHERE NOT EXISTS (SELECT 1 FROM Categoria c WHERE c.IdCategoria=p.IdCategoria))
        UNION ALL
        SELECT 'TOTAL_PEDIDO_NO_CONCILIA',(SELECT COUNT(*) FROM Totales),
            (SELECT COUNT(*) FROM Totales WHERE ABS(TotalPedido-(NetoLineas+CostoEnvio))>0.01)
        UNION ALL
        SELECT 'STOCK_NEGATIVO',(SELECT COUNT(*) FROM Inventario),
            (SELECT COUNT(*) FROM Inventario WHERE StockActual<0)
    )
    SELECT Control,Evaluados RegistrosEvaluados,Incidencias RegistrosConIncidencia,
        CAST(Incidencias*100.0/NULLIF(Evaluados,0) AS DECIMAL(6,2)) PorcentajeIncidencia
    FROM Controles ORDER BY Control;
END;
GO


-- Verificación
SELECT COUNT(*) AS CantidadProcedimientos
FROM sys.procedures
WHERE is_ms_shipped = 0;