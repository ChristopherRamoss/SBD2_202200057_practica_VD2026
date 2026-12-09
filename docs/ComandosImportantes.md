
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