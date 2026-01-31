# Guía de Instalación

Esta guía detalla los pasos necesarios para instalar y configurar el proyecto.

## Requisitos Previos

### 1. Sistema Operativo
- **Windows 10** (versión 1607 o superior)
- **Windows 11**
- **Windows Server 2016** o superior

### 2. PowerShell
- **PowerShell 5.1** o superior
- Verifica la versión ejecutando:
    ```powershell
    $PSVersionTable.PSVersion
    ```

### 3. Permisos
- Ejecutar PowerShell como administrador (recomendado).
- Asegúrate de tener permisos de lectura/escritura en las carpetas de destino.

---

## Métodos de Instalación

### Método A: Script Único
1. Descarga el archivo principal:
     ```powershell
     Invoke-WebRequest -Uri "URL_DEL_SCRIPT" -OutFile "auditoria.ps1"
     ```
2. Ejecuta el script con permisos elevados:
     ```powershell
     Start-Process PowerShell -Verb RunAs -ArgumentList "-File `"auditoria.ps1`""
     ```

### Método B: Módulo PowerShell (Avanzado)
1. Crea la carpeta del módulo:
     ```powershell
     New-Item -Path "$env:USERPROFILE\Documents\WindowsPowerShell\Modules\AuditoriaWindows" -ItemType Directory
     ```
2. Copia el script en la carpeta del módulo:
     ```powershell
     Copy-Item "auditoria-rendimiento.ps1" "$env:USERPROFILE\Documents\WindowsPowerShell\Modules\AuditoriaWindows"
     ```
3. Importa el módulo en PowerShell:
     ```powershell
     Import-Module AuditoriaWindows
     ```

---

## Notas Adicionales
- Asegúrate de que las políticas de ejecución de scripts en PowerShell permitan la ejecución de scripts no firmados. Puedes verificar y modificar esta configuración con:
    ```powershell
    Get-ExecutionPolicy
    Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
    ```
- Consulta la documentación oficial para más detalles.

---