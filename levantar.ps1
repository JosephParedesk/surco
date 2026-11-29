# Levanta todo Surco de una sola vez: PostgreSQL, la API y el tablero web.
#
#   powershell -ExecutionPolicy Bypass -File levantar.ps1
#
# Cada servicio queda en su propia ventana; se cierra con Ctrl+C en esa ventana.
# Las claves NO van aquí: se leen de las variables de entorno del usuario
# (SPRING_DATASOURCE_USERNAME, SPRING_DATASOURCE_PASSWORD, APP_JWT_SECRETO).

param(
    [int]$PuertoApi = 8081,
    [int]$PuertoWeb = 8090,
    # Navegador donde se abre el tablero: edge, chrome o web-server (sin abrir navegador).
    [string]$Navegador = 'edge'
)

$ErrorActionPreference = 'Stop'
$raiz = $PSScriptRoot

# Se comprueba el puerto y no la dirección web: Invoke-WebRequest pasa por el proxy del sistema y
# daba por caído un servidor que estaba respondiendo. El puerto solo se abre cuando el servidor está listo.
function Esperar([int]$puerto, [string]$que, [int]$segundos = 300) {
    Write-Host "Esperando $que..." -NoNewline
    for ($i = 0; $i -lt $segundos; $i++) {
        $cliente = New-Object Net.Sockets.TcpClient
        try {
            $cliente.Connect('127.0.0.1', $puerto)
            Write-Host " listo."
            return $true
        } catch {
            Start-Sleep -Seconds 1
            if ($i % 5 -eq 0) { Write-Host '.' -NoNewline }
        } finally {
            $cliente.Dispose()
        }
    }
    Write-Host " no respondió; revise la ventana correspondiente."
    return $false
}

# Antes de arrancar se cierra lo que haya quedado corriendo de una vez anterior: si el puerto está
# ocupado, el servicio nuevo no arranca y el error no siempre es evidente.
function Liberar([int]$puerto, [string]$que) {
    $duenos = Get-NetTCPConnection -LocalPort $puerto -State Listen -ErrorAction SilentlyContinue |
        Select-Object -ExpandProperty OwningProcess -Unique
    if (-not $duenos) { return }
    foreach ($id in $duenos) {
        # Se cierra también el árbol de procesos: Maven y Flutter arrancan hijos (java, dart, cmd).
        $hijos = Get-CimInstance Win32_Process -Filter "ParentProcessId = $id" -ErrorAction SilentlyContinue
        foreach ($hijo in $hijos) { Stop-Process -Id $hijo.ProcessId -Force -ErrorAction SilentlyContinue }
        Stop-Process -Id $id -Force -ErrorAction SilentlyContinue
    }
    Write-Host "Se cerró lo que estaba usando $que (puerto $puerto)."
    Start-Sleep -Seconds 2
}

# 0. Liberar lo de la corrida anterior --------------------------------------
Liberar $PuertoApi 'la API'
Liberar $PuertoWeb 'el tablero web'
# Ventanas de Maven o Flutter que quedaron abiertas aunque ya no tengan el puerto.
Get-CimInstance Win32_Process |
    Where-Object { $_.CommandLine -match 'spring-boot:run|flutter(\.bat)? run' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

# 1. PostgreSQL -------------------------------------------------------------
# El servicio se llama postgresql-x64-<version>, asi que se busca por patron.
$postgres = Get-Service -Name 'postgresql*' -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $postgres) {
    Write-Warning 'No se encontró el servicio de PostgreSQL. Inícielo a mano antes de seguir.'
} elseif ($postgres.Status -ne 'Running') {
    Write-Host 'Iniciando PostgreSQL...'
    try { Start-Service $postgres.Name } catch { Write-Warning 'No se pudo iniciar PostgreSQL (requiere permisos de administrador).' }
} else {
    Write-Host 'PostgreSQL ya está corriendo.'
}

# 2. Variables de entorno ---------------------------------------------------
foreach ($nombre in 'SPRING_DATASOURCE_USERNAME', 'SPRING_DATASOURCE_PASSWORD', 'APP_JWT_SECRETO') {
    if (-not [Environment]::GetEnvironmentVariable($nombre)) {
        Write-Warning "Falta la variable de entorno $nombre; la API puede no arrancar."
    }
}

# 3. API Spring Boot --------------------------------------------------------
Write-Host "Arrancando la API en el puerto $PuertoApi..."
Start-Process powershell -ArgumentList '-NoExit', '-Command', "cd '$raiz\backend'; .\mvnw.cmd spring-boot:run"
$apiLista = Esperar $PuertoApi 'la API'

# 4. Tablero web (Flutter) --------------------------------------------------
# Flutter abre el navegador solo y queda conectado: se puede recargar con "R" en esa ventana.
Write-Host "Arrancando el tablero web en $Navegador, puerto $PuertoWeb..."
Start-Process powershell -ArgumentList '-NoExit', '-Command', "cd '$raiz\tablero'; flutter run -d $Navegador --web-port $PuertoWeb"
$webLista = Esperar $PuertoWeb 'el tablero web'

Write-Host ''
Write-Host 'Resumen:'
Write-Host "  API .......... http://localhost:$PuertoApi/api/precios   $(if ($apiLista) { 'OK' } else { 'revisar' })"
Write-Host "  Swagger ...... http://localhost:$PuertoApi/swagger-ui.html"
Write-Host "  Tablero web .. http://localhost:$PuertoWeb                $(if ($webLista) { 'OK' } else { 'revisar' })"
Write-Host ''
Write-Host 'Para apagar todo: Ctrl+C en cada ventana.'
