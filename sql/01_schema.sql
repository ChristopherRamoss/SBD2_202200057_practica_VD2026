/*
------------------- EJEMPLO DE COMO CREAR UNA TABLA SQL --------------------

CREATE TABLE nombre_tabla (
    columna  TIPO  RESTRICCIÓN,
    columna  TIPO  RESTRICCIÓN,
    CONSTRAINT nombre_restriccion UNIQUE (columna_a, columna_b)
);

¿Qué tipo?                          TEXT, VARCHAR(n), INTEGER, BIGINT, DATE, NUMERIC(10,2).
¿Es llave primaria?                 PRIMARY KEY.
¿Apunta a otra tabla?               REFERENCES tabla(columna).

Lo pongo para acordarme de cómo se hace :)
*/


-- 1) recibe el CSV como viene todo en TEXT ya despues usamos tipos de datos correctos
CREATE TABLE staging_ventas (
    id_detalle       TEXT,
    id_venta         TEXT,
    fecha_venta      TEXT,
    codigo_cliente   TEXT,
    nombre_cliente   TEXT,
    correo_cliente   TEXT,
    codigo_producto  TEXT,
    nombre_producto  TEXT,
    categoria        TEXT,
    cantidad         TEXT,
    precio_unitario  TEXT
);

-- 2) Categoría 
CREATE TABLE categoria (
    id_categoria  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY, -- genera automaticamente el valor de esa columna si INSERTAMOS algun nombre
    nombre        VARCHAR(50) NOT NULL UNIQUE         -- Texto de 50 caracteres maximo | no puede ser nulo | TIENE QUE SER UNICO
);

-- 3) Cliente 
CREATE TABLE cliente (
    codigo_cliente  VARCHAR(20)  PRIMARY KEY, 
    nombre          VARCHAR(100) NOT NULL,     
    correo          VARCHAR(100) NOT NULL
);

-- 4) Producto
CREATE TABLE producto (
    codigo_producto  VARCHAR(20)  PRIMARY KEY,
    nombre           VARCHAR(100) NOT NULL,
    id_categoria     INTEGER      NOT NULL REFERENCES categoria(id_categoria)   -- REFERENCES es una llave foranea apunta a Tabla 2 nCategoria 
);                                                                              -- Osea que La tabla 2 Tiene que existir antes de esta  

-- 5) Venta 
CREATE TABLE venta (
    id_venta        INTEGER      PRIMARY KEY,   
    fecha_venta     DATE         NOT NULL,                                     -- DATE es para fecha
    codigo_cliente  VARCHAR(20)  NOT NULL REFERENCES cliente(codigo_cliente)   -- REFERENCES es una llave foranea apunta a Tabla 3 Cliente
);

-- 6) Detalle de venta 
CREATE TABLE detalle_venta (
    id_detalle       BIGINT        PRIMARY KEY,
    id_venta         INTEGER       NOT NULL REFERENCES venta(id_venta),             -- Un monton de llaves foraneas que apuntan a otras tablas
    codigo_producto  VARCHAR(20)   NOT NULL REFERENCES producto(codigo_producto),
    cantidad         INTEGER       NOT NULL CHECK (cantidad > 0),                   -- CHECK Tiene que haber almenos un producto 
    precio_unitario  NUMERIC(10,2) NOT NULL CHECK (precio_unitario >= 0),           -- CHECK El precio tiene que ser mayor o igual a 0 NUMERIC(10,2) acepta 10 digitos y 2 decimales
    CONSTRAINT uq_venta_producto UNIQUE (id_venta, codigo_producto)                 -- CONTRAINT Es una restriccion de que no puede haber dos productos iguales en la misma venta
);                                                                                  -- Osea id_venta 1 no puede vender 2 veces producto con codigo_producto 001 pero si puede vender producto 001 en venta 1 y en venta 2

-- 7) Indices 
CREATE INDEX idx_producto_categoria ON producto(id_categoria);                  -- aqui creamos un indice para que la busqueda de productos por categoria sea mas rapida
CREATE INDEX idx_venta_cliente      ON venta(codigo_cliente);                   -- aqui creamos un indice para que la busqueda de ventas por cliente sea mas rapida
CREATE INDEX idx_detalle_producto   ON detalle_venta(codigo_producto);         --  aqui creamos un indice para que la busqueda de detalles de venta por producto sea mas rapida
CREATE INDEX idx_detalle_venta      ON detalle_venta(id_venta);                --  aqui creamos un indice para que la busqueda de detalles de venta por venta sea mas rapida