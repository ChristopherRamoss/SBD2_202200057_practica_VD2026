
### primero comprobar que este el contenedor <pg_primary> y si esta corriendo (tiene que estar status: UP - NO Excited) 
* docker compose ps -a

    ### Si el contenedor esta pero esta detenido usar
    * docker compose up -d
    * docker compose ps
----

### Para ver las 6 tablas de "01_schema.sql" usamos en la raiz
* docker exec -i pg_primary psql -U postgres -d ventas -v ON_ERROR_STOP=1 < sql/01_schema.sql
* docker exec -it pg_primary psql -U postgres -d ventas -c "\dt"

