-- 1) Tabla donde se guardan los eventos
CREATE TABLE bitacora_operaciones (
    id_evento       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,    -- BIGINT entero grande | GENERATED ALWAYS AS IDENTITY genera automaticamente el valor de esa columna si INSERTAMOS algun nombre | PRIMARY KEY es la llave primaria
    fecha_hora      TIMESTAMPTZ NOT NULL DEFAULT now(),                 
    tipo_operacion  VARCHAR(30) NOT NULL,
    tabla_afectada  VARCHAR(60),                            -- si podria ser nulo pq capaz no se toca ninguna tabla
    descripcion     TEXT NOT NULL
);

-- 2) Procedimiento para registrar un evento 
CREATE OR REPLACE PROCEDURE sp_registrar_bitacora(          -- crea o reemplaza un PROCEDURE o procedimiento
    p_tipo VARCHAR, p_tabla VARCHAR, p_descripcion TEXT)    -- Parametros que recibe el procedimiento para ser registrado
LANGUAGE plpgsql AS $$                                      -- se escribe usando el lenguaje plpgsql pq usa BEGIN ... END y $$ es delimitador de bloque
BEGIN                                                       -- emoieza el bloque del procedimiento 
    INSERT INTO bitacora_operaciones (tipo_operacion, tabla_afectada, descripcion) -- nuevo registro en bitacora_operaciones con los valores que recibe el procedimiento
    VALUES (p_tipo, p_tabla, p_descripcion);    -- los parametros que recibio 
END;
$$;                                             -- termina el bloque del procedimiento 

-- 3) Función para consultar eventos  con filtros opcionales
CREATE OR REPLACE FUNCTION fn_consultar_bitacora(
    p_tipo   VARCHAR     DEFAULT NULL,              -- Tipo de operacion a consultar como INSERT o esas vainas
    p_desde  TIMESTAMPTZ DEFAULT NULL,              -- filtrar por fecha y hora como p_desde => '2026-12-01 00:00:00-06'
    p_limite INTEGER     DEFAULT 50)                -- cuantos registros queremos enseñar
RETURNS TABLE (id_evento BIGINT, 
                fecha_hora TIMESTAMPTZ,                            
                tipo_operacion VARCHAR,             -- se devuelve una tabla con esos 5 valores
                tabla_afectada VARCHAR, 
                descripcion TEXT)
LANGUAGE sql STABLE AS $$                           -- instrucciones SQL pq usa SELECT | STABLE no modifica la DB 
    SELECT b.id_evento, b.fecha_hora, b.tipo_operacion, b.tabla_afectada, b.descripcion 
    FROM bitacora_operaciones b                             -- -- usamos el alias .b  para no escribir todo
    WHERE (p_tipo  IS NULL OR b.tipo_operacion = p_tipo)
      AND (p_desde IS NULL OR b.fecha_hora >= p_desde)
    ORDER BY b.fecha_hora DESC, b.id_evento DESC            -- primero los mas recientes y descendente 
    LIMIT p_limite;
$$;