<#
.SYNOPSIS
  Auditoría de rendimiento y estado de Windows:
  - SFC, DISM, CHKDSK (programado)
  - Info de sistema, disco, CPU, drivers
  - Informe HTML
  - Opcional: conversión a PDF usando Microsoft Edge (modo headless)

.PARAMETER OutputFolder
  Carpeta donde se guardarán logs e informes.

.PARAMETER RunChkDsk
  Incluye programación de CHKDSK /F /R en la unidad del sistema (requiere reinicio).

.PARAMETER GeneratePdf
  Convierte el informe HTML a PDF usando Microsoft Edge.
#>

param(
    [string]$OutputFolder = "C:\Auditoria_Rendimiento",
    [switch]$RunChkDsk,
    [switch]$GeneratePdf
)

# --- 1. Preparar entorno ------------------------------------------------------

Write-Host "Creando carpeta de salida en $OutputFolder..." -ForegroundColor Cyan

try {
    # Verificar si la carpeta existe, si no, crearla
    if (-not (Test-Path $OutputFolder)) {
        New-Item -ItemType Directory -Path $OutputFolder -Force -ErrorAction Stop | Out-Null
        Write-Host "Carpeta creada: $OutputFolder" -ForegroundColor Green
    } else {
        Write-Host "La carpeta ya existe: $OutputFolder" -ForegroundColor Yellow
    }
} catch {
    Write-Host "ERROR: No se pudo crear la carpeta $OutputFolder. Error: $_" -ForegroundColor Red
    Write-Host "Intentando crear en una ubicación alternativa..." -ForegroundColor Yellow
    
    # Intentar crear en Documents del usuario actual
    $userDocuments = [Environment]::GetFolderPath("MyDocuments")
    $OutputFolder = Join-Path $userDocuments "Auditoria_Rendimiento"
    New-Item -ItemType Directory -Path $OutputFolder -Force | Out-Null
    Write-Host "Usando ubicación alternativa: $OutputFolder" -ForegroundColor Yellow
}

$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$logFolder = Join-Path $OutputFolder "logs_$timestamp"
$reportHtml = Join-Path $OutputFolder "Informe_Rendimiento_$timestamp.html"
$reportPdf = Join-Path $OutputFolder "Informe_Rendimiento_$timestamp.pdf"

Write-Host "Creando carpeta de logs: $logFolder" -ForegroundColor Cyan
try {
    New-Item -ItemType Directory -Path $logFolder -Force -ErrorAction Stop | Out-Null
    Write-Host "Carpeta de logs creada exitosamente." -ForegroundColor Green
} catch {
    Write-Host "ERROR: No se pudo crear la carpeta de logs. Error: $_" -ForegroundColor Red
    exit 1
}

# Función auxiliar para ejecutar comandos y guardar salida
function Invoke-LoggedCommand {
    param(
        [Parameter(Mandatory=$true)][string]$Command,
        [Parameter(Mandatory=$true)][string]$LogFile
    )

    Write-Host "Ejecutando: $Command" -ForegroundColor Yellow
    Write-Host "Guardando salida en: $LogFile" -ForegroundColor DarkYellow
    
    try {
        # Ejecutar comando y capturar salida
        $output = cmd.exe /c "$Command" 2>&1
        $output | Out-File -FilePath $LogFile -Encoding UTF8
        Write-Host "Completado: $Command" -ForegroundColor Green
    } catch {
        "ERROR ejecutando '$Command': $_" | Out-File -FilePath $LogFile -Encoding UTF8
        Write-Host "Error ejecutando $Command : $_" -ForegroundColor Red
    }
}

# --- 2. Pruebas de integridad del sistema ------------------------------------

Write-Host "`n=== PRUEBAS DE SISTEMA ===" -ForegroundColor Green

# SFC
$sfcLog = Join-Path $logFolder "sfc_scannow.txt"
Write-Host "Ejecutando SFC /scannow..." -ForegroundColor Cyan
Invoke-LoggedCommand -Command "sfc /scannow" -LogFile $sfcLog

# DISM
$dismLog = Join-Path $logFolder "dism_restorehealth.txt"
Write-Host "Ejecutando DISM /Online /Cleanup-Image /RestoreHealth..." -ForegroundColor Cyan
Invoke-LoggedCommand -Command "DISM /Online /Cleanup-Image /RestoreHealth" -LogFile $dismLog

# CHKDSK (opcional, programado al reinicio)
if ($RunChkDsk) {
    $chkdskLog = Join-Path $logFolder "chkdsk_systemdrive.txt"
    Write-Host "Programando CHKDSK..." -ForegroundColor Cyan
    try {
        $systemDrive = (Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Root -like "*:\" } | Select-Object -First 1).Root
        if ($systemDrive) {
            Invoke-LoggedCommand -Command "chkdsk $systemDrive /F /R" -LogFile $chkdskLog
            Write-Host "CHKDSK programado para ejecutarse en el próximo reinicio en $systemDrive" -ForegroundColor Yellow
        } else {
            Write-Host "No se pudo determinar la unidad del sistema." -ForegroundColor Red
        }
    } catch {
        Write-Host "Error al programar CHKDSK: $_" -ForegroundColor Red
    }
} else {
    Write-Host "CHKDSK no ejecutado (usa -RunChkDsk para incluirlo)." -ForegroundColor DarkYellow
}

# --- 3. Información de sistema y hardware ------------------------------------

Write-Host "`n=== INFORMACIÓN DE SISTEMA ===" -ForegroundColor Green

$systemInfoFile = Join-Path $logFolder "systeminfo.txt"
Write-Host "Recopilando información del sistema..." -ForegroundColor Cyan
Invoke-LoggedCommand -Command "systeminfo" -LogFile $systemInfoFile

$driversFile = Join-Path $logFolder "drivers.txt"
Write-Host "Recopilando información de drivers..." -ForegroundColor Cyan
Invoke-LoggedCommand -Command "driverquery /v" -LogFile $driversFile

Write-Host "Recopilando información de CPU y discos..." -ForegroundColor Cyan
try {
    $cpuLoad = Get-WmiObject Win32_Processor | Select-Object Name, LoadPercentage
    Write-Host "Información de CPU obtenida." -ForegroundColor Green
} catch {
    Write-Host "Error al obtener información de CPU: $_" -ForegroundColor Red
    $cpuLoad = $null
}

try {
    $disks = Get-WmiObject Win32_LogicalDisk -Filter "DriveType=3" | 
             Select-Object DeviceID, @{Name="SizeGB";Expression={[math]::Round($_.Size/1GB,2)}},
                           @{Name="FreeGB";Expression={[math]::Round($_.FreeSpace/1GB,2)}}
    Write-Host "Información de discos obtenida." -ForegroundColor Green
} catch {
    Write-Host "Error al obtener información de discos: $_" -ForegroundColor Red
    $disks = $null
}

# --- 4. Información de rendimiento actual ------------------------------------

Write-Host "`n=== RENDIMIENTO ACTUAL ===" -ForegroundColor Green

$processTopFile = Join-Path $logFolder "top_processes.txt"
Write-Host "Obteniendo procesos con mayor uso de CPU..." -ForegroundColor Cyan
try {
    Get-Process | Sort-Object CPU -Descending | Select-Object -First 30 `
        | Format-Table -AutoSize | Out-String | Out-File -FilePath $processTopFile -Encoding UTF8
    Write-Host "Información de procesos guardada en $processTopFile" -ForegroundColor Green
} catch {
    Write-Host "Error al obtener procesos: $_" -ForegroundColor Red
}

$servicesFile = Join-Path $logFolder "services_running.txt"
Write-Host "Obteniendo servicios en ejecución..." -ForegroundColor Cyan
try {
    Get-Service | Where-Object {$_.Status -eq "Running"} | 
        Sort-Object DisplayName | 
        Format-Table -AutoSize | Out-String | 
        Out-File -FilePath $servicesFile -Encoding UTF8
    Write-Host "Información de servicios guardada en $servicesFile" -ForegroundColor Green
} catch {
    Write-Host "Error al obtener servicios: $_" -ForegroundColor Red
}

# Eventos críticos recientes
$eventsFile = Join-Path $logFolder "eventos_criticos_sistema.txt"
Write-Host "Recopilando eventos críticos del sistema..." -ForegroundColor Cyan
try {
    Get-WinEvent -FilterHashtable @{LogName='System'; Level=1; StartTime=(Get-Date).AddDays(-3)} -ErrorAction SilentlyContinue |
        Select-Object TimeCreated, Id, LevelDisplayName, ProviderName, Message |
        Out-File -FilePath $eventsFile -Encoding UTF8
    Write-Host "Eventos críticos guardados en $eventsFile" -ForegroundColor Green
} catch {
    Write-Host "No se pudieron obtener eventos o no hay eventos críticos." -ForegroundColor Yellow
    "No se encontraron eventos críticos o hubo un error al consultarlos." | Out-File -FilePath $eventsFile -Encoding UTF8
}

# --- 5. Construir informe HTML -----------------------------------------------

Write-Host "`nGenerando informe HTML..." -ForegroundColor Cyan

# Cargar textos de logs para incrustarlos en el HTML
function Get-FileContentOrEmpty {
    param([string]$Path)
    if (Test-Path $Path) {
        try {
            return (Get-Content $Path -Raw -ErrorAction Stop)
        } catch {
            return "Error al leer archivo: $_"
        }
    } else {
        return "Archivo no encontrado: $Path"
    }
}

function Format-TextForHtml {
    param([string]$text)
    if (-not $text -or $text -eq "") { return "" }
    # Escapar caracteres especiales HTML
    $text = $text -replace '&', '&amp;'
    $text = $text -replace '<', '&lt;'
    $text = $text -replace '>', '&gt;'
    # Reemplazar espacios múltiples por &nbsp; (mantener formato)
    $text = $text -replace '  ', ' &nbsp;'
    # Reemplazar saltos de línea por <br>
    $text = $text -replace "`r`n", '<br>'
    $text = $text -replace "`n", '<br>'
    $text = $text -replace "`r", '<br>'
    return $text
}

# Convertir tablas a HTML
$cpuHtml = ""
if ($cpuLoad) {
    $cpuHtml = $cpuLoad | ConvertTo-Html -Fragment | Out-String
} else {
    $cpuHtml = "<p>No se pudo obtener información de la CPU.</p>"
}

$diskHtml = ""
if ($disks) {
    $diskHtml = $disks | ConvertTo-Html -Fragment | Out-String
} else {
    $diskHtml = "<p>No se pudo obtener información de los discos.</p>"
}

# Obtener contenido formateado
$procContent = Format-TextForHtml (Get-FileContentOrEmpty $processTopFile)
$servicesContent = Format-TextForHtml (Get-FileContentOrEmpty $servicesFile)
$eventsContent = Format-TextForHtml (Get-FileContentOrEmpty $eventsFile)
$sfcContent = Format-TextForHtml (Get-FileContentOrEmpty $sfcLog)
$dismContent = Format-TextForHtml (Get-FileContentOrEmpty $dismLog)
$systemInfoContent = Format-TextForHtml (Get-FileContentOrEmpty $systemInfoFile)
$driversContent = Format-TextForHtml (Get-FileContentOrEmpty $driversFile)

# Crear el contenido HTML usando una here-string con comillas simples
$htmlTemplate = @'
<!DOCTYPE html>
<html>
<head>
<meta charset='UTF-8'>
<title>Informe de Rendimiento - {0} - {1}</title>
<style>
body {{ font-family: Segoe UI, Arial, sans-serif; margin:20px; }}
h1 {{ color:#2c3e50; }}
h2 {{ color:#34495e; border-bottom:1px solid #ccc; padding-bottom:4px; }}
pre {{ background:#f4f4f4; padding:10px; border-radius:4px; white-space:pre-wrap; }}
table {{ border-collapse: collapse; width: 100%; margin-bottom:20px; }}
th, td {{ border:1px solid #ccc; padding:4px 6px; font-size:12px; }}
th {{ background:#eaeaea; }}
.section {{ margin-bottom:30px; }}
.note {{ font-size:11px; color:#7f8c8d; }}
</style>
</head>
<body>
<h1>Informe de Rendimiento de Windows</h1>
<p class='note'>Equipo: {0} &nbsp;|&nbsp; Fecha: {2}</p>
<p class='note'>Carpeta de logs: {12}\logs_{1}</p>

<div class='section'>
  <h2>Resumen de hardware y sistema</h2>
  {3}
  {4}
  <h3>systeminfo</h3>
  <pre>{5}</pre>
</div>

<div class='section'>
  <h2>Integridad del sistema</h2>
  <h3>SFC /SCANNOW</h3>
  <pre>{6}</pre>
  <h3>DISM /Online /Cleanup-Image /RestoreHealth</h3>
  <pre>{7}</pre>
  <p class='note'>Si se ha ejecutado CHKDSK, revisa el log en la carpeta de logs o el visor de eventos.</p>
</div>

<div class='section'>
  <h2>Procesos y servicios</h2>
  <h3>Top procesos por CPU</h3>
  <pre>{8}</pre>
  <h3>Servicios en ejecución</h3>
  <pre>{9}</pre>
</div>

<div class='section'>
  <h2>Eventos criticos recientes (Sistema)</h2>
  <pre>{10}</pre>
</div>

<div class='section'>
  <h2>Drivers instalados</h2>
  <pre>{11}</pre>
</div>


</body>
</html>
'@

# Reemplazar placeholders
try {
    $htmlContent = $htmlTemplate -f $env:COMPUTERNAME, $timestamp, (Get-Date), $cpuHtml, $diskHtml, $systemInfoContent, $sfcContent, $dismContent, $procContent, $servicesContent, $eventsContent, $driversContent, $OutputFolder
    
    # Guardar el archivo HTML
    $htmlContent | Out-File -FilePath $reportHtml -Encoding UTF8
    Write-Host "Informe HTML generado en: $reportHtml" -ForegroundColor Green
    
    # Verificar que el archivo se creó
    if (Test-Path $reportHtml) {
        $fileSize = (Get-Item $reportHtml).Length / 1KB
        Write-Host "Tamaño del informe: $([math]::Round($fileSize, 2)) KB" -ForegroundColor Green
    } else {
        Write-Host "ERROR: No se pudo crear el archivo HTML." -ForegroundColor Red
    }
} catch {
    Write-Host "ERROR al generar el informe HTML: $_" -ForegroundColor Red
}

# --- 6. Conversión a PDF usando Microsoft Edge (opcional) ---------------------

if ($GeneratePdf) {
    Write-Host "`nIntentando generar PDF con Microsoft Edge..." -ForegroundColor Cyan

    # Verificar que el HTML existe
    if (-not (Test-Path $reportHtml)) {
        Write-Host "ERROR: No se encontró el archivo HTML para convertir a PDF." -ForegroundColor Red
    } else {
        # Buscar ruta típica de Edge
        $edgePaths = @(
            "$Env:ProgramFiles (x86)\Microsoft\Edge\Application\msedge.exe",
            "$Env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
        )
        $edgeExe = $edgePaths | Where-Object { Test-Path $_ } | Select-Object -First 1

        if (-not $edgeExe) {
            Write-Host "No se encontro Microsoft Edge en las rutas estandar. PDF no generado." -ForegroundColor Red
        } else {
            try {
                $htmlUri = "file:///" + $reportHtml.Replace("\","/")
                $args = "--headless --disable-gpu --print-to-pdf=""$reportPdf"" ""$htmlUri"""
                Write-Host "Ejecutando: `"$edgeExe`" $args" -ForegroundColor Yellow
                
                $process = Start-Process -FilePath $edgeExe -ArgumentList $args -Wait -PassThru -NoNewWindow
                
                if (Test-Path $reportPdf) {
                    $pdfSize = (Get-Item $reportPdf).Length / 1KB
                    Write-Host "PDF generado en: $reportPdf" -ForegroundColor Green
                    Write-Host "Tamaño del PDF: $([math]::Round($pdfSize, 2)) KB" -ForegroundColor Green
                } else {
                    Write-Host "ERROR: No se pudo generar el archivo PDF." -ForegroundColor Red
                    Write-Host "Intenta ejecutar manualmente: `"$edgeExe`" $args" -ForegroundColor Yellow
                }
            } catch {
                Write-Host "Error al generar PDF: $_" -ForegroundColor Red
            }
        }
    }
} else {
    Write-Host "Conversion a PDF desactivada (usa -GeneratePdf para activarla)." -ForegroundColor DarkYellow
}

# --- 7. Resumen final --------------------------------------------------------

Write-Host "`n=== RESUMEN DE LA AUDITORIA ===" -ForegroundColor Green
Write-Host "Carpeta principal: $OutputFolder" -ForegroundColor Cyan
Write-Host "Carpeta de logs: $logFolder" -ForegroundColor Cyan

if (Test-Path $logFolder) {
    $logFiles = Get-ChildItem $logFolder -File
    Write-Host "Archivos de logs creados: $($logFiles.Count)" -ForegroundColor Cyan
    $logFiles | ForEach-Object { Write-Host "  - $($_.Name)" -ForegroundColor Gray }
}

Write-Host "Informe HTML: $reportHtml" -ForegroundColor Cyan
if (Test-Path $reportHtml) {
    Write-Host "  [✓] Archivo creado exitosamente" -ForegroundColor Green
} else {
    Write-Host "  [✗] Archivo NO creado" -ForegroundColor Red
}

if ($GeneratePdf -and (Test-Path $reportPdf)) {
    Write-Host "Informe PDF: $reportPdf" -ForegroundColor Cyan
    Write-Host "  [✓] Archivo creado exitosamente" -ForegroundColor Green
}

Write-Host "`nAuditoria completada." -ForegroundColor Green


# Para iniciar:
# Ejecutar como administrador
# Start-Process PowerShell -Verb RunAs -ArgumentList "-ExecutionPolicy Bypass -File `"C:\Scripts\auditoria-rendimiento.ps1`" -OutputFolder `"C:\Auditoria_Rendimiento`" -RunChkDsk -GeneratePdf"