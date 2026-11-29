package com.surco.api;

import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noClasses;
import static com.tngtech.archunit.library.Architectures.layeredArchitecture;

import com.tngtech.archunit.core.importer.ImportOption;
import com.tngtech.archunit.junit.AnalyzeClasses;
import com.tngtech.archunit.junit.ArchTest;
import com.tngtech.archunit.lang.ArchRule;

/** Verifica automáticamente las reglas de la arquitectura limpia en cada build. */
@AnalyzeClasses(packages = "com.surco.api", importOptions = ImportOption.DoNotIncludeTests.class)
class ArquitecturaTest {

    @ArchTest
    static final ArchRule capas = layeredArchitecture()
        .consideringOnlyDependenciesInLayers()
        .layer("Dominio").definedBy("..domain..")
        .layer("Aplicacion").definedBy("..application..")
        .layer("Infraestructura").definedBy("..infraestructure..")
        .whereLayer("Infraestructura").mayNotBeAccessedByAnyLayer()
        .whereLayer("Aplicacion").mayNotBeAccessedByAnyLayer()
        .whereLayer("Dominio").mayOnlyBeAccessedByLayers("Aplicacion", "Infraestructura");

    @ArchTest
    static final ArchRule dominioSinFrameworks = noClasses()
        .that().resideInAPackage("..domain..")
        .should().dependOnClassesThat().resideInAnyPackage("org.springframework..", "jakarta..")
        .because("el dominio es Java puro: no conoce Spring, JPA ni la base de datos");

    @ArchTest
    static final ArchRule casosDeUsoSoloUsanGateways = noClasses()
        .that().resideInAPackage("..domain.usecase..")
        .should().dependOnClassesThat().resideInAPackage("..infraestructure..")
        .because("los casos de uso hablan con el exterior solo a través de las interfaces gateways");
}
