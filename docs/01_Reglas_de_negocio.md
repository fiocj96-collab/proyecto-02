# Reglas de negocio — PapeleriaClick

## Reglas generales de negocio

| ID | Aspecto | Regla de negocio |
| --- | --- | --- |
| RN01 | Canal comercial | El negocio opera como un comercio electrónico de artículos escolares y de oficina. |
| RN02 | Moneda | Todas las operaciones monetarias se realizan en colones costarricenses (CRC). |
| RN03 | Inventario | Se administra el inventario de una única bodega. |
| RN04 | Envíos | Se aplica una tarifa fija de ₡1.500 por pedido. |
| RN05 | Pagos | Se registra un único pago simulado por pedido. |
| RN06 | Promociones | Los descuentos son porcentuales y no acumulables. Se aplica el mayor descuento vigente. |
| RN07 | Carritos | Cada cliente puede tener un único carrito de compras persistente. |
| RN08 | Reseñas | Cada cliente puede realizar una única reseña por producto adquirido y entregado. |
| RN09 | Eliminación | Se utiliza la desactivación lógica de registros cuando es necesario preservar el historial. |
| RN10 | Devoluciones | No se contemplan devoluciones posteriores a la entrega del pedido. |

## Módulo 01 — Usuarios y accesos

| ID | Aspecto | Regla de negocio |
| --- | --- | --- |
| RN01.01 | Clientes | Cada cliente debe contar con un identificador único. |
| RN01.02 | Correo electrónico | No pueden existir dos clientes registrados con el mismo correo electrónico. |
| RN01.03 | Direcciones | Un cliente puede registrar ninguna, una o varias direcciones de entrega. |
| RN01.04 | Pertenencia | Cada dirección debe pertenecer a un único cliente. |
| RN01.05 | Usuarios | Los clientes y los usuarios administrativos se gestionan de manera independiente. |
| RN01.06 | Roles | Cada usuario administrativo debe tener un único rol asignado. |
| RN01.07 | Trazabilidad | Las operaciones que requieran un responsable deben asociarse a un usuario administrativo. |
| RN01.08 | Desactivación | Los clientes, usuarios y direcciones pueden desactivarse sin eliminar su información histórica. |

## Módulo 02 — Catálogo de productos

| ID | Aspecto | Regla de negocio |
| --- | --- | --- |
| RN02.01 | Identificación | Cada producto debe contar con un identificador único. |
| RN02.02 | SKU | Cada producto debe contar con un SKU único. |
| RN02.03 | Marca | Cada producto debe estar asociado a una única marca. |
| RN02.04 | Categoría | Cada producto debe estar asociado a una única categoría. |
| RN02.05 | Precio | El precio de venta de un producto debe ser mayor que cero. |
| RN02.06 | Costo | El costo unitario de un producto no puede ser negativo. |
| RN02.07 | Imágenes | Un producto puede tener ninguna, una o varias imágenes asociadas. |
| RN02.08 | Pertenencia | Cada imagen debe pertenecer a un único producto. |
| RN02.09 | Disponibilidad comercial | Únicamente los productos activos pueden incorporarse a nuevas compras. |
| RN02.10 | Histórico | Las modificaciones de precio y costo no deben alterar los valores registrados en pedidos anteriores. |
| RN02.11 | Desactivación | Los productos, marcas y categorías pueden desactivarse sin eliminar su información histórica. |
| RN02.12 | Unicidad | No pueden existir marcas ni categorías con nombres duplicados dentro de sus respectivos catálogos. |

## Módulo 03 — Inventario

| ID | Aspecto | Regla de negocio |
| --- | --- | --- |
| RN03.01 | Inventario | Cada producto debe contar con un único registro de inventario. |
| RN03.02 | Existencias | Las existencias de un producto no pueden ser negativas. |
| RN03.03 | Stock mínimo | Cada producto debe contar con un nivel mínimo de existencias, mayor o igual a cero. |
| RN03.04 | Movimientos | Toda modificación de las existencias debe generar un movimiento de inventario. |
| RN03.05 | Tipos de movimiento | Se contemplan entradas, salidas y ajustes de inventario. |
| RN03.06 | Trazabilidad | Cada movimiento debe registrar la cantidad, el motivo, la fecha y el usuario responsable. |
| RN03.07 | Disponibilidad | No se puede confirmar un pedido si las existencias son insuficientes para cubrir las cantidades solicitadas. |
| RN03.08 | Compra | La confirmación de una compra debe generar la salida correspondiente de inventario. |
| RN03.09 | Cancelación | La cancelación de un pedido que haya descontado existencias debe generar su reintegro una única vez. |
| RN03.10 | Stock crítico | Un producto se considera en estado crítico cuando sus existencias son inferiores al stock mínimo establecido. |
| RN03.11 | Histórico | Los movimientos de inventario no deben modificarse ni eliminarse mediante las operaciones ordinarias. |
| RN03.12 | Concurrencia | Las operaciones concurrentes de compra no deben permitir la venta de unidades por encima de las existencias disponibles. |

## Módulo 04 — Promociones

| ID | Aspecto | Regla de negocio |
| --- | --- | --- |
| RN04.01 | Identificación | Cada promoción debe contar con un identificador único. |
| RN04.02 | Aplicabilidad | Cada promoción debe estar asociada a un único producto. |
| RN04.03 | Multiplicidad | Un producto puede tener múltiples promociones asociadas. |
| RN04.04 | Descuento | Los descuentos se expresan como porcentajes mayores que cero y menores o iguales al 100%. |
| RN04.05 | Período | Toda promoción debe contar con una fecha de inicio y una fecha de finalización. |
| RN04.06 | Integridad temporal | La fecha de finalización debe ser mayor o igual a la fecha de inicio. |
| RN04.07 | Vigencia | Una promoción es aplicable cuando está activa y la fecha de compra se encuentra dentro de su período de vigencia, incluyendo ambas fechas límite. |
| RN04.08 | Acumulación | Los descuentos de múltiples promociones no son acumulables. |
| RN04.09 | Priorización | Cuando coinciden varias promociones vigentes para un producto, se aplica el mayor porcentaje de descuento. |
| RN04.10 | Histórico | Las modificaciones de las promociones no deben alterar los descuentos aplicados a pedidos anteriores. |
| RN04.11 | Desactivación | Las promociones pueden desactivarse antes de finalizar su período de vigencia. |

## Módulo 05 — Carrito de compras

| ID | Aspecto | Regla de negocio |
| --- | --- | --- |
| RN05.01 | Carrito | Cada cliente puede tener un único carrito de compras persistente. |
| RN05.02 | Pertenencia | Cada carrito debe pertenecer a un único cliente. |
| RN05.03 | Contenido | Un carrito puede estar vacío o contener múltiples productos. |
| RN05.04 | Unicidad | Un mismo producto no puede aparecer en múltiples líneas del mismo carrito. |
| RN05.05 | Cantidad | La cantidad de unidades de cada producto debe ser un número entero mayor que cero. |
| RN05.06 | Disponibilidad comercial | Únicamente pueden agregarse productos activos al carrito. |
| RN05.07 | Modificación | El cliente puede agregar productos, modificar cantidades y retirar productos del carrito. |
| RN05.08 | Persistencia | El contenido del carrito debe conservarse hasta que el cliente lo modifique o formalice una compra exitosa. |
| RN05.09 | Precios | Los precios de los productos se determinan según los valores vigentes al momento de la consulta o compra. |
| RN05.10 | Descuentos | Se aplica el mayor descuento vigente para cada producto. |
| RN05.11 | Inventario | Agregar productos al carrito no implica reservar ni descontar existencias. |
| RN05.12 | Confirmación | La disponibilidad, los precios y los descuentos deben validarse nuevamente al formalizar la compra. |
| RN05.13 | Vaciado | El contenido del carrito debe eliminarse únicamente después de formalizar exitosamente la compra o por solicitud del cliente. |

## Módulo 06 — Pedidos

| ID | Aspecto | Regla de negocio |
| --- | --- | --- |
| RN06.01 | Identificación | Cada pedido debe contar con un identificador único. |
| RN06.02 | Pertenencia | Cada pedido debe estar asociado a un único cliente. |
| RN06.03 | Dirección | Cada pedido debe estar asociado a una dirección perteneciente al cliente que realiza la compra. |
| RN06.04 | Contenido | Cada pedido debe contener al menos un producto. |
| RN06.05 | Unicidad | Un mismo producto no puede aparecer en múltiples líneas del mismo pedido. |
| RN06.06 | Cantidad | La cantidad de unidades de cada producto debe ser un número entero positivo. |
| RN06.07 | Histórico comercial | Cada línea debe conservar el precio de venta, costo unitario y descuento monetario aplicados al momento de la compra. |
| RN06.08 | Histórico logístico | Cada pedido debe conservar la dirección de entrega utilizada al momento de la compra. |
| RN06.09 | Descuentos | El descuento aplicado a una línea no puede superar su importe bruto. |
| RN06.10 | Importe | El importe total del pedido corresponde a la suma de los importes netos de sus líneas más el costo de envío. |
| RN06.11 | Inventario | La confirmación del pedido requiere existencias suficientes para todos los productos solicitados. |
| RN06.12 | Atomicidad | La formalización de la compra debe ejecutarse como una única transacción. |
| RN06.13 | Estado inicial | Todo pedido debe iniciar en estado Pendiente. |
| RN06.14 | Transiciones | Los cambios de estado deben respetar las transiciones autorizadas. |
| RN06.15 | Trazabilidad | Cada cambio de estado debe registrar la fecha, el estado y el usuario responsable. |
| RN06.16 | Cancelación | Un pedido únicamente puede cancelarse antes de ser enviado. |
| RN06.17 | Reintegración | La cancelación debe reintegrar las existencias previamente descontadas, una única vez. |
| RN06.18 | Histórico | Los pedidos, sus detalles y su historial de estados no pueden eliminarse físicamente mediante operaciones ordinarias. |
| RN06.19 | Ventas | Únicamente se consideran ventas los pedidos confirmados, en preparación, enviados o entregados. |

## Módulo 07 — Pagos

| ID | Aspecto | Regla de negocio |
| --- | --- | --- |
| RN07.01 | Identificación | Cada método de pago debe contar con un identificador único. |
| RN07.02 | Unicidad | Los nombres de los métodos de pago deben ser únicos. |
| RN07.03 | Disponibilidad | Únicamente pueden utilizarse métodos de pago activos para nuevas compras. |
| RN07.04 | Simulación | Todos los pagos registrados corresponden a operaciones simuladas. |
| RN07.05 | Pertenencia | Cada pago debe estar asociado a un único pedido. |
| RN07.06 | Multiplicidad | Cada pedido puede tener como máximo un pago registrado. |
| RN07.07 | Método | Cada pago debe realizarse mediante un único método de pago. |
| RN07.08 | Importe | El importe del pago debe coincidir con el importe total del pedido. |
| RN07.09 | Confirmación | Un pedido no puede confirmarse sin un pago simulado exitoso. |
| RN07.10 | Atomicidad | El registro del pago debe formar parte de la transacción de formalización de la compra. |
| RN07.11 | Reversión | La cancelación de un pedido con pago registrado debe generar la reversión simulada del pago. |
| RN07.12 | Unicidad de reversión | Un pago únicamente puede revertirse una vez. |
| RN07.13 | Histórico | Los pagos registrados deben conservarse, incluso cuando el pedido sea cancelado. |
| RN07.14 | Desactivación | Los métodos de pago pueden desactivarse sin afectar los registros históricos. |

## Módulo 08 — Logística

| ID | Aspecto | Regla de negocio |
| --- | --- | --- |
| RN08.01 | Pertenencia | Cada envío corresponde a un único pedido. |
| RN08.02 | Multiplicidad | Cada pedido puede tener como máximo un envío. |
| RN08.03 | Despacho | El envío se registra cuando el pedido pasa al estado Enviado. |
| RN08.04 | Identificación | Cada envío debe contar con un número de guía único. |
| RN08.05 | Destino | Se utiliza la dirección histórica almacenada en el pedido. |
| RN08.06 | Tarifa | Se utiliza el costo de envío registrado en el pedido. |
| RN08.07 | Entrega | Únicamente pueden marcarse como entregados los pedidos previamente enviados. |
| RN08.08 | Cancelación | No se permite cancelar pedidos que hayan sido despachados. |
| RN08.09 | Histórico | Los registros de envío deben conservarse. |
| RN08.10 | Atomicidad | El registro del envío y el cambio de estado del pedido deben realizarse dentro de una misma transacción. |

## Módulo 09 — Reseñas

| ID | Aspecto | Regla de negocio |
| --- | --- | --- |
| RN09.01 | Autoría | Cada reseña debe estar asociada a un único cliente. |
| RN09.02 | Producto | Cada reseña debe corresponder a un único producto. |
| RN09.03 | Unicidad | Cada cliente puede realizar una única reseña por producto. |
| RN09.04 | Compra verificada | El cliente debe haber adquirido el producto en al menos un pedido entregado. |
| RN09.05 | Calificación | La calificación debe ser un número entero entre 1 y 5. |
| RN09.06 | Comentario | El comentario escrito es opcional. |
| RN09.07 | Temporalidad | Cada reseña debe registrar su fecha de creación. |
| RN09.08 | Disponibilidad | Únicamente las reseñas activas se muestran en el catálogo. |
| RN09.09 | Valoración promedio | La valoración promedio del producto se calcula utilizando sus reseñas activas. |
| RN09.10 | Histórico | La desactivación de clientes o productos no implica la eliminación de sus reseñas. |

## Módulo 10 — Auditoría

| ID | Aspecto | Regla de negocio |
| --- | --- | --- |
| RN10.01 | Identificación | Cada evento de auditoría debe contar con un identificador único. |
| RN10.02 | Pertenencia | Cada evento debe estar asociado a un único producto. |
| RN10.03 | Alcance | Se auditarán las modificaciones del precio de venta y costo unitario de los productos. |
| RN10.04 | Trazabilidad | Se conservarán los valores anteriores y posteriores a cada modificación. |
| RN10.05 | Temporalidad | Cada evento debe registrar la fecha y hora de la modificación. |
| RN10.06 | Responsabilidad | Cada evento debe identificar el usuario de SQL Server que ejecutó la modificación. |
| RN10.07 | Automatización | Los registros de auditoría deben generarse automáticamente mediante un trigger. |
| RN10.08 | Operaciones múltiples | El mecanismo de auditoría debe soportar modificaciones simultáneas de múltiples productos. |
| RN10.09 | Pertinencia | Únicamente se registrarán eventos cuando exista un cambio efectivo en los atributos auditados. |
| RN10.10 | Atomicidad | El registro de auditoría debe formar parte de la misma transacción que modifica el producto. |
| RN10.11 | Inmutabilidad | Los registros de auditoría no podrán modificarse ni eliminarse mediante operaciones ordinarias. |
