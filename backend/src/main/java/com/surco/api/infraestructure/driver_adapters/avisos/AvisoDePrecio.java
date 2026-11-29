package com.surco.api.infraestructure.driver_adapters.avisos;

import java.util.List;
import java.util.Map;
import java.util.function.Function;

import com.surco.api.domain.model.catalogo.Catalogo;
import com.surco.api.domain.model.catalogo.Mercado;
import com.surco.api.domain.model.catalogo.Producto;
import com.surco.api.domain.model.catalogo.Unidad;
import com.surco.api.domain.model.precio.RegistroPrecio;

/**
 * El aviso ya redactado, antes de entregárselo a Firebase.
 *
 * <p>Se separa de {@link AvisadorFcm} para poder probar el texto que le llega al productor sin
 * necesidad de Firebase ni de internet.
 *
 * @param tema a quién va: todos los celulares que siguen ese producto
 * @param titulo el renglón grande de la notificación
 * @param cuerpo el renglón chico
 * @param datos lo que la aplicación lee para abrir el producto y para no avisarle a quien reportó
 */
public record AvisoDePrecio(String tema, String titulo, String cuerpo, Map<String, String> datos) {

    /**
     * El tema de Firebase al que se suscriben los celulares que siguen un producto.
     *
     * <p>Es la pieza que hace que el servidor no tenga que guardar quién sigue qué: el celular se
     * suscribe por su cuenta contra Google y aquí solo se publica "a quien siga el producto 7".
     * La app arma este mismo nombre (ver {@code avisos_de_precio.dart}): si uno de los dos cambia,
     * hay que cambiar el otro.
     *
     * @param idProducto producto seguido
     * @return el nombre del tema, con el formato que exige Firebase
     */
    public static String temaDe(Long idProducto) {
        return "producto-" + idProducto;
    }

    /**
     * Redacta el aviso de un precio recién reportado.
     *
     * @param registro el precio guardado
     * @param catalogo nombres de productos, mercados y unidades
     * @return el aviso, o null si el producto ya no está en el catálogo y no hay cómo redactarlo
     */
    public static AvisoDePrecio de(RegistroPrecio registro, Catalogo catalogo) {
        var producto = buscar(catalogo.productos(), Producto::id, registro.idProducto());
        if (producto == null) {
            return null;
        }
        var mercado = buscar(catalogo.mercados(), Mercado::id, registro.idMercado());
        var unidad = buscar(catalogo.unidades(), Unidad::id, registro.idUnidad());

        var donde = mercado != null ? " en " + mercado.nombre() : "";
        var porUnidad = unidad != null ? " por " + unidad.nombreSingular() : "";
        return new AvisoDePrecio(
            temaDe(registro.idProducto()),
            "Nuevo precio de " + producto.nombre().toLowerCase(),
            enPesos(registro.precio()) + porUnidad + donde,
            Map.of(
                "idProducto", String.valueOf(registro.idProducto()),
                // Quien reportó el precio no necesita que le avisen de su propio reporte.
                "idAutor", String.valueOf(registro.idUsuario())));
    }

    private static <T> T buscar(List<T> donde, Function<T, Long> id, Long buscado) {
        return donde.stream().filter(e -> buscado.equals(id.apply(e))).findFirst().orElse(null);
    }

    /** 95000 -&gt; "$95.000", como se ve en la aplicación. */
    static String enPesos(int valor) {
        var digitos = String.valueOf(valor);
        var texto = new StringBuilder("$");
        for (var i = 0; i < digitos.length(); i++) {
            if (i > 0 && (digitos.length() - i) % 3 == 0) {
                texto.append('.');
            }
            texto.append(digitos.charAt(i));
        }
        return texto.toString();
    }
}
