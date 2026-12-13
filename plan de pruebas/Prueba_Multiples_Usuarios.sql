
BEGIN TRY
    DECLARE @PedidoS2 INT;
    EXEC dbo.RealizarCompra
        @IdCliente = 20,
        @IdDireccionCliente = 20,
        @IdMetodoPago = 1,
        @IdUsuario = 1,
        @IdPedido = @PedidoS2 OUTPUT;

    SELECT N'Sesión 2 ganó' AS Resultado, @PedidoS2 AS IdPedidoCreado;
END TRY
BEGIN CATCH
    SELECT N'Sesión 2 perdió' AS Resultado, ERROR_NUMBER() AS ErrorNum, ERROR_MESSAGE() AS MensajeError;
END CATCH;
GO