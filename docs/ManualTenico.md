
# Descripción de la solución implementada

Se implementó en PostgreSQL 17, sobre un contenedor Docker, una base de datos con otro contenedor para el Respaldo fisico

Para esta pracrica se hizo:

- Un modelo normalizado a 3FN de cinco tablas: 

`categoria`, `cliente`, `producto`, `venta` y `detalle_venta`.

- Se puede hacer una carga masiva del CSV con `\copy` hacia la tabla de preparación `staging_ventas`, y un procedimiento almacenado que distribuye los datos sin duplicarlos.

- Existe uhna bitácora de auditoría llamada `bitacora_operaciones` alimentada por un procedimiento y un trigger.

- **Respaldo y recuperación lógica** (`pg_dump` y `pg_restore`) y 

- **Respaldo y recuperacion física** (`pg_basebackup`, restaurada en una segunda instancia en el puerto 5433).
- Un **script Bash** que automatiza la carga y genera un log.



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



![Entidad_Relacion](../docs/EntidadRelacion.png)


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

# 02_bitacora.sql
   almacena los eventos registrados incluye los siguientes campos

| Campo | Descripción |
|---|---|
| `id_evento` | Identificador único del evento. |
| `fecha_hora` | Fecha y hora en que se registra la operación. |
| `tipo_operacion` | Tipo de operación realizada, por ejemplo, UPDATE. |
| `tabla_afectada` | Nombre de la tabla donde ocurrió la operación. |
| `descripcion` | Detalle de la modificación realizada. |

![Bitacora](../docs/Bitacora.png)


# Procedimientos, funciones y triggers

| Objeto | Tipo | Archivo | Qué hace |
|---|---|---|---|
| `sp_registrar_bitacora` | Procedimiento | `02_bitacora.sql` | Inserta un evento en `bitacora_operaciones`. Lo reutilizan los demás objetos |
| `fn_consultar_bitacora` | Función | `02_bitacora.sql` | Consulta los eventos con filtros opcionales de tipo y fecha, del más reciente al más antiguo |
| `sp_procesar_ventas` | Procedimiento | `03_sp_procesar_ventas.sql` | Convierte los tipos de `staging_ventas` y reparte los datos a las cinco tablas en orden de dependencia. Usa `ON CONFLICT DO NOTHING`, por lo que es repetible sin duplicar. Registra un evento `CARGA_MASIVA` |
| `fn_trg_producto_update` y `trg_producto_update` | Función de trigger y trigger | `04_triggers.sql` | Después de cada `UPDATE` sobre `producto`, registra en la bitácora el valor anterior y el nuevo |


# 3. Procedimientos, funciones y triggers

La bitácora se apoya en un procedimiento y una función definidos en `02_bitacora.sql`. `sp_registrar_bitacora` inserta un evento en la tabla `bitacora_operaciones`, y los demás objetos lo reutilizan para escribir en ella. `fn_consultar_bitacora` permite consultar esos eventos, con filtros opcionales por tipo de operación y fecha, del más reciente al más antiguo.

`sp_procesar_ventas`, definido en `03_sp_procesar_ventas.sql`, procesa la tabla de preparación `staging_ventas`. Convierte los datos a sus tipos reales y los distribuye a las cinco tablas en orden de dependencia, para respetar las llaves foráneas. Usa `ON CONFLICT DO NOTHING`, por lo que puede ejecutarse varias veces sin duplicar información, y al terminar registra un evento `CARGA_MASIVA` en la bitácora. Como se ejecuta en una sola transacción, si algo falla se revierte todo.

Por último, `fn_trg_producto_update` y el trigger `trg_producto_update`, definidos en `04_triggers.sql`, se disparan después de cada actualización sobre `producto` y registran en la bitácora el valor anterior y el nuevo.

Los dos mecanismos que alimentan la bitácora son, entonces, la carga masiva (`sp_procesar_ventas`) y la actualización de productos (`trg_producto_update`).





# Respaldo Logico

- Se utiliza `pg_dump` con el formato personalizado "-Fc"
- Este formato permite almacenar la estructura, los datos y los objetos de la base de datos en un archivo que posteriormente puede ser recuperado mediante "pg_restore"
- El archivo generado se almacena en: "backups/ventas_backup.dump"

![RespaldoLogico](../docs/backup.png)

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

![Archivo sh](../docs/SH.png)


## Respaldo y recuperación física

El proyecto implementa un segundo mecanismo de protección de información mediante un respaldo físico de PostgreSQL.

A diferencia del respaldo lógico, que utiliza `pg_dump` para generar una copia de una base de datos, el respaldo físico copia los archivos del clúster completo de PostgreSQL.

Para este procedimiento se utiliza la herramienta `pg_basebackup`.


## Creación de la segunda instancia

Se crea un segundo contenedor denominado `pg_secondary`, utilizando PostgreSQL 17.

Esta instancia utiliza el puerto `5433`, mientras que la instancia original utiliza el puerto `5432`.

La separación permite mantener ambos servidores activos simultáneamente y realizar comparaciones entre la base original y la recuperada.

![Respaldo físico](../docs/Dockerps.png)


# Respaldo lógico vs. físico

El respaldo lógico, hecho con `pg_dump` y restaurado con `pg_restore`, guarda las instrucciones para reconstruir una base de datos.Su desventaja es que la restauración es más lenta, porque debe recargar los datos y reconstruir los índices

El respaldo físico, hecho con `pg_basebackup`, copia los archivos de datos del clúster. Es más rápido de recuperar, porque basta con arrancar una instancia sobre la copia, y reproduce el clúster completo, con todas sus bases. A cambio, es más rígido: exige la misma versión mayor de PostgreSQL y la misma arquitectura, requiere un rol con permiso de replicación y una regla en `pg_hba.conf`, y no permite restaurar una sola tabla.

En conclusión, ambos se complementan. El lógico sirve para migrar o recuperar objetos concretos, y el físico para recuperar el servicio completo con rapidez.
