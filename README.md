# PapeleríaClick

Proyecto II — Análisis de un comercio electrónico con SQL Server, BA_1002 Introducción a la Administración de Datos, Tecnológico de Costa Rica, 2026.

Base de datos de un comercio electrónico de artículos escolares y de oficina. Las operaciones y consultas de negocio se realizan mediante procedimientos almacenados en SQL Server.

**Integrantes:**  
Miguel Arrieta  
Fiorella Calderón  
Dilan Chavarría  
Luis Diego Fonseca

## 1. Requisitos

- SQL Server y SQL Server Management Studio (SSMS).
- Python 3 y Microsoft ODBC Driver 17 for SQL Server (o el controlador instalado, indicado en la configuración).
- Power BI Desktop.
- Acceso al repositorio Git.

## 2. Instalación de la base de datos

Clonar el repositorio o descargarlo y descomprimirlo. Conectarse a la instancia de SQL Server en SSMS con una cuenta autorizada para crear bases de datos y objetos. Ejecutar los siguientes archivos completos, uno por uno, en este orden:

| Archivo | Contenido |
|---|---|
| `sql/01_esquema_indices.sql` | Base PapeleriaClick, 25 tablas, restricciones y cuatro índices |
| `sql/02_vistas.sql` | Tres vistas |
| `sql/03_sp_operativos.sql` | 41 procedimientos operativos y auxiliares |
| `sql/04_triggers.sql` | Dos triggers |
| `sql/05_carga_datos.sql` | Datos ficticios |
| `sql/06_sp_comerciales_analiticos.sql` | Diez reportes y cinco extracciones |

La instalación parte de una instancia sin una base llamada `PapeleriaClick`. No ejecutar nuevamente los scripts de creación sobre una base existente. Para repetir la instalación, utilizar una instancia de pruebas vacía o respaldar y eliminar previamente la base de pruebas con autorización.

Verificar que cada archivo termine sin errores antes de continuar. Al finalizar deben existir 25 tablas, tres vistas, 56 procedimientos y dos triggers.

## 3. Pruebas

Abrir `sql/07_pruebas_exec.sql` en SSMS. Ejecutar los bloques por separado, en el orden del archivo. Las pruebas modifican datos; utilizar una base recién instalada para reproducir los resultados.

Para la prueba de concurrencia, ejecutar la preparación una sola vez. Abrir dos ventanas conectadas a PapeleriaClick, ejecutar el bloque Sesión 1 en la primera y, durante los 15 segundos de espera, ejecutar Sesión 2 en la segunda. Después de finalizar ambas, ejecutar las consultas de verificación. Solo una compra debe completarse y el stock del producto 48 debe quedar en cero.

Ejecutar luego los bloques de reportes R1–R10 y extracciones A1–A5. El último bloque altera temporalmente un total para comprobar A5 y revierte el cambio con ROLLBACK.

## 4. Aplicación Python

Desde la raíz del repositorio, en una terminal de Windows:

```powershell
cd app
python -m venv .venv
.venv\Scripts\python.exe -m pip install -r requirements.txt
Copy-Item .env.example .env
```

Editar `.env` con los datos de la instancia local. Ejemplo para autenticación de Windows:

```dotenv
DB_SERVER=localhost
DB_NAME=PapeleriaClick
DB_DRIVER=ODBC Driver 17 for SQL Server
DB_TRUSTED_CONNECTION=yes
DB_USER=
DB_PASSWORD=
```

Sustituir `localhost` por el nombre real de la instancia si corresponde. Para autenticación SQL, establecer `DB_TRUSTED_CONNECTION=no` y completar usuario y contraseña localmente. No subir `.env` ni contraseñas al repositorio. Utilizar una cuenta con permisos de ejecución de los SP necesarios, no una cuenta administradora para el uso habitual.

Iniciar la aplicación:

```powershell
.venv\Scripts\python.exe -m streamlit run app.py
```

Abrir la dirección local que muestra Streamlit. Verificar la consulta del catálogo y las operaciones de creación, consulta, edición y desactivación de marcas.

## 5. Power BI

Abrir `powerbi/Power BI.pbix` en Power BI Desktop. Configurar la instancia y las credenciales locales en Transformar datos / Configuración de origen de datos.

Para cumplir el requisito de consumo mediante SP, verificar que el origen sea SQL Server en modo Importar y que la instrucción SQL sea un EXEC, por ejemplo:

```sql
EXEC dbo.R4_EvolucionMensual @Anio = 2026;
```

Si el informe existente utiliza vistas directamente, sustituir el origen por el SP elegido y ajustar el gráfico. Actualizar el informe y comparar una cifra con la ejecución del mismo SP en SSMS. Registrar el período, unidad e interpretación del gráfico.

## 6. Organización del repositorio

- `sql/`: instalación, operaciones, reportes, extracciones y pruebas.
- `docs/`: diagrama, diccionario y documentación técnica requerida.
- `evidencias/`: capturas de ejecución.
- `exportaciones/`: resultados exportados.
- `app/`: aplicación y configuración de ejemplo.
- `powerbi/`: informe Power BI.
