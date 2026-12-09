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

# Archivos Truncate y Carga .sql
1. **truncate.sql**
   Limpiar | 
   Elimina los registros anteriores de staging_ventas.

2. **carga.sql**
   Importar |
   Carga los datos del CSV en staging_ventas.