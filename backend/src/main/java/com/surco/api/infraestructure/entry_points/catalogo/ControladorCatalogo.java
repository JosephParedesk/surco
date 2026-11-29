package com.surco.api.infraestructure.entry_points.catalogo;

import java.util.List;
import java.util.Map;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.surco.api.domain.model.catalogo.Producto;
import com.surco.api.domain.usecase.catalogo.CasoUsoConsultarCatalogo;
import com.surco.api.domain.usecase.catalogo.CasoUsoCrearProducto;
import com.surco.api.infraestructure.openapi.ConfiguracionOpenApi;
import com.surco.api.infraestructure.entry_points.AutorDelToken;

/** Catálogo compartido: productos, categorías, mercados y unidades (HU-14). */
@Tag(name = "Catálogo", description = "Consultar el catálogo y agregar productos (HU-14)")
@RestController
@RequestMapping("/api")
class ControladorCatalogo {

    private final CasoUsoConsultarCatalogo consultarCatalogo;
    private final CasoUsoCrearProducto crearProducto;

    ControladorCatalogo(CasoUsoConsultarCatalogo consultarCatalogo, CasoUsoCrearProducto crearProducto) {
        this.consultarCatalogo = consultarCatalogo;
        this.crearProducto = crearProducto;
    }

    record NuevoProductoRequest(
            @NotBlank(message = "Escriba el nombre del producto.")
            @Size(max = 60, message = "El nombre del producto es muy largo.") String nombre,
            @NotNull(message = "Elija la categoría.") Long categoriaId,
            @NotNull(message = "Elija la unidad en que suele venderse.") Long unidadDefectoId,
            @Size(max = 16, message = "El emoji no es válido.") String emoji) {
    }

    record ProductoResponse(Long id, String nombre, String emoji, Long categoriaId, Long unidadDefectoId,
            Long creadoPor) {
    }

    record CategoriaResponse(Long id, String nombre, String emoji) {
    }

    record UnidadResponse(Long id, String singular, String plural) {
    }

    record MercadoResponse(Long id, String nombre, String direccion) {
    }

    record CatalogoResponse(List<CategoriaResponse> categorias, List<UnidadResponse> unidades,
            List<MercadoResponse> mercados, List<ProductoResponse> productos, Map<String, String> palabrasEmoji) {
    }

    @Operation(summary = "Consultar el catálogo (no requiere sesión)",
        description = "Categorías, unidades, mercados y productos, incluidos los que agregó la comunidad. "
            + "Incluye las palabras con las que la app sugiere el emoji de un producto nuevo.")
    @ApiResponse(responseCode = "200", description = "Catálogo completo")
    @GetMapping("/catalogo")
    CatalogoResponse catalogo() {
        var catalogo = consultarCatalogo.ejecutar();
        return new CatalogoResponse(
            catalogo.categorias().stream().map(c -> new CategoriaResponse(c.id(), c.nombre(), c.emoji())).toList(),
            catalogo.unidades().stream()
                .map(u -> new UnidadResponse(u.id(), u.nombreSingular(), u.nombrePlural())).toList(),
            catalogo.mercados().stream()
                .map(m -> new MercadoResponse(m.id(), m.nombre(), m.direccion())).toList(),
            catalogo.productos().stream().map(ControladorCatalogo::respuesta).toList(),
            catalogo.palabrasEmoji());
    }

    @Operation(summary = "Agregar un producto (requiere sesión)",
        description = "Cualquier productor con cuenta puede agregar un producto que no esté en la lista. "
            + "Si ya existe uno con el mismo nombre (sin tildes, en singular), devuelve el que ya estaba en vez de "
            + "crear un duplicado. Si no se envía emoji, el servidor lo sugiere a partir del nombre.",
        security = @SecurityRequirement(name = ConfiguracionOpenApi.TOKEN))
    @ApiResponses({
        @ApiResponse(responseCode = "201", description = "Producto creado, o el que ya existía con ese nombre"),
        @ApiResponse(responseCode = "400", description = "Nombre inválido, o categoría/unidad inexistente"),
        @ApiResponse(responseCode = "401", description = "Falta el token o ya venció")})
    @PostMapping("/productos")
    @ResponseStatus(HttpStatus.CREATED)
    ProductoResponse crear(@Valid @RequestBody NuevoProductoRequest peticion, @AuthenticationPrincipal Jwt jwt) {
        var autor = AutorDelToken.de(jwt);
        return respuesta(crearProducto.ejecutar(peticion.nombre(), peticion.categoriaId(), peticion.unidadDefectoId(),
            peticion.emoji(), autor));
    }

    private static ProductoResponse respuesta(Producto p) {
        return new ProductoResponse(p.id(), p.nombre(), p.emoji(), p.idCategoria(), p.idUnidadDefecto(), p.creadoPor());
    }
}
