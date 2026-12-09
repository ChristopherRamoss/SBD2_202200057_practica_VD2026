
-- Para mostrar lala cantidad total de filas de cada tabla

SELECT 'categoria' AS tabla, count(*) AS filas FROM categoria     
UNION ALL SELECT 'cliente', count(*) FROM cliente               -- UNION permite combinar resultados de dos o mas consultas SELECT en una salida 
UNION ALL SELECT 'producto', count(*) FROM producto
UNION ALL SELECT 'venta', count(*) FROM venta
UNION ALL SELECT 'detalle_venta', count(*) FROM detalle_venta
UNION ALL SELECT 'bitacora_operaciones', count(*) FROM bitacora_operaciones;