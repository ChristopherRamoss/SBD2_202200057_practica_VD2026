CREATE OR REPLACE FUNCTION fn_trg_producto_update() RETURNS TRIGGER     -- RETURNS TRIGGER indica que esta diseñada para ser ejecutada por un trigger
LANGUAGE plpgsql AS $$              -- el lenguaje y aca inicia 
BEGIN                                                                   -- Comienzo de instrucciones
    CALL sp_registrar_bitacora('UPDATE', 'producto',                    -- se llama ala bitacora
        format('Producto %s: nombre "%s" -> "%s", categoria %s -> %s',  -- aca se formatea el mensaje que se va a registrar en la bitacora y los %s son los valores que se van a reemplazar
               OLD.codigo_producto, OLD.nombre, NEW.nombre,             -- OLD valores antes de actualizar | NEW valores despues de actualizar
               OLD.id_categoria, NEW.id_categoria));
    RETURN NEW;                                               -- devuelve la nueva fila ya actualizada
END;                                                -- termina las instrucciones
$$;                                                 -- termina la funcion

CREATE TRIGGER trg_producto_update            --crea el trigger con el nombre trg_producto_update
AFTER UPDATE ON producto                      -- se ejecuta despues de actualizar la tabla producto
FOR EACH ROW                                -- se va a ejecutar por cada fila afectada
EXECUTE FUNCTION fn_trg_producto_update();      -- se ejecuta la funcion 