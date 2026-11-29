# Carga datos de prueba para ver el tablero con forma mientras llega el piloto de verdad.
#
#   powershell -ExecutionPolicy Bypass -File datos-de-prueba.ps1
#
# Crea tres cuentas de demostración por la API (con contraseña aleatoria que no se guarda: solo
# sirven para firmar los reportes) e inserta precios de las últimas cinco semanas directamente en
# PostgreSQL, porque la API siempre fecha los precios en el momento en que se registran.
#
# NO son datos reales: los nombres llevan "(demo)" y los precios salen de una simulación con semilla
# fija, así que la carga es repetible. Para borrarlos:
#   DELETE FROM registro_precio WHERE id_usuario IN
#       (SELECT id_usuario FROM usuario WHERE nombre LIKE '%(demo)%');
#   DELETE FROM cuenta_acceso WHERE id_usuario IN (SELECT id_usuario FROM usuario WHERE nombre LIKE '%(demo)%');
#   DELETE FROM usuario WHERE nombre LIKE '%(demo)%';

param(
    [string]$Api = 'http://localhost:8081',
    [int]$Dias = 35
)

$ErrorActionPreference = 'Stop'

# PowerShell 5.1 decodifica la salida de un programa externo (aquí curl.exe) con la página de
# códigos del sistema, que no es UTF-8: sin esto, los productos con tilde del catálogo llegan
# partidos y el script los da por inexistentes. El BOM de este archivo cumple lo mismo para los
# textos que están escritos aquí adentro.
[Console]::OutputEncoding = [Text.Encoding]::UTF8

# Productos con su unidad habitual y un precio de referencia en pesos. Se nombran y no se numeran:
# los id los asigna la base de datos (V4 en adelante) y se resuelven del catálogo de la API, así
# que el script no se rompe si cambian ni si la comunidad crea productos nuevos.
#
# unidad: 1 kilo · 2 libra · 3 canastilla · 4 bulto · 5 arroba · 6 docena · 7 ramo
$productos = @(
    # Tubérculos, granos y café
    @{ nombre = 'Papa';            unidad = 4; base = 95000 },
    @{ nombre = 'Yuca';            unidad = 4; base = 70000 },
    @{ nombre = 'Arracacha';       unidad = 4; base = 110000 },
    @{ nombre = 'Café';            unidad = 5; base = 250000 },
    @{ nombre = 'Maíz';            unidad = 5; base = 60000 },
    @{ nombre = 'Mazorca';         unidad = 4; base = 60000 },
    @{ nombre = 'Frijol';          unidad = 5; base = 120000 },
    # Frutas
    @{ nombre = 'Mora';            unidad = 3; base = 42000 },
    @{ nombre = 'Fresa';           unidad = 3; base = 38000 },
    @{ nombre = 'Tomate de árbol'; unidad = 3; base = 35000 },
    @{ nombre = 'Mango';           unidad = 3; base = 40000 },
    @{ nombre = 'Aguacate';        unidad = 3; base = 60000 },
    @{ nombre = 'Banano';          unidad = 4; base = 45000 },
    @{ nombre = 'Curuba';          unidad = 3; base = 30000 },
    @{ nombre = 'Granadilla';      unidad = 3; base = 55000 },
    @{ nombre = 'Guayaba';         unidad = 3; base = 28000 },
    @{ nombre = 'Limón';           unidad = 3; base = 32000 },
    @{ nombre = 'Lulo';            unidad = 3; base = 48000 },
    @{ nombre = 'Mandarina';       unidad = 3; base = 35000 },
    @{ nombre = 'Maracuyá';        unidad = 3; base = 40000 },
    @{ nombre = 'Naranja';         unidad = 4; base = 60000 },
    @{ nombre = 'Papaya';          unidad = 1; base = 2500 },
    @{ nombre = 'Piña';            unidad = 3; base = 30000 },
    @{ nombre = 'Sandía';          unidad = 1; base = 2000 },
    @{ nombre = 'Uchuva';          unidad = 3; base = 45000 },
    # Hortalizas
    @{ nombre = 'Tomate';          unidad = 3; base = 45000 },
    @{ nombre = 'Cebolla';         unidad = 4; base = 30000 },
    @{ nombre = 'Zanahoria';       unidad = 4; base = 35000 },
    @{ nombre = 'Ahuyama';         unidad = 4; base = 50000 },
    @{ nombre = 'Ajo';             unidad = 1; base = 12000 },
    @{ nombre = 'Arveja';          unidad = 4; base = 120000 },
    @{ nombre = 'Berenjena';       unidad = 1; base = 4000 },
    @{ nombre = 'Brócoli';         unidad = 3; base = 25000 },
    @{ nombre = 'Champiñón';       unidad = 1; base = 14000 },
    @{ nombre = 'Cilantro';        unidad = 3; base = 18000 },
    @{ nombre = 'Espinaca';        unidad = 3; base = 20000 },
    @{ nombre = 'Habichuela';      unidad = 1; base = 4500 },
    @{ nombre = 'Lechuga';         unidad = 3; base = 22000 },
    @{ nombre = 'Pepino';          unidad = 3; base = 24000 },
    @{ nombre = 'Pimentón';        unidad = 3; base = 35000 },
    @{ nombre = 'Repollo';         unidad = 3; base = 20000 },
    # Flores
    @{ nombre = 'Hortensia';       unidad = 3; base = 20000 },
    @{ nombre = 'Rosa';            unidad = 7; base = 18000 },
    @{ nombre = 'Clavel';          unidad = 7; base = 7000 },
    @{ nombre = 'Astromelia';      unidad = 7; base = 8000 },
    @{ nombre = 'Crisantemo';      unidad = 7; base = 9000 },
    @{ nombre = 'Gerbera';         unidad = 7; base = 12000 },
    @{ nombre = 'Girasol';         unidad = 7; base = 15000 },
    @{ nombre = 'Lirio';           unidad = 7; base = 14000 },
    @{ nombre = 'Margarita';       unidad = 7; base = 6000 },
    # Otros cultivos
    @{ nombre = 'Caña de azúcar';  unidad = 4; base = 40000 }
)

# Los cinco puntos de venta de Valle Alto. Cada uno paga distinto: la finca y el acopio de la
# vereda por debajo, la central de abastos por encima.
$mercados = @(
    @{ id = 1; factor = 1.00 },   # Plaza de Mercado de Valle Alto
    @{ id = 2; factor = 0.97 },   # Mercado Campesino del Parque
    @{ id = 3; factor = 1.06 },   # Central de Abastos
    @{ id = 4; factor = 0.90 },   # Acopio de la vereda
    @{ id = 8; factor = 0.85 }    # Venta en la finca
)

$personas = @(
    @{ nombre = 'Rosa Delgado (demo)';     telefono = '3000000001' },
    @{ nombre = 'Efraín Castro (demo)';    telefono = '3000000002' },
    @{ nombre = 'Luz Marina Páez (demo)';  telefono = '3000000003' },
    @{ nombre = 'Jorge Ávila (demo)';      telefono = '3000000004' },
    @{ nombre = 'Marleny Rozo (demo)';     telefono = '3000000005' },
    @{ nombre = 'Hernando Pulido (demo)';  telefono = '3000000006' },
    @{ nombre = 'Blanca Nieto (demo)';     telefono = '3000000007' },
    @{ nombre = 'Gustavo Beltrán (demo)';  telefono = '3000000008' },
    @{ nombre = 'Omaira Cifuentes (demo)'; telefono = '3000000009' },
    @{ nombre = 'Arnulfo Garzón (demo)';   telefono = '3000000010' },
    @{ nombre = 'Yeimy Sastoque (demo)';   telefono = '3000000011' },
    @{ nombre = 'Álvaro Munévar (demo)';   telefono = '3000000012' }
)

function ClientePsql {
    $enPath = (Get-Command psql -ErrorAction SilentlyContinue).Source
    if ($enPath) { return $enPath }
    # El instalador de PostgreSQL en Windows no agrega psql al PATH.
    $instalado = Get-ChildItem 'C:\Program Files\PostgreSQL' -Recurse -Filter psql.exe -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1
    if (-not $instalado) { throw 'No se encontró el cliente psql.exe.' }
    return $instalado.FullName
}

function Psql([string]$sql) {
    # El SQL va por archivo y no por la tubería: así las tildes llegan en UTF-8 y no como "?".
    $archivo = [IO.Path]::GetTempFileName()
    [IO.File]::WriteAllText($archivo, $sql, (New-Object Text.UTF8Encoding $false))
    $env:PGPASSWORD = [Environment]::GetEnvironmentVariable('SPRING_DATASOURCE_PASSWORD')
    $env:PGCLIENTENCODING = 'UTF8'
    $usuario = [Environment]::GetEnvironmentVariable('SPRING_DATASOURCE_USERNAME')
    if (-not $usuario) { $usuario = 'surco_app' }
    try {
        & (ClientePsql) -U $usuario -h localhost -d surco -v ON_ERROR_STOP=1 `
            --quiet --no-align --tuples-only -f $archivo
    } finally {
        Remove-Item $archivo -ErrorAction SilentlyContinue
        $env:PGPASSWORD = $null
    }
}

# 1. Id de cada producto, según el catálogo que publica la API --------------
$catalogo = (& curl.exe -s "$Api/api/catalogo") | ConvertFrom-Json
if (-not $catalogo.productos) { throw "La API no respondió el catálogo. ¿Está corriendo en $Api?" }

$porNombre = @{}
foreach ($p in $catalogo.productos) { $porNombre[$p.nombre] = $p.id }

$conId = New-Object Collections.Generic.List[hashtable]
foreach ($producto in $productos) {
    if ($porNombre.ContainsKey($producto.nombre)) {
        $conId.Add(@{ id = $porNombre[$producto.nombre]; unidad = $producto.unidad; base = $producto.base;
                      nombre = $producto.nombre })
    } else {
        Write-Warning "No está en el catálogo: $($producto.nombre). Se omite."
    }
}
$productos = $conId

# 2. Cuentas de demostración ------------------------------------------------
$ids = @()
foreach ($persona in $personas) {
    $clave = -join ((48..57) + (97..122) | Get-Random -Count 20 | ForEach-Object { [char]$_ })
    # autorizaDatos: la API no crea cuentas sin autorizacion de tratamiento de datos (HU-09).
    $cuerpo = @{ nombre = $persona.nombre; telefono = $persona.telefono; clave = $clave
                 autorizaDatos = $true } | ConvertTo-Json -Compress
    # También por archivo UTF-8: por la tubería las tildes del nombre llegan rotas al servidor.
    $peticion = [IO.Path]::GetTempFileName()
    [IO.File]::WriteAllText($peticion, $cuerpo, (New-Object Text.UTF8Encoding $false))
    $respuesta = & curl.exe -s -X POST "$Api/api/auth/registro" -H 'Content-Type: application/json; charset=utf-8' --data-binary "@$peticion"
    Remove-Item $peticion -ErrorAction SilentlyContinue
    $json = $respuesta | ConvertFrom-Json
    if ($json.usuario) {
        $ids += $json.usuario.id
        Write-Host "Cuenta creada: $($persona.nombre)"
    } else {
        # Ya existía de una carga anterior: se recupera su id de la base.
        $existente = (Psql "SELECT id_usuario FROM usuario WHERE telefono = '$($persona.telefono)';") |
            Select-Object -Last 1
        $ids += [int]$existente
        Write-Host "Cuenta ya existía: $($persona.nombre)"
    }
}

# 3. Precios de las últimas semanas ----------------------------------------
#
# El tamaño apunta a unos 500 precios, que es cuanto devuelve GET /api/precios: generar más
# llenaría la base de datos de filas que ni la app ni el tablero alcanzarían a mostrar.
Get-Random -SetSeed 2026 | Out-Null   # misma simulación en cada corrida
$hoy = (Get-Date).Date
$filas = New-Object Collections.Generic.List[string]
$anterior = @{}

foreach ($dia in ($Dias - 1)..0) {
    $fecha = $hoy.AddDays(-$dia)
    foreach ($producto in $productos) {
        # No todos los días hay reporte de todo: así se ve la actividad real de una comunidad.
        if ((Get-Random -Minimum 0 -Maximum 100) -lt 72) { continue }
        foreach ($mercado in $mercados) {
            if ((Get-Random -Minimum 0 -Maximum 100) -lt 80) { continue }

            $tendenciaMes = 1 + (($Dias - $dia) / $Dias) * 0.12          # leve alza en el mes
            $ruido = 1 + ((Get-Random -Minimum -70 -Maximum 70) / 1000)  # ±7 % por día
            $precio = [int][Math]::Round($producto.base * $mercado.factor * $tendenciaMes * $ruido / 500) * 500

            # Un par de precios disparatados a propósito: el tablero debe marcarlos como atípicos.
            if ((Get-Random -Minimum 0 -Maximum 1000) -lt 8) { $precio = [int]($precio * 2.4) }

            $clave = "$($producto.id)-$($mercado.id)-$($producto.unidad)"
            $previo = $anterior[$clave]
            $tendencia = if ($null -eq $previo) { 'IGUAL' }
                         elseif ($precio -gt $previo) { 'SUBE' }
                         elseif ($precio -lt $previo) { 'BAJA' }
                         else { 'IGUAL' }
            $anterior[$clave] = $precio

            $usuario = $ids[(Get-Random -Minimum 0 -Maximum $ids.Count)]
            $hora = Get-Random -Minimum 6 -Maximum 17
            $minuto = Get-Random -Minimum 0 -Maximum 59
            $momento = $fecha.AddHours($hora).AddMinutes($minuto).ToUniversalTime().ToString('yyyy-MM-dd HH:mm:ss')
            $filas.Add("($($producto.id), $($mercado.id), $usuario, $($producto.unidad), $precio, '$tendencia', '$momento')")
        }
    }
}

$sql = "INSERT INTO registro_precio (id_producto, id_mercado, id_usuario, id_unidad, precio, tendencia, fecha_registro) VALUES`n" +
       ($filas -join ",`n") + ";"
Psql $sql | Out-Null

Write-Host ''
Write-Host "Se cargaron $($filas.Count) precios de los últimos $Dias días, de $($productos.Count) productos en $($mercados.Count) mercados, reportados por $($personas.Count) personas."
Write-Host 'Recargue el tablero para verlos.'
