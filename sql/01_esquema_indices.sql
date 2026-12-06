-- Creación de la base de datos

CREATE DATABASE PapeleriaClick;
GO

USE PapeleriaClick;
GO

-- Creación de la tabla Cliente

CREATE TABLE Cliente (
    IdCliente INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(60) NOT NULL,
    PrimerApellido NVARCHAR(60) NOT NULL,
    SegundoApellido NVARCHAR(60) NULL,
    CorreoElectronico NVARCHAR(150) NOT NULL UNIQUE,
    Telefono VARCHAR(20) NULL,
    FechaRegistro DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    Activo BIT NOT NULL DEFAULT 1
);

-- Creación de la tabla Rol

CREATE TABLE Rol (
    IdRol INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(60) NOT NULL UNIQUE,
    Descripcion NVARCHAR(250) NOT NULL,
    Activo BIT NOT NULL DEFAULT 1
);

-- Creación de la tabla Usuario

CREATE TABLE Usuario (
    IdUsuario INT IDENTITY(1,1) PRIMARY KEY,
    IdRol INT NOT NULL,
    Nombre NVARCHAR(60) NOT NULL,
    PrimerApellido NVARCHAR(60) NOT NULL,
    SegundoApellido NVARCHAR(60) NULL,
    NombreUsuario NVARCHAR(128) NOT NULL UNIQUE,
    CorreoElectronico NVARCHAR(150) NOT NULL UNIQUE,
    FechaRegistro DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    Activo BIT NOT NULL DEFAULT 1,
    FOREIGN KEY (IdRol) REFERENCES Rol (IdRol)
);

-- Creación de la tabla Provincia

CREATE TABLE Provincia (
    IdProvincia INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(30) NOT NULL UNIQUE
);

-- Creación de la tabla Canton

CREATE TABLE Canton (
    IdCanton INT IDENTITY(1,1) PRIMARY KEY,
    IdProvincia INT NOT NULL,
    Nombre NVARCHAR(60) NOT NULL,
    FOREIGN KEY (IdProvincia) REFERENCES Provincia (IdProvincia),
    UNIQUE (IdProvincia, Nombre)
);

-- Creación de la tabla Distrito

CREATE TABLE Distrito (
    IdDistrito INT IDENTITY(1,1) PRIMARY KEY,
    IdCanton INT NOT NULL,
    Nombre NVARCHAR(60) NOT NULL,
    FOREIGN KEY (IdCanton) REFERENCES Canton (IdCanton),
    UNIQUE (IdCanton, Nombre)
);

-- Creación de la tabla DireccionCliente

CREATE TABLE DireccionCliente (
    IdDireccionCliente INT IDENTITY(1,1) PRIMARY KEY,
    IdCliente INT NOT NULL,
    IdDistrito INT NOT NULL,
    DireccionExacta NVARCHAR(300) NOT NULL,
    FechaRegistro DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    Activo BIT NOT NULL DEFAULT 1,
    FOREIGN KEY (IdCliente) REFERENCES Cliente (IdCliente),
    FOREIGN KEY (IdDistrito) REFERENCES Distrito (IdDistrito),
    UNIQUE (IdCliente, IdDireccionCliente)
);

-- Creación de la tabla Marca

CREATE TABLE Marca (
    IdMarca INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(100) NOT NULL UNIQUE,
    Descripcion NVARCHAR(250) NULL,
    FechaRegistro DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    Activo BIT NOT NULL DEFAULT 1
);

-- Creación de la tabla Categoria

CREATE TABLE Categoria (
    IdCategoria INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(100) NOT NULL UNIQUE,
    Descripcion NVARCHAR(250) NULL,
    FechaRegistro DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    Activo BIT NOT NULL DEFAULT 1
);

-- Creación de la tabla Producto

CREATE TABLE Producto (
    IdProducto INT IDENTITY(1,1) PRIMARY KEY,
    IdMarca INT NOT NULL,
    IdCategoria INT NOT NULL,
    SKU VARCHAR(30) NOT NULL UNIQUE,
    Nombre NVARCHAR(150) NOT NULL,
    Descripcion NVARCHAR(500) NULL,
    PrecioVenta DECIMAL(12,2) NOT NULL CHECK (PrecioVenta > 0),
    CostoUnitario DECIMAL(12,2) NOT NULL CHECK (CostoUnitario >= 0),
    FechaRegistro DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    Activo BIT NOT NULL DEFAULT 1,
    FOREIGN KEY (IdMarca) REFERENCES Marca (IdMarca),
    FOREIGN KEY (IdCategoria) REFERENCES Categoria (IdCategoria)
);

-- Creación de la tabla ImagenProducto

CREATE TABLE ImagenProducto (
    IdImagenProducto INT IDENTITY(1,1) PRIMARY KEY,
    IdProducto INT NOT NULL,
    URL NVARCHAR(500) NOT NULL,
    TextoAlternativo NVARCHAR(200) NULL,
    Orden INT NOT NULL DEFAULT 1 CHECK (Orden > 0),
    FechaRegistro DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    Activo BIT NOT NULL DEFAULT 1,
    FOREIGN KEY (IdProducto) REFERENCES Producto (IdProducto),
    UNIQUE (IdProducto, Orden)
);

-- Creación de la tabla Inventario

CREATE TABLE Inventario (
    IdProducto INT PRIMARY KEY,
    StockActual INT NOT NULL DEFAULT 0 CHECK (StockActual >= 0),
    StockMinimo INT NOT NULL DEFAULT 0 CHECK (StockMinimo >= 0),
    FechaActualizacion DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    FOREIGN KEY (IdProducto) REFERENCES Producto (IdProducto)
);

-- Creación de la tabla Promocion

CREATE TABLE Promocion (
    IdPromocion INT IDENTITY(1,1) PRIMARY KEY,
    IdProducto INT NOT NULL,
    Nombre NVARCHAR(100) NOT NULL,
    Descripcion NVARCHAR(250) NULL,
    PorcentajeDescuento DECIMAL(5,2) NOT NULL CHECK (PorcentajeDescuento > 0 AND PorcentajeDescuento <= 100),
    FechaInicio DATE NOT NULL,
    FechaFin DATE NOT NULL,
    FechaRegistro DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    Activo BIT NOT NULL DEFAULT 1,
    FOREIGN KEY (IdProducto) REFERENCES Producto (IdProducto),
    CHECK (FechaFin >= FechaInicio)
);

-- Creación de la tabla Carrito

CREATE TABLE Carrito (
    IdCliente INT PRIMARY KEY,
    FechaRegistro DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    FechaActualizacion DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    FOREIGN KEY (IdCliente) REFERENCES Cliente (IdCliente)
);

-- Creación de la tabla DetalleCarrito

CREATE TABLE DetalleCarrito (
    IdCliente INT NOT NULL,
    IdProducto INT NOT NULL,
    Cantidad INT NOT NULL DEFAULT 1 CHECK (Cantidad > 0),
    FechaRegistro DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    FechaActualizacion DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    PRIMARY KEY (IdCliente, IdProducto),
    FOREIGN KEY (IdCliente) REFERENCES Carrito (IdCliente),
    FOREIGN KEY (IdProducto) REFERENCES Producto (IdProducto)
);

-- Creación de la tabla EstadoPedido

CREATE TABLE EstadoPedido (
    IdEstadoPedido INT PRIMARY KEY,
    Nombre NVARCHAR(50) NOT NULL UNIQUE,
    Descripcion NVARCHAR(250) NOT NULL
);

-- Creación de la tabla Pedido

CREATE TABLE Pedido (
    IdPedido INT IDENTITY(1,1) PRIMARY KEY,
    IdCliente INT NOT NULL,
    IdDireccionCliente INT NOT NULL,
    IdEstadoPedido INT NOT NULL,
    IdDistritoEntrega INT NOT NULL,
    DireccionExactaEntrega NVARCHAR(300) NOT NULL,
    CostoEnvio DECIMAL(12,2) NOT NULL DEFAULT 1500 CHECK (CostoEnvio >= 0),
    TotalPedido DECIMAL(16,2) NOT NULL CHECK (TotalPedido >= 0),
    FechaPedido DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    FOREIGN KEY (IdCliente) REFERENCES Cliente (IdCliente),
    FOREIGN KEY (IdCliente, IdDireccionCliente) REFERENCES DireccionCliente (IdCliente, IdDireccionCliente),
    FOREIGN KEY (IdEstadoPedido) REFERENCES EstadoPedido (IdEstadoPedido),
    FOREIGN KEY (IdDistritoEntrega) REFERENCES Distrito (IdDistrito)
);

-- Creación de la tabla DetallePedido

CREATE TABLE DetallePedido (
    IdDetallePedido INT IDENTITY(1,1) PRIMARY KEY,
    IdPedido INT NOT NULL,
    IdProducto INT NOT NULL,
    Cantidad INT NOT NULL CHECK (Cantidad > 0),
    PrecioUnitario DECIMAL(12,2) NOT NULL CHECK (PrecioUnitario > 0),
    CostoUnitario DECIMAL(12,2) NOT NULL CHECK (CostoUnitario >= 0),
    Descuento DECIMAL(16,2) NOT NULL DEFAULT 0 CHECK (Descuento >= 0),
    FOREIGN KEY (IdPedido) REFERENCES Pedido (IdPedido),
    FOREIGN KEY (IdProducto) REFERENCES Producto (IdProducto),
    UNIQUE (IdPedido, IdProducto),
    CHECK (Descuento <= Cantidad * PrecioUnitario)
);

-- Creación de la tabla HistorialEstadoPedido

CREATE TABLE HistorialEstadoPedido (
    IdHistorialEstadoPedido INT IDENTITY(1,1) PRIMARY KEY,
    IdPedido INT NOT NULL,
    IdEstadoPedido INT NOT NULL,
    IdUsuario INT NOT NULL,
    FechaCambio DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    Observacion NVARCHAR(250) NULL,
    FOREIGN KEY (IdPedido) REFERENCES Pedido (IdPedido),
    FOREIGN KEY (IdEstadoPedido) REFERENCES EstadoPedido (IdEstadoPedido),
    FOREIGN KEY (IdUsuario) REFERENCES Usuario (IdUsuario)
);

-- Creación de la tabla MovimientoInventario

CREATE TABLE MovimientoInventario (
    IdMovimientoInventario INT IDENTITY(1,1) PRIMARY KEY,
    IdProducto INT NOT NULL,
    IdUsuario INT NOT NULL,
    IdPedido INT NULL,
    TipoMovimiento VARCHAR(10) NOT NULL CHECK (TipoMovimiento IN ('Entrada', 'Salida', 'Ajuste')),
    Cantidad INT NOT NULL CHECK (Cantidad <> 0),
    Motivo NVARCHAR(250) NOT NULL,
    FechaMovimiento DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    FOREIGN KEY (IdProducto) REFERENCES Producto (IdProducto),
    FOREIGN KEY (IdUsuario) REFERENCES Usuario (IdUsuario),
    FOREIGN KEY (IdPedido) REFERENCES Pedido (IdPedido),
    CHECK (
        (TipoMovimiento = 'Entrada' AND Cantidad > 0)
        OR (TipoMovimiento = 'Salida' AND Cantidad < 0)
        OR (TipoMovimiento = 'Ajuste' AND Cantidad <> 0)
    )
);

-- Creación de la tabla MetodoPago

CREATE TABLE MetodoPago (
    IdMetodoPago INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(60) NOT NULL UNIQUE,
    Descripcion NVARCHAR(250) NULL,
    FechaRegistro DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    Activo BIT NOT NULL DEFAULT 1
);

-- Creación de la tabla Pago

CREATE TABLE Pago (
    IdPedido INT PRIMARY KEY,
    IdMetodoPago INT NOT NULL,
    MontoPago DECIMAL(16,2) NOT NULL CHECK (MontoPago >= 0),
    FechaPago DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    Revertido BIT NOT NULL DEFAULT 0,
    FechaReversion DATETIME2(0) NULL,
    FOREIGN KEY (IdPedido) REFERENCES Pedido (IdPedido),
    FOREIGN KEY (IdMetodoPago) REFERENCES MetodoPago (IdMetodoPago),
    CHECK (
        (Revertido = 0 AND FechaReversion IS NULL)
        OR (Revertido = 1 AND FechaReversion IS NOT NULL)
    ),
    CHECK (FechaReversion IS NULL OR FechaReversion >= FechaPago)
);

-- Creación de la tabla Envio

CREATE TABLE Envio (
    IdPedido INT PRIMARY KEY,
    NumeroGuia VARCHAR(50) NOT NULL UNIQUE,
    Transportista NVARCHAR(100) NOT NULL,
    FechaEnvio DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    FOREIGN KEY (IdPedido) REFERENCES Pedido (IdPedido)
);

-- Creación de la tabla Resena

CREATE TABLE Resena (
    IdCliente INT NOT NULL,
    IdProducto INT NOT NULL,
    Calificacion TINYINT NOT NULL CHECK (Calificacion BETWEEN 1 AND 5),
    Comentario NVARCHAR(500) NULL,
    FechaRegistro DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    Activo BIT NOT NULL DEFAULT 1,
    PRIMARY KEY (IdCliente, IdProducto),
    FOREIGN KEY (IdCliente) REFERENCES Cliente (IdCliente),
    FOREIGN KEY (IdProducto) REFERENCES Producto (IdProducto)
);

-- Creación de la tabla AuditoriaProducto

CREATE TABLE AuditoriaProducto (
    IdAuditoriaProducto INT IDENTITY(1,1) PRIMARY KEY,
    IdProducto INT NOT NULL,
    PrecioVentaAnterior DECIMAL(12,2) NOT NULL,
    PrecioVentaNuevo DECIMAL(12,2) NOT NULL,
    CostoUnitarioAnterior DECIMAL(12,2) NOT NULL,
    CostoUnitarioNuevo DECIMAL(12,2) NOT NULL,
    FechaCambio DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    UsuarioSQL NVARCHAR(128) NOT NULL,
    FOREIGN KEY (IdProducto) REFERENCES Producto (IdProducto),
    CHECK (PrecioVentaAnterior <> PrecioVentaNuevo OR CostoUnitarioAnterior <> CostoUnitarioNuevo)
);

-- Verificación

-- Cantidad de tablas creadas
SELECT COUNT(*) AS CantidadTablas
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE';

-- Listado de tablas creadas
SELECT TABLE_NAME AS NombreTabla
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;



-- Índices

USE PapeleriaClick;
GO

CREATE NONCLUSTERED INDEX IX_Producto_Categoria_Activo
ON Producto (IdCategoria, Activo);

CREATE NONCLUSTERED INDEX IX_Pedido_Fecha
ON Pedido (FechaPedido);

CREATE NONCLUSTERED INDEX IX_Pedido_Cliente
ON Pedido (IdCliente);

CREATE NONCLUSTERED INDEX IX_DetallePedido_Producto
ON DetallePedido (IdProducto);
GO