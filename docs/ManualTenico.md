# Archivo YML
* Este documento se corre con el comando "docker compose up -d" en la raiz del proyecto

* Se comprueba que esta activo con "docker compose ps" 

* Se verifica la version con "docker exec -it pg_primary psql -U postgres -d ventas -c "SELECT version();""


| Elemento | Descripción |
|---|---|
| **`image`** | `postgres:17` pide PostgreSQL versión 17|
| **`container_name`** | `pg_primary` le da nombre al contenedor. Los comandos posteriores lo usan para encontrarlo. |
| **`POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB`** | Configuran el primer arranque: usuario, contraseña y base de datos `ventas`. |
| **`ports`** | `"5432:5432"` conecta el puerto de la PC con el del contenedor, para  hablarle desde la terminal. |
| **`pgdata_primary`** | Es un volumen: un espacio que Docker guarda aparte, para que los datos sobrevivan si se borra el contenedor. |
| **`./data:/data:ro`** | Muestra tu carpeta `data/` dentro del contenedor, en solo lectura. Así, el `COPY` puede leer `/data/ventas.csv`. |

# Relaciones de 01_schema.sql
| Relación | Tipo |
|---|---|
| Cliente → Venta | 1:N |
| Venta → Detalle | 1:N |
| Producto → Detalle | 1:N |
| Categoría → Producto | 1:N |

- Un cliente puede realizar varias ventas.
- Una venta puede contener varios detalles.
- Un producto puede aparecer en varios detalles de venta.
- Una categoría puede estar asociada a varios productos.


# Archivos Truncate y Carga .sql
1. **truncate.sql**
   Limpiar | 
   Elimina los registros anteriores de staging_ventas.

2. **carga.sql**
   Importar |
   Carga los datos del CSV en staging_ventas.

# Archivos .sql

3. **01_schema.sql**
   contiene las instrucciones para crear las tablas, sus campos, claves primarias y relaciones.


### Tablas principales:

| Tabla | Descripción |
|---|---|
| `staging_ventas` | Tabla temporal de preparación donde se importan inicialmente los registros del CSV. |
| `categoria` | Almacena las categorías de los productos. |
| `cliente` | Contiene la información de los clientes. |
| `producto` | Almacena los productos y su categoría correspondiente. |
| `venta` | Registra las operaciones de venta realizadas. |
| `detalle_venta` | Almacena los productos y cantidades correspondientes a cada venta. |
| `bitacora_operaciones` | Registra eventos y operaciones importantes realizadas en la base de datos. |

4. **02_bitacora.sql** 
   almacena los eventos registrados incluye los siguientes campos

| Campo | Descripción |
|---|---|
| `id_evento` | Identificador único del evento. |
| `fecha_hora` | Fecha y hora en que se registra la operación. |
| `tipo_operacion` | Tipo de operación realizada, por ejemplo, UPDATE. |
| `tabla_afectada` | Nombre de la tabla donde ocurrió la operación. |
| `descripcion` | Detalle de la modificación realizada. |


# Respaldo Logico

- Se utiliza `pg_dump` con el formato personalizado "-Fc"
- Este formato permite almacenar la estructura, los datos y los objetos de la base de datos en un archivo que posteriormente puede ser recuperado mediante "pg_restore"
- El archivo generado se almacena en: "backups/ventas_backup.dump"

# Restauracion 
- Se utiliza `pg_restore` para recuperar el contenido del archivo "ventas_backup.dump" dentro de "ventas_restaurada"

# Organización de archivos del proyecto


| Archivo o directorio | Función |
|---|---|
| `docker-compose.yml` | Configuración del entorno Docker. |
| `data/ventas.csv` | Archivo de origen con los datos de ventas. |
| `sql/01_schema.sql` | Creación de las tablas y relaciones. |
| `sql/02_bitacora.sql` | Creación de los componentes de auditoría. |
| `sql/03_sp_procesar_ventas.sql` | Definición del procedimiento de procesamiento. |
| `sql/05_verificacion.sql` | Consultas para verificar los registros. |
| `sql/truncate.sql` | Limpieza de la tabla de preparación. |
| `sql/carga.sql` | Importación de los datos del CSV. |
| `backups/` | Almacenamiento de los respaldos lógicos. |
| `docs/Evidencias/` | Almacenamiento de las salidas y evidencias del proyecto. |

## Funcionamiento del script

La automatización permite ejecutar todo el proceso de carga mediante una sola instrucción, evitando tener que ejecutar manualmente 

cada archivo SQL y cada operación de importación.
El proceso se divide en seis etapas:

| Etapa | Descripción |
|---|---|
| 1. Validación del archivo | Comprueba que el CSV exista, sea un archivo válido, tenga permisos de lectura y no esté vacío. |
| 2. Verificación del servidor | Comprueba que PostgreSQL esté disponible mediante `pg_isready`. |
| 3. Limpieza de staging | Ejecuta `truncate.sql` para eliminar los registros anteriores de `staging_ventas`. |
| 4. Carga masiva | Utiliza `\copy` para importar directamente los registros del CSV hacia `staging_ventas`. |
| 5. Procesamiento | Ejecuta el procedimiento almacenado `sp_procesar_ventas()`. |
| 6. Consulta de resultados | Obtiene el último evento de carga masiva registrado en la bitácora. |


## Respaldo y recuperación física

El proyecto implementa un segundo mecanismo de protección de información mediante un respaldo físico de PostgreSQL.

A diferencia del respaldo lógico, que utiliza `pg_dump` para generar una copia de una base de datos, el respaldo físico copia los archivos del clúster completo de PostgreSQL.

Para este procedimiento se utiliza la herramienta `pg_basebackup`.


## Creación de la segunda instancia

Se crea un segundo contenedor denominado `pg_secondary`, utilizando PostgreSQL 17.

Esta instancia utiliza el puerto `5433`, mientras que la instancia original utiliza el puerto `5432`.

La separación permite mantener ambos servidores activos simultáneamente y realizar comparaciones entre la base original y la recuperada.


# Conclusión general

El proyecto integra diferentes mecanismos para administrar, procesar y proteger información de ventas mediante PostgreSQL 17 y Docker.

La implementación incluye un modelo relacional normalizado, importación de datos desde archivos CSV, procesamiento mediante procedimientos almacenados, auditoría mediante triggers y bitácoras, automatización con Bash y mecanismos de respaldo lógico y físico.

El respaldo lógico permite recuperar una base de datos específica, mientras que el respaldo físico permite recuperar el clúster completo de PostgreSQL en una segunda instancia.

Finalmente, los mecanismos de verificación, logs y auditoría facilitan el seguimiento de las operaciones y permiten comprobar la integridad de la información.