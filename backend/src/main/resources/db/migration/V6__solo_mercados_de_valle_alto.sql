-- El proyecto es de Valle Alto: en el catálogo solo van los mercados de Valle Alto.
--
-- La V4 agregó cuatro puntos de venta "por confirmar en el taller": Loma Verde, Río Claro, Corabastos
-- (Bogotá) y la venta en la finca. Los tres primeros quedan fuera del municipio, así que se
-- eliminan; la venta en la finca se queda, porque es la finca del productor, aquí mismo.
--
-- Se borran primero los precios de esos mercados. Hoy son solo de la carga de demostración
-- (datos-de-prueba.ps1), que es repetible: si alguien ya hubiera reportado precios reales en ellos,
-- habría que moverlos a otro mercado antes de correr esta migración.

DELETE FROM registro_precio WHERE id_mercado IN (5, 6, 7);
DELETE FROM mercado WHERE id_mercado IN (5, 6, 7);
