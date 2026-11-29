-- HU-12: precios que el celular guardó sin señal y manda cuando vuelve la conexión.
-- El celular le pone a cada precio una clave al guardarlo. Si la señal se cae después de que el
-- servidor guardó pero antes de que llegue la respuesta, el celular lo reenvía con la misma clave
-- y el servidor devuelve el que ya tenía en vez de guardarlo dos veces.
ALTER TABLE registro_precio ADD COLUMN clave_envio VARCHAR(36);
CREATE UNIQUE INDEX ux_registro_clave_envio ON registro_precio (id_usuario, clave_envio);
