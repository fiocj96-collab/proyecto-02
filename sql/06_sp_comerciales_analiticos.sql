USE PapeleriaClick;
GO
/* Ventas validas: estados 1-5. Se excluye Cancelado (6).
   Ingreso de linea = Cantidad * PrecioUnitario - Descuento. No incluye envio. */

-- R1: Top 5 clientes. Desempate: pedidos DESC e IdCliente ASC.
CREATE OR ALTER PROCEDURE R1_Top5Clientes AS
BEGIN
 SET NOCOUNT ON;
 SELECT TOP (5) c.IdCliente,
  CONCAT(c.Nombre,N' ',c.PrimerApellido,ISNULL(N' '+c.SegundoApellido,N'')) Cliente,
  CAST(SUM(d.Cantidad*d.PrecioUnitario-d.Descuento) AS DECIMAL(16,2)) MontoComprado,
  COUNT(DISTINCT p.IdPedido) CantidadPedidos,
  COUNT(DISTINCT d.IdProducto) ProductosDistintos
 FROM Cliente c JOIN Pedido p ON c.IdCliente=p.IdCliente
 JOIN DetallePedido d ON p.IdPedido=d.IdPedido
 WHERE p.IdEstadoPedido BETWEEN 1 AND 5
 GROUP BY c.IdCliente,c.Nombre,c.PrimerApellido,c.SegundoApellido
 ORDER BY MontoComprado DESC,CantidadPedidos DESC,c.IdCliente ASC;
END;
GO
-- EXEC R1_Top5Clientes;
-- Esperado: hasta 5 clientes, ordenados por monto comprado.

-- R2: Matriz cliente por categoria mediante PIVOT dinamico.
CREATE OR ALTER PROCEDURE R2_MatrizClienteCategoria AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @cols NVARCHAR(MAX),@cols0 NVARCHAR(MAX),@sql NVARCHAR(MAX);
 SELECT @cols=STRING_AGG(QUOTENAME(Nombre),N',') FROM Categoria;
 SELECT @cols0=STRING_AGG(N'ISNULL('+QUOTENAME(Nombre)+N',0) AS '+QUOTENAME(Nombre),N',') FROM Categoria;
 IF @cols IS NULL BEGIN SELECT N'No existen categorias.' Mensaje; RETURN; END;
 SET @sql=N'
 SELECT IdCliente,Cliente,'+@cols0+N'
 FROM (
  SELECT c.IdCliente,
   CONCAT(c.Nombre,N'' '',c.PrimerApellido,ISNULL(N'' ''+c.SegundoApellido,N'''')) Cliente,
   ca.Nombre Categoria,
   CAST(d.Cantidad*d.PrecioUnitario-d.Descuento AS DECIMAL(16,2)) Monto
  FROM Cliente c CROSS JOIN Categoria ca
  LEFT JOIN (Pedido p JOIN DetallePedido d ON p.IdPedido=d.IdPedido
             JOIN Producto pr ON d.IdProducto=pr.IdProducto)
   ON c.IdCliente=p.IdCliente AND ca.IdCategoria=pr.IdCategoria
   AND p.IdEstadoPedido BETWEEN 1 AND 5
 ) f PIVOT(SUM(Monto) FOR Categoria IN ('+@cols+N')) pv
 ORDER BY IdCliente;';
 EXEC sys.sp_executesql @sql;
END;
GO
-- EXEC R2_MatrizClienteCategoria;
-- Esperado: una fila por cliente y una columna monetaria por categoria.

-- R3: 12 meses por marca, incluidos meses con cero.
CREATE OR ALTER PROCEDURE R3_VentasMensualesMarca @Anio INT AS
BEGIN
 SET NOCOUNT ON;
 IF @Anio NOT BETWEEN 2000 AND 2100 THROW 50001,N'Anio fuera de rango.',1;
 ;WITH Meses AS (SELECT 1 Mes UNION ALL SELECT Mes+1 FROM Meses WHERE Mes<12),
 V AS (
  SELECT pr.IdMarca,MONTH(p.FechaPedido) Mes,
   SUM(d.Cantidad*d.PrecioUnitario-d.Descuento) Ventas
  FROM Pedido p JOIN DetallePedido d ON p.IdPedido=d.IdPedido
  JOIN Producto pr ON d.IdProducto=pr.IdProducto
  WHERE p.IdEstadoPedido BETWEEN 1 AND 5
   AND p.FechaPedido>=DATEFROMPARTS(@Anio,1,1)
   AND p.FechaPedido<DATEFROMPARTS(@Anio+1,1,1)
  GROUP BY pr.IdMarca,MONTH(p.FechaPedido)
 )
 SELECT ma.IdMarca,ma.Nombre Marca,m.Mes,
  DATENAME(MONTH,DATEFROMPARTS(@Anio,m.Mes,1)) NombreMes,
  CAST(ISNULL(v.Ventas,0) AS DECIMAL(16,2)) Ventas
 FROM Marca ma CROSS JOIN Meses m
 LEFT JOIN V v ON ma.IdMarca=v.IdMarca AND m.Mes=v.Mes
 ORDER BY ma.Nombre,m.Mes OPTION(MAXRECURSION 12);
END;
GO
-- EXEC R3_VentasMensualesMarca @Anio=2026;
-- Esperado: 12 filas por marca; meses sin ventas muestran 0.

-- R4: Evolucion mensual lista para graficar.
CREATE OR ALTER PROCEDURE R4_EvolucionMensual @Anio INT AS
BEGIN
 SET NOCOUNT ON;
 ;WITH M AS (SELECT 1 Mes UNION ALL SELECT Mes+1 FROM M WHERE Mes<12),
 PP AS (
  SELECT p.IdPedido,MONTH(p.FechaPedido) Mes,
   SUM(d.Cantidad*d.PrecioUnitario-d.Descuento) VentaPedido
  FROM Pedido p JOIN DetallePedido d ON p.IdPedido=d.IdPedido
  WHERE p.IdEstadoPedido BETWEEN 1 AND 5
   AND p.FechaPedido>=DATEFROMPARTS(@Anio,1,1)
   AND p.FechaPedido<DATEFROMPARTS(@Anio+1,1,1)
  GROUP BY p.IdPedido,MONTH(p.FechaPedido)
 )
 SELECT m.Mes,DATENAME(MONTH,DATEFROMPARTS(@Anio,m.Mes,1)) NombreMes,
  CAST(ISNULL(SUM(pp.VentaPedido),0) AS DECIMAL(16,2)) Ventas,
  COUNT(pp.IdPedido) Pedidos,
  CAST(AVG(CAST(pp.VentaPedido AS DECIMAL(16,2))) AS DECIMAL(16,2)) TicketPromedio
 FROM M m LEFT JOIN PP pp ON m.Mes=pp.Mes
 GROUP BY m.Mes ORDER BY m.Mes OPTION(MAXRECURSION 12);
END;
GO
-- EXEC R4_EvolucionMensual @Anio=2026;
-- Esperado: 12 filas; sin pedidos, Ventas=0, Pedidos=0 y TicketPromedio=NULL.

-- R5: dos resultados top 10. Desempate por el otro indicador e IdProducto.
CREATE OR ALTER PROCEDURE R5_ProductosMasVendidos AS
BEGIN
 SET NOCOUNT ON;
 ;WITH V AS (
  SELECT pr.IdProducto,pr.SKU,pr.Nombre Producto,ma.Nombre Marca,ca.Nombre Categoria,
   SUM(d.Cantidad) Unidades,
   CAST(SUM(d.Cantidad*d.PrecioUnitario-d.Descuento) AS DECIMAL(16,2)) Ingresos
  FROM Pedido p JOIN DetallePedido d ON p.IdPedido=d.IdPedido
  JOIN Producto pr ON d.IdProducto=pr.IdProducto JOIN Marca ma ON pr.IdMarca=ma.IdMarca
  JOIN Categoria ca ON pr.IdCategoria=ca.IdCategoria
  WHERE p.IdEstadoPedido BETWEEN 1 AND 5
  GROUP BY pr.IdProducto,pr.SKU,pr.Nombre,ma.Nombre,ca.Nombre
 )
 SELECT TOP(10) * FROM V ORDER BY Unidades DESC,Ingresos DESC,IdProducto;
 ;WITH V AS (
  SELECT pr.IdProducto,pr.SKU,pr.Nombre Producto,ma.Nombre Marca,ca.Nombre Categoria,
   SUM(d.Cantidad) Unidades,
   CAST(SUM(d.Cantidad*d.PrecioUnitario-d.Descuento) AS DECIMAL(16,2)) Ingresos
  FROM Pedido p JOIN DetallePedido d ON p.IdPedido=d.IdPedido
  JOIN Producto pr ON d.IdProducto=pr.IdProducto JOIN Marca ma ON pr.IdMarca=ma.IdMarca
  JOIN Categoria ca ON pr.IdCategoria=ca.IdCategoria
  WHERE p.IdEstadoPedido BETWEEN 1 AND 5
  GROUP BY pr.IdProducto,pr.SKU,pr.Nombre,ma.Nombre,ca.Nombre
 )
 SELECT TOP(10) * FROM V ORDER BY Ingresos DESC,Unidades DESC,IdProducto;
END;
GO
-- EXEC R5_ProductosMasVendidos;
-- Esperado: primer conjunto por unidades; segundo por ingresos.

-- R6: Inventario critico. HAVING se usa como evidencia solicitada.
CREATE OR ALTER PROCEDURE R6_InventarioCritico AS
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
-- EXEC R6_InventarioCritico;
-- Esperado: solo productos bajo minimo y costo para completar el minimo.

-- R7: Rentabilidad por PRODUCTO o CATEGORIA con costo historico.
CREATE OR ALTER PROCEDURE R7_Rentabilidad @Nivel VARCHAR(10)='PRODUCTO' AS
BEGIN
 SET NOCOUNT ON;
 IF UPPER(@Nivel)='PRODUCTO'
  SELECT pr.IdProducto Id,pr.Nombre Elemento,
   CAST(SUM(d.Cantidad*d.PrecioUnitario-d.Descuento) AS DECIMAL(16,2)) IngresoNeto,
   CAST(SUM(d.Cantidad*d.CostoUnitario) AS DECIMAL(16,2)) CostoHistorico,
   CAST(SUM(d.Cantidad*d.PrecioUnitario-d.Descuento-d.Cantidad*d.CostoUnitario) AS DECIMAL(16,2)) UtilidadBruta
  FROM Pedido p JOIN DetallePedido d ON p.IdPedido=d.IdPedido JOIN Producto pr ON d.IdProducto=pr.IdProducto
  WHERE p.IdEstadoPedido BETWEEN 1 AND 5 GROUP BY pr.IdProducto,pr.Nombre ORDER BY UtilidadBruta DESC,pr.IdProducto;
 ELSE IF UPPER(@Nivel)='CATEGORIA'
  SELECT ca.IdCategoria Id,ca.Nombre Elemento,
   CAST(SUM(d.Cantidad*d.PrecioUnitario-d.Descuento) AS DECIMAL(16,2)) IngresoNeto,
   CAST(SUM(d.Cantidad*d.CostoUnitario) AS DECIMAL(16,2)) CostoHistorico,
   CAST(SUM(d.Cantidad*d.PrecioUnitario-d.Descuento-d.Cantidad*d.CostoUnitario) AS DECIMAL(16,2)) UtilidadBruta
  FROM Pedido p JOIN DetallePedido d ON p.IdPedido=d.IdPedido JOIN Producto pr ON d.IdProducto=pr.IdProducto
  JOIN Categoria ca ON pr.IdCategoria=ca.IdCategoria
  WHERE p.IdEstadoPedido BETWEEN 1 AND 5 GROUP BY ca.IdCategoria,ca.Nombre ORDER BY UtilidadBruta DESC,ca.IdCategoria;
 ELSE THROW 50001,N'Use PRODUCTO o CATEGORIA.',1;
END;
GO
-- EXEC R7_Rentabilidad @Nivel='PRODUCTO';
-- EXEC R7_Rentabilidad @Nivel='CATEGORIA';
-- Esperado: ingreso, costo historico y utilidad del nivel seleccionado.

-- R8: sin fechas=nunca compraron; con fechas=sin compra en el periodo.
CREATE OR ALTER PROCEDURE R8_ClientesSinCompras @FechaInicio DATE=NULL,@FechaFin DATE=NULL AS
BEGIN
 SET NOCOUNT ON;
 IF (@FechaInicio IS NULL AND @FechaFin IS NOT NULL) OR (@FechaInicio IS NOT NULL AND @FechaFin IS NULL)
    OR @FechaInicio>@FechaFin THROW 50001,N'Indique ambas fechas en orden correcto.',1;
 SELECT c.IdCliente,CONCAT(c.Nombre,N' ',c.PrimerApellido,ISNULL(N' '+c.SegundoApellido,N'')) Cliente,
  c.CorreoElectronico,
  CASE WHEN @FechaInicio IS NULL THEN N'Nunca ha comprado' ELSE N'Sin compras en el periodo' END Motivo
 FROM Cliente c
 WHERE NOT EXISTS(SELECT 1 FROM Pedido p WHERE p.IdCliente=c.IdCliente
  AND p.IdEstadoPedido BETWEEN 1 AND 5
  AND (@FechaInicio IS NULL OR (p.FechaPedido>=@FechaInicio AND p.FechaPedido<DATEADD(DAY,1,@FechaFin))))
 ORDER BY c.IdCliente;
END;
GO
-- EXEC R8_ClientesSinCompras;
-- EXEC R8_ClientesSinCompras '2026-01-01','2026-12-31';
-- Esperado: clientes sin compra valida segun el modo elegido.

-- R9: comparacion con mes calendario anterior mediante LAG.
CREATE OR ALTER PROCEDURE R9_ComparacionTemporal @Anio INT AS
BEGIN
 SET NOCOUNT ON;
 ;WITH M AS (SELECT 1 Mes UNION ALL SELECT Mes+1 FROM M WHERE Mes<12),
 VM AS (
  SELECT m.Mes,CAST(ISNULL(SUM(d.Cantidad*d.PrecioUnitario-d.Descuento),0) AS DECIMAL(16,2)) Ventas
  FROM M m LEFT JOIN Pedido p ON MONTH(p.FechaPedido)=m.Mes
   AND p.FechaPedido>=DATEFROMPARTS(@Anio,1,1) AND p.FechaPedido<DATEFROMPARTS(@Anio+1,1,1)
   AND p.IdEstadoPedido BETWEEN 1 AND 5
  LEFT JOIN DetallePedido d ON p.IdPedido=d.IdPedido GROUP BY m.Mes
 ), C AS (SELECT Mes,Ventas,LAG(Ventas) OVER(ORDER BY Mes) VentasMesAnterior FROM VM)
 SELECT Mes,DATENAME(MONTH,DATEFROMPARTS(@Anio,Mes,1)) NombreMes,Ventas,VentasMesAnterior,
  CAST(Ventas-VentasMesAnterior AS DECIMAL(16,2)) VariacionAbsoluta,
  CAST((Ventas-VentasMesAnterior)*100.0/NULLIF(VentasMesAnterior,0) AS DECIMAL(10,2)) VariacionPorcentual
 FROM C ORDER BY Mes OPTION(MAXRECURSION 12);
END;
GO
-- EXEC R9_ComparacionTemporal @Anio=2026;
-- Esperado: porcentaje NULL en enero o cuando la venta anterior sea cero.

-- R10: una fila por pedido; permite cancelados y filtros opcionales.
CREATE OR ALTER PROCEDURE R10_ResumenPedidos
 @FechaInicio DATE=NULL,@FechaFin DATE=NULL,@IdEstadoPedido INT=NULL AS
BEGIN
 SET NOCOUNT ON;
 IF @FechaInicio IS NOT NULL AND @FechaFin IS NOT NULL AND @FechaInicio>@FechaFin
  THROW 50001,N'Fechas en orden incorrecto.',1;
 SELECT p.IdPedido,CONCAT(c.Nombre,N' ',c.PrimerApellido,ISNULL(N' '+c.SegundoApellido,N'')) Cliente,
  p.FechaPedido,e.Nombre Estado,COUNT(d.IdDetallePedido) NumeroLineas,p.TotalPedido Total
 FROM Pedido p JOIN Cliente c ON p.IdCliente=c.IdCliente
 JOIN EstadoPedido e ON p.IdEstadoPedido=e.IdEstadoPedido
 LEFT JOIN DetallePedido d ON p.IdPedido=d.IdPedido
 WHERE (@FechaInicio IS NULL OR p.FechaPedido>=@FechaInicio)
  AND (@FechaFin IS NULL OR p.FechaPedido<DATEADD(DAY,1,@FechaFin))
  AND (@IdEstadoPedido IS NULL OR p.IdEstadoPedido=@IdEstadoPedido)
 GROUP BY p.IdPedido,c.Nombre,c.PrimerApellido,c.SegundoApellido,p.FechaPedido,e.Nombre,p.TotalPedido
 ORDER BY p.FechaPedido DESC,p.IdPedido DESC;
END;
GO
-- EXEC R10_ResumenPedidos;
-- EXEC R10_ResumenPedidos '2026-01-01','2026-12-31',6;
-- Esperado: una fila por pedido; el segundo ejemplo muestra cancelados del periodo.

/* EVIDENCIA:
 HAVING: R6. Subconsulta: R2. NOT EXISTS: R8. Ventana LAG: R9.
 Agrupacion de varias tablas: R1, R3, R5, R7, R10. Matriz PIVOT: R2.
 Pedidos distintos al unir encabezado y detalle: R1 usa COUNT(DISTINCT p.IdPedido). */
