
### primero comprobar que este el contenedor <pg_primary> y si esta corriendo (tiene que estar status: UP - NO Excited) 
* docker compose ps -a

    ### Si el contenedor esta pero esta detenido usar
    * docker compose up -d
    * docker compose ps


# Schema.sql 
### Para ver las 6 tablas de "01_schema.sql" usamos en la raiz
* docker exec -i pg_primary psql -U postgres -d ventas -v ON_ERROR_STOP=1 < sql/01_schema.sql
* docker exec -it pg_primary psql -U postgres -d ventas -c "\dt"

### Comprobar que se guardan los datos con
* wc -c sql/truncate.sql sql/carga.sql


---
### Importacion de datos
Limpiar los datos anteriores 

Importar los registros csv a la tabla staging_ventas


Contador de cuantos registros se importaron

* docker exec -i pg_primary psql -U postgres -d ventas -v ON_ERROR_STOP=1 < sql/truncate.sql
* docker exec -i pg_primary psql -U postgres -d ventas -v ON_ERROR_STOP=1 < sql/carga.sql
* docker exec -it pg_primary psql -U postgres -d ventas -P pager=off -c "SELECT count(*) FROM staging_ventas;"

### verificacion del estado de los datos
Mostramos los datos con formato tabla 

* docker exec -it pg_primary psql -U postgres -d ventas -P pager=off -c "SELECT * FROM staging_ventas LIMIT 5;"



# bitacora.sql 


### comandos de pruebas ejecutados en orden

Ejecutar las instrucciones de 02_bitacora.sql

Registrar una prueba en la bitacora

Mostrar los eventos registrados GENERALES

Filtrar en este caso por 'PRUEBA'

+ docker exec -i pg_primary psql -U postgres -d ventas -v ON_ERROR_STOP=1 < sql/02_bitacora.sql
* docker exec -it pg_primary psql -U postgres -d ventas -P pager=off -c "CALL sp_registrar_bitacora('PRUEBA', 'ninguna', 'evento de prueba');"

* docker exec -it pg_primary psql -U postgres -d ventas -P pager=off -c "SELECT * FROM fn_consultar_bitacora();"
--- 
* docker exec -it pg_primary psql -U postgres -d ventas -P pager=off -c "SELECT * FROM fn_consultar_bitacora('PRUEBA');"


# Procesar Venta 

Ejecuta el archivo 03_sp_procesar_ventas.sql en el contenedor Exito = CREATE PROCEDITURE

Ejecuta el procesamiento. Puede tardar pq son muchos registros 

Comprobar si se insertaron leyendo verificacion.sql




* docker exec -i pg_primary psql -U postgres -d ventas -v ON_ERROR_STOP=1 < sql/03_sp_procesar_ventas.sql

* docker exec -it pg_primary psql -U postgres -d ventas -P pager=off -c "CALL sp_procesar_ventas();"

* docker exec -i pg_primary psql -U postgres -d ventas -P pager=off < sql/05_verificacion.sql


# Triggers.sql

Crear la función y el trigger de actualización de productos (éxito = CREATE FUNCTION y CREATE TRIGGER)

Actualizar el nombre de un producto (dispara el trigger)

Revertir el cambio (dispara el trigger otra vez)

Consultar la bitácora filtrando por 'UPDATE'

* docker exec -i pg_primary psql -U postgres -d ventas -v ON_ERROR_STOP=1 < sql/04_triggers.sql
*  docker exec -it pg_primary psql -U postgres -d ventas -P pager=off -c "UPDATE producto SET nombre = nombre || ' (prueba)' WHERE codigo_producto = 'PROD-0001';"
* docker exec -it pg_primary psql -U postgres -d ventas -P pager=off -c "UPDATE producto SET nombre = replace(nombre, ' (prueba)', '') WHERE codigo_producto = 'PROD-0001';"
* docker exec -it pg_primary psql -U postgres -d ventas -P pager=off -c "SELECT id_evento, tipo_operacion, tabla_afectada, descripcion FROM fn_consultar_bitacora('UPDATE');"


# RESPALDO LOGICO 

se guarda una "foto" de referencia de la DB original

Se hace el respaldo con "pg_dump" | se tarda unos segundos y se guarda en /backups del proyecto

Se hacen cambios en la DB originla DESPUES del respaldo

Crear la DB destino llamada "ventas_restaurada"

Restaurar con "pg_restore"

Verificar y comparar

+ docker exec -i pg_primary psql -U postgres -d ventas -P pager=off < sql/05_verificacion.sql | tee docs/Evidencias/verif_original.txt

    + docker exec pg_primary pg_dump -U postgres -Fc -d ventas > backups/ventas_backup.dump
    + ls -lh backups/

        * docker exec -it pg_primary psql -U postgres -d ventas -c "UPDATE producto SET nombre = nombre || ' (post-respaldo)' WHERE codigo_producto = 'PROD-0001';"

        * docker exec -it pg_primary psql -U postgres -d ventas -c "SELECT codigo_producto, nombre, id_categoria FROM producto WHERE codigo_producto = 'PROD-0001';"

        * docker exec -it pg_primary psql -U postgres -d ventas -c "SELECT codigo_producto, nombre FROM producto WHERE codigo_producto = 'PROD-0001';"

* docker exec -it pg_primary createdb -U postgres ventas_restaurada

* docker exec -i pg_primary pg_restore -U postgres -d ventas_restaurada --no-owner < backups/ventas_backup.dump

---
### Verificar que todo esta bien

Tiene que tener los mismos totales que el original

Comparamos los archivos tienen que ser IDENTICOS

Restauramos Funciones y Procedimientos

Restauramos Triggers

* docker exec -i pg_primary psql -U postgres -d ventas_restaurada -P pager=off < sql/05_verificacion.sql | tee docs/Evidencias/verif_restaurada.txt

* diff docs/Evidencias/verif_original.txt docs/Evidencias/verif_restaurada.txt && echo "IDENTICAS"

* docker exec -it pg_primary psql -U postgres -d ventas_restaurada -P pager=off -c "\df"

* docker exec -it pg_primary psql -U postgres -d ventas_restaurada -P pager=off -c "SELECT tgname, tgrelid::regclass FROM pg_trigger WHERE NOT tgisinternal;"

    * docker exec -it pg_primary psql -U postgres -d ventas -P pager=off -c "SELECT codigo_producto, nombre FROM producto WHERE codigo_producto = 'PROD-0001';"

    * docker exec -it pg_primary psql -U postgres -d ventas_restaurada -P pager=off -c "SELECT codigo_producto, nombre FROM producto WHERE codigo_producto = 'PROD-0001';"

    * docker exec -it pg_primary psql -U postgres -d ventas_restaurada -P pager=off -c "SELECT count(*) FROM categoria;"

--- 
 Eliminar la base restaurada
 * docker exec -it pg_primary dropdb -U postgres ventas_restaurada

 # RESPALDO FISICO

1. Operaciones previas (insert, update y delete)
2. Foto de referencia de la base original
3. Crear el usuario con permiso de replicación          (ya lo cree)
4. Permitir la conexión de replicación en `pg_hba.conf` (ya lo cree)
5. Crear el segundo contenedor (puerto 5433)
6. Ejecutar `pg_basebackup`
7. Llevar la copia al segundo contenedor y ajustar permisos
8. Arrancar la segunda instancia
9. Verificar y comparar


* docker exec -it pg_primary psql -U postgres -d ventas -c "INSERT INTO categoria (nombre) VALUES ('Categoria fisica');"
* docker exec -it pg_primary psql -U postgres -d ventas -c "UPDATE producto SET nombre = nombre || ' (pre-fisico)' WHERE codigo_producto = 'PROD-0003';"
* docker exec -it pg_primary psql -U postgres -d ventas -c "DELETE FROM categoria WHERE nombre = 'Categoria nueva';"

    * docker exec -i pg_primary psql -U postgres -d ventas -P pager=off < sql/05_verificacion.sql | tee docs/Evidencias/verif_pre_fisico.txt


* docker exec -it pg_primary psql -U postgres -c "CREATE ROLE replicador WITH LOGIN REPLICATION PASSWORD 'replica123';"

    * docker exec pg_primary grep -n replication /var/lib/postgresql/data/pg_hba.conf
    * docker exec -u postgres pg_primary sed -i '1i host replication replicador 127.0.0.1/32 scram-sha-256' /var/lib/postgresql/data/pg_hba.conf
    * docker exec -it pg_primary psql -U postgres -c "SELECT pg_reload_conf();"
    * docker exec -it pg_primary psql -U postgres -P pager=off -c "SELECT line_number, database, user_name, address, auth_method FROM pg_hba_file_rules WHERE 'replication' = ANY(database);"

* docker run -d --name pg_secondary -p 5433:5433 postgres:17 sleep infinity

    * docker exec -u postgres -e PGPASSWORD=replica123 pg_primary pg_basebackup -h 127.0.0.1 -p 5432 -U replicador -D /tmp/base_backup -Fp -X stream -c fast -P -v

+ docker cp pg_primary:/tmp/base_backup - | docker cp - pg_secondary:/var/lib/postgresql/
+ docker exec pg_secondary chown -R postgres:postgres /var/lib/postgresql/base_backup
+ docker exec pg_secondary chmod 700 /var/lib/postgresql/base_backup

    + docker exec -u postgres pg_secondary pg_ctl -D /var/lib/postgresql/base_backup -o "-p 5433" -l /tmp/pg_secondary.log start
    + docker exec pg_secondary cat /tmp/pg_secondary.log

* docker exec -i pg_secondary psql -U postgres -p 5433 -d ventas -P pager=off < sql/05_verificacion.sql | tee docs/Evidencias/verif_fisica.txt
* diff docs/Evidencias/verif_pre_fisico.txt docs/Evidencias/verif_fisica.txt && echo "IDENTICAS"
* docker exec -it pg_secondary psql -U postgres -p 5433 -d ventas -P pager=off -c "SELECT nombre FROM producto WHERE codigo_producto = 'PROD-0003';"
* docker exec -it pg_secondary psql -U postgres -p 5433 -P pager=off -c "\l"
* docker exec -it pg_secondary psql -U postgres -p 5433 -d ventas -P pager=off -c "SELECT tgname, tgrelid::regclass FROM pg_trigger WHERE NOT tgisinternal;"
* PGPASSWORD=postgres psql -h localhost -p 5433 -U postgres -d ventas -c "SELECT count(*) FROM venta;"

### Para repetir desde cero

```bash
docker rm -f pg_secondary
docker exec pg_primary rm -rf /tmp/base_backup
```


# SCRIPT .sh

```bash
./scripts/cargar_ventas.sh data/ventas.csv
echo "Código de salida: $?"
```

### revision de logs y bitacora

```bash
ls -lh logs/
cat logs/$(ls -t logs | head -1)
docker exec -it pg_primary psql -U postgres -d ventas -P pager=off -c "SELECT id_evento, tipo_operacion, descripcion FROM fn_consultar_bitacora('CARGA_MASIVA', NULL, 3);"
```



## BORRAR TODO EL ENTORNO
```bash
docker rm -f pg_secondary 2>/dev/null
docker compose down -v
docker compose up -d
docker compose ps
```

## borrar solo la base ventas
```bash
docker exec -it pg_primary dropdb --force -U postgres ventas
docker exec -it pg_primary createdb -U postgres ventas
```

### cargar TODO

```bash
for f in sql/01_schema.sql sql/02_bitacora.sql sql/03_sp_procesar_ventas.sql sql/04_triggers.sql; do
  docker exec -i pg_primary psql -U postgres -d ventas -v ON_ERROR_STOP=1 < $f
done
```