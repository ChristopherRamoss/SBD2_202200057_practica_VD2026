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

