\copy staging_ventas(id_detalle, id_venta, fecha_venta, codigo_cliente, nombre_cliente, correo_cliente, codigo_producto, nombre_producto, categoria, cantidad, precio_unitario) from '/data/ventas.csv' with (format csv, header true, delimiter ',')

-- Es la que importa el csv 

-- /copy Sirve para copiar información desde un archivo hacia una tabla o viceversa LA TABLA DEBE IR EN ORDEN
-- staging_ventas es la tabla donde se copia la info 
-- from '/data/ventas.csv' es la ruta donde tengo el archivo
-- with es el formato que tiene el csv 