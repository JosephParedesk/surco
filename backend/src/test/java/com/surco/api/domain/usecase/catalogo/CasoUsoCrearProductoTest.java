package com.surco.api.domain.usecase.catalogo;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.List;
import java.util.Map;
import java.util.Optional;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Captor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.surco.api.domain.model.catalogo.Catalogo;
import com.surco.api.domain.model.catalogo.Producto;
import com.surco.api.domain.model.catalogo.gateways.RepositorioCatalogo;
import com.surco.api.domain.model.exception.ReglaNegocioException;
import com.surco.api.domain.model.usuario.Usuario;

@ExtendWith(MockitoExtension.class)
@DisplayName("CasoUsoCrearProducto (HU-14)")
class CasoUsoCrearProductoTest {

    private static final Usuario EFRAIN = new Usuario(7L, "Don Efraín", "3001234567");

    @Mock
    RepositorioCatalogo catalogo;

    @InjectMocks
    CasoUsoCrearProducto casoUso;

    @Captor
    ArgumentCaptor<Producto> guardado;

    @Test
    @DisplayName("crea el producto con el emoji sugerido y deja registrado quién lo agregó")
    void creaProductoNuevo() {
        when(catalogo.buscarProductoPorNombreNormalizado("papa criolla")).thenReturn(Optional.empty());
        when(catalogo.consultar())
            .thenReturn(new Catalogo(List.of(), List.of(), List.of(), List.of(), Map.of("papa", "🥔")));
        when(catalogo.emojiDeCategoria(1L)).thenReturn(Optional.of("🥬"));
        when(catalogo.guardarProducto(any())).thenAnswer(inv -> inv.getArgument(0));

        var creado = casoUso.ejecutar("  Papa criolla ", 1L, 4L, null, EFRAIN);

        verify(catalogo).guardarProducto(guardado.capture());
        assertThat(guardado.getValue().nombre()).isEqualTo("Papa criolla");
        assertThat(guardado.getValue().nombreNormalizado()).isEqualTo("papa criolla");
        assertThat(guardado.getValue().emoji()).isEqualTo("🥔");
        assertThat(guardado.getValue().creadoPor()).isEqualTo(7L);
        assertThat(creado.nombre()).isEqualTo("Papa criolla");
    }

    @Test
    @DisplayName("respeta el emoji que eligió el productor")
    void respetaElEmojiElegido() {
        when(catalogo.buscarProductoPorNombreNormalizado("uchuva")).thenReturn(Optional.empty());
        when(catalogo.guardarProducto(any())).thenAnswer(inv -> inv.getArgument(0));

        casoUso.ejecutar("Uchuva", 2L, 3L, "🍊", EFRAIN);

        verify(catalogo).guardarProducto(guardado.capture());
        assertThat(guardado.getValue().emoji()).isEqualTo("🍊");
        verify(catalogo, never()).consultar();
    }

    @Test
    @DisplayName("si ya existe uno con el mismo nombre (aunque escrito distinto) devuelve el existente")
    void noDuplicaProductos() {
        var papa = new Producto(1L, "Papa", "papa", "🥔", 1L, 4L, null);
        when(catalogo.buscarProductoPorNombreNormalizado("papa")).thenReturn(Optional.of(papa));

        var resultado = casoUso.ejecutar("PAPAS", 1L, 4L, null, EFRAIN);

        assertThat(resultado).isEqualTo(papa);
        verify(catalogo, never()).guardarProducto(any());
    }

    @Test
    @DisplayName("rechaza nombres demasiado cortos")
    void rechazaNombreCorto() {
        assertThatThrownBy(() -> casoUso.ejecutar("aa", 1L, 4L, null, EFRAIN))
            .isInstanceOfSatisfying(ReglaNegocioException.class,
                e -> assertThat(e.getTipo()).isEqualTo(ReglaNegocioException.Tipo.NOMBRE_PRODUCTO_INVALIDO));

        verify(catalogo, never()).guardarProducto(any());
    }
}
