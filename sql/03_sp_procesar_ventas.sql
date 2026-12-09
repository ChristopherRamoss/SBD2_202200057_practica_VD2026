
-- Aca vamos a procesar o compactar el csv para evitar repetidos y cambiar los tipos de datos a los correctos 

CREATE OR REPLACE PROCEDURE sp_procesar_ventas()                -- empieza el procedimiento PROCEDURE con nombre sp_procesar_ventas sin parametros
LANGUAGE plpgsql AS $$                                          -- se usa plpgsql pq usamos BEGIN END y
DECLARE   
    v_staging BIGINT; v_cat BIGINT; v_cli BIGINT;               -- se declaran todas esas variables
    v_prod BIGINT;    v_ven BIGINT; v_det BIGINT;               -- para uso temporal en el procedimiento
BEGIN
    SELECT count(*) INTO v_staging FROM staging_ventas;         -- count cuenta registros de stagingVentas y guardarla en vstaging
    IF v_staging = 0 THEN
        RAISE EXCEPTION 'staging_ventas está vacía: cargue el CSV primero'; -- Comprueba que hayan datos
    END IF;

    -- 1) Categorías (tabla padre)
    INSERT INTO categoria (nombre)                          -- insertar nombre en categoria
    SELECT DISTINCT trim(categoria) FROM staging_ventas     -- SELECT | DISCTICT para eliminar repetidos | trim quita espacios vacios antes y despues
    ON CONFLICT (nombre) DO NOTHING;                        -- si ya existe el nombre no hace nada
    GET DIAGNOSTICS v_cat = ROW_COUNT;                      -- cantidad de filas que inserto la instruccion en v_cat

    -- 2) Clientes
    INSERT INTO cliente (codigo_cliente, nombre, correo)        
    SELECT DISTINCT ON (trim(codigo_cliente))   
           trim(codigo_cliente), trim(nombre_cliente), trim(correo_cliente)     -- DISTINCT ON  para no repetir  ese grupo de columnas
    FROM staging_ventas
    ORDER BY trim(codigo_cliente)                       -- el order by necesita llevar trim     
    ON CONFLICT (codigo_cliente) DO NOTHING;            -- si ya existe el codigo_cliente no hace nada
    GET DIAGNOSTICS v_cli = ROW_COUNT;                  -- cantidad de clientes nuevos en v_cli

    -- 3) Productos (necesitan el id de su categoría)
    INSERT INTO producto (codigo_producto, nombre, id_categoria)
    SELECT DISTINCT ON (trim(s.codigo_producto))
           trim(s.codigo_producto), trim(s.nombre_producto), c.id_categoria
    FROM staging_ventas s                               -- s como alias de staging_ventas
    JOIN categoria c ON c.nombre = trim(s.categoria)    -- JOIN cokmbina info de dos tablas con una condicion 
    ORDER BY trim(s.codigo_producto)
    ON CONFLICT (codigo_producto) DO NOTHING;           -- relaciona mabas tablas si sus nombres de categoria son iguales y si ya existe el codigo_producto no hace nada
    GET DIAGNOSTICS v_prod = ROW_COUNT;

    -- 4) Ventas (necesitan el cliente)
    INSERT INTO venta (id_venta, fecha_venta, codigo_cliente)           -- la misma vaina que antes
    SELECT DISTINCT ON (id_venta::INTEGER)
           id_venta::INTEGER, fecha_venta::DATE, trim(codigo_cliente)   -- se usa :: para castear a INTEGER y DATE antes era TEXT
    FROM staging_ventas
    ORDER BY id_venta::INTEGER                                          -- usamos :: para castear a INTEGER
    ON CONFLICT (id_venta) DO NOTHING;                 -- si el codigo de venta existe no se inserta
    GET DIAGNOSTICS v_ven = ROW_COUNT;

    -- 5) Detalles (necesitan venta y producto)
    INSERT INTO detalle_venta
           (id_detalle, id_venta, codigo_producto, cantidad, precio_unitario)
    SELECT id_detalle::BIGINT, id_venta::INTEGER, trim(codigo_producto),
           cantidad::INTEGER, precio_unitario::NUMERIC(10,2)
    FROM staging_ventas
    ON CONFLICT DO NOTHING;
    GET DIAGNOSTICS v_det = ROW_COUNT;

    -- 6) Registrar la carga en la bitácora
    CALL sp_registrar_bitacora('CARGA_MASIVA', 'staging_ventas',        -- llama al procedimiento sp_registrar_bitacora con esos parametros quemados
        format('Procesadas %s filas. Nuevos: %s categorias, %s clientes, %s productos, %s ventas, %s detalles', -- formato 
               v_staging, v_cat, v_cli, v_prod, v_ven, v_det));   
END;
$$;