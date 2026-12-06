USE PapeleriaClick;
GO

/* Criterio comun: venta valida = IdEstadoPedido entre 1 y 5.
   Los filtros de fecha usan intervalo cerrado-abierto: >= inicio y < dia siguiente al fin. */

/* A1. Granularidad: una fila por linea vendida. Clave: IdDetallePedido. */
CREATE OR ALTER PROCEDURE A1_DetalleVentasPlano
 @FechaInicio DATE,
 @FechaFin DATE
AS
BEGIN
 SET NOCOUNT ON;
 IF @FechaInicio IS NULL OR @FechaFin IS NULL OR @FechaInicio>@FechaFin
  THROW 50001,N'Indique un periodo valido.',1;

 SELECT d.IdDetallePedido,d.IdPedido,p.FechaPedido,p.IdCliente,
  pr.SKU,ca.IdCategoria,ca.Nombre AS Categoria,ma.IdMarca,ma.Nombre AS Marca,
  d.Cantidad,d.PrecioUnitario AS PrecioHistorico,d.Descuento,
  CAST(d.Cantidad*d.PrecioUnitario-d.Descuento AS DECIMAL(16,2)) AS IngresoNeto
 FROM Pedido p
 JOIN DetallePedido d ON p.IdPedido=d.IdPedido
 JOIN Producto pr ON d.IdProducto=pr.IdProducto
 JOIN Categoria ca ON pr.IdCategoria=ca.IdCategoria
 JOIN Marca ma ON pr.IdMarca=ma.IdMarca
 WHERE p.IdEstadoPedido BETWEEN 1 AND 5
  AND p.FechaPedido>=@FechaInicio
  AND p.FechaPedido<DATEADD(DAY,1,@FechaFin)
 ORDER BY p.FechaPedido,d.IdDetallePedido;
END;
GO
-- EXEC A1_DetalleVentasPlano '2026-01-01','2026-12-31';

/* A2. Granularidad: una fila por combinacion mes-categoria. Clave: InicioMes+IdCategoria.
   Categoria no posee vigencia historica; se incluyen todas las categorias registradas. */
CREATE OR ALTER PROCEDURE A2_SerieMensualCategoria
 @Anio INT
AS
BEGIN
 SET NOCOUNT ON;
 IF @Anio NOT BETWEEN 2000 AND 2100 THROW 50001,N'Anio fuera de rango.',1;

 ;WITH Meses AS
 (SELECT 1 Mes UNION ALL SELECT Mes+1 FROM Meses WHERE Mes<12),
 Ventas AS
 (
  SELECT MONTH(p.FechaPedido) Mes,pr.IdCategoria,
   SUM(d.Cantidad) Unidades,
   SUM(d.Cantidad*d.PrecioUnitario-d.Descuento) IngresoNeto
  FROM Pedido p JOIN DetallePedido d ON p.IdPedido=d.IdPedido
  JOIN Producto pr ON d.IdProducto=pr.IdProducto
  WHERE p.IdEstadoPedido BETWEEN 1 AND 5
   AND p.FechaPedido>=DATEFROMPARTS(@Anio,1,1)
   AND p.FechaPedido<DATEFROMPARTS(@Anio+1,1,1)
  GROUP BY MONTH(p.FechaPedido),pr.IdCategoria
 )
 SELECT DATEFROMPARTS(@Anio,m.Mes,1) InicioMes,c.IdCategoria,
  CAST(ISNULL(v.Unidades,0) AS INT) Unidades,
  CAST(ISNULL(v.IngresoNeto,0) AS DECIMAL(16,2)) IngresoNeto
 FROM Meses m CROSS JOIN Categoria c
 LEFT JOIN Ventas v ON m.Mes=v.Mes AND c.IdCategoria=v.IdCategoria
 ORDER BY InicioMes,c.IdCategoria OPTION(MAXRECURSION 12);
END;
GO
-- EXEC A2_SerieMensualCategoria 2026;

/* A3. Granularidad: una fila por cliente registrado al corte. Clave: IdCliente. */
CREATE OR ALTER PROCEDURE A3_PerfilClientesCorte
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
  WHERE p.IdEstadoPedido BETWEEN 1 AND 5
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
-- EXEC A3_PerfilClientesCorte '2026-06-30';

/* A4. Granularidad: una fila por par no ordenado de SKU. Clave: SKU_A+SKU_B. */
CREATE OR ALTER PROCEDURE A4_CanastaProductos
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
 JOIN DetallePedido db ON p.IdPedido=db.IdPedido AND da.IdProducto<db.IdProducto
 JOIN Producto b ON db.IdProducto=b.IdProducto
 WHERE p.IdEstadoPedido BETWEEN 1 AND 5
  AND (@FechaInicio IS NULL OR
      (p.FechaPedido>=@FechaInicio AND p.FechaPedido<DATEADD(DAY,1,@FechaFin)))
 GROUP BY a.SKU,b.SKU
 ORDER BY SKU_A,SKU_B;
END;
GO
-- EXEC A4_CanastaProductos '2026-01-01','2026-12-31';

/* A5. Granularidad: una fila por control de calidad. Clave: Control.
   @ModoPrueba=1 demuestra incidencias aisladas sin modificar la base. */
CREATE OR ALTER PROCEDURE A5_CalidadDatos
 @ModoPrueba BIT=0
AS
BEGIN
 SET NOCOUNT ON;

 IF @ModoPrueba=1
 BEGIN
  DECLARE @Prueba TABLE(Control VARCHAR(50),Evaluados INT,Incidencias INT);
  INSERT @Prueba VALUES
   ('SKU_DUPLICADO',4,2),
   ('CATEGORIA_AUSENTE',4,1),
   ('TOTAL_PEDIDO_NO_CONCILIA',3,1),
   ('STOCK_NEGATIVO',4,1);
  SELECT Control,Evaluados AS RegistrosEvaluados,Incidencias AS RegistrosConIncidencia,
   CAST(Incidencias*100.0/NULLIF(Evaluados,0) AS DECIMAL(6,2)) PorcentajeIncidencia
  FROM @Prueba ORDER BY Control;
  RETURN;
 END;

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
   (SELECT COUNT(*) FROM Producto WHERE IdCategoria IS NULL)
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
-- EXEC A5_CalidadDatos 0; -- Base real
-- EXEC A5_CalidadDatos 1; -- Demostracion aislada

/* COMPROBACIONES */
-- A1: clave sin repeticiones y conciliacion con R4.
-- SELECT IdDetallePedido,COUNT(*) Repeticiones FROM (...consulta A1...) x
-- GROUP BY IdDetallePedido HAVING COUNT(*)>1;  Esperado: 0 filas.
-- La suma de IngresoNeto de A1 debe igualar la suma de Ventas de R4 para el mismo anio.

-- A2: SELECT COUNT(*) AS Filas FROM Categoria; multiplicar por 12.
-- Con 10 categorias, EXEC A2... debe devolver 120 filas.

-- A3: ejecutar con el mismo corte antes y despues de crear una compra posterior.
-- Esperado: resultados identicos, porque FechaPedido posterior queda excluida.

-- A4: un pedido con SKU-1, SKU-2 y SKU-3 produce exactamente:
-- (SKU-1,SKU-2), (SKU-1,SKU-3), (SKU-2,SKU-3). Cantidad de unidades no agrega pares.

-- A5: EXEC A5_CalidadDatos 1 devuelve incidencias >0 sin alterar restricciones ni tablas reales.
