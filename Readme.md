# Auditoría de Rendimiento y Estado de Windows

![PowerShell](https://img.shields.io/badge/PowerShell-5.1+-blue.svg)
![Windows](https://img.shields.io/badge/Windows-10%2F11%2FServer-green.svg)
![License](https://img.shields.io/badge/License-MIT-yellow.svg)

Script PowerShell para auditoría completa de sistemas Windows. Recopila información de hardware, verifica integridad del sistema (SFC/DISM), programa verificaciones de disco (CHKDSK) y genera informes en HTML/PDF.

## ✨ Características

- ✅ **Análisis de sistema**: CPU, memoria, discos, drivers
- ✅ **Verificación de integridad**: SFC /scannow y DISM
- ✅ **Programación de CHKDSK** (opcional, requiere reinicio)
- ✅ **Informes automáticos**: HTML y PDF (con Microsoft Edge)
- ✅ **Logs detallados**: Todos los resultados se guardan en logs
- ✅ **Configuración flexible**: Parámetros personalizables

## 📦 Instalación

### Método 1: Descarga directa
```powershell
# Descargar script
Invoke-WebRequest -Uri "https://github.com/MarioGarciach/auditoria-windows/blob/2072e6054878a28a8a82f8cd138e0c2e1e148df3/src/auditoria-rendimiento.ps1" -OutFile "auditoria.ps1"
```

### Método 2: Clonar repositorio
```powershell
git clone
https://github.com/MarioGarciach/auditoria-windows/blob/2072e6054878a28a8a82f8cd138e0c2e1e148df3/src/auditoria-rendimiento.ps1.git
cd auditoria-windows
```

## 🚀 Uso

### Ejecución básica
```powershell
# Ejecutar con PowerShell (como administrador)
.\src\auditoria-rendimiento.ps1
```

### Ejecución con todas las opciones
```powershell
.\src\auditoria-rendimiento.ps1 `
    -OutputFolder "C:\Auditoria" `
    -RunChkDsk `
    -GeneratePdf
```

### Parámetros disponibles

| Parámetro      | Descripción                                | Valor por defecto       |
|----------------|--------------------------------------------|-------------------------|
| `-OutputFolder`| Carpeta de salida                         | `C:\Auditoria_Rendimiento` |
| `-RunChkDsk`   | Programar CHKDSK en próximo reinicio       | `$false`                |
| `-GeneratePdf` | Generar PDF además de HTML                | `$false`                |

## 📄 Ejemplo de salida

El script genera:

- Carpeta de logs con todos los resultados en texto.
- Informe HTML con resumen completo.
- Informe PDF (opcional).

Ejemplo de informe HTML:  
![Ejemplo de informe](https://docs/images/report-example.png)

## 🛠 Requisitos

- Windows 10, 11 o Windows Server 2016+.
- PowerShell 5.1 o superior.
- Microsoft Edge (para generación de PDF).
- Permisos de administrador (recomendado).

## 📋 Lo que se audita

1. **Sistema e Hardware**
     - Información del sistema (`systeminfo`).
     - CPU y uso actual.
     - Discos y espacio disponible.
     - Drivers instalados.

2. **Integridad del Sistema**
     - SFC (System File Checker).
     - DISM (Deployment Image Servicing and Management).
     - CHKDSK (programado si se solicita).

3. **Rendimiento Actual**
     - Top 30 procesos por uso de CPU.
     - Servicios en ejecución.
     - Eventos críticos del sistema (últimos 3 días).

## 🔧 Desarrollo

### Estructura del proyecto
```
auditoria-windows/
├── src/          # Código fuente principal
├── docs/         # Documentación
├── examples/     # Ejemplos de uso
└── tests/        # Pruebas
```

### Contribuir

1. Haz fork del proyecto.
2. Crea una rama (`git checkout -b feature/nueva-funcionalidad`).
3. Haz commit de tus cambios (`git commit -m 'Añadir nueva funcionalidad'`).
4. Push a la rama (`git push origin feature/nueva-funcionalidad`).
5. Abre un Pull Request.

## 📄 Licencia

Este proyecto está bajo la licencia MIT. Ver [LICENSE](LICENSE) para más detalles.

## ⭐ Reconocimientos

- Iconos por [Shields.io](https://shields.io/).
- Plantilla de informe inspirada en best practices de PowerShell.
- Comunidad de sysadmins de Reddit y StackOverflow.

## 🤝 Contacto

Mario - [@MarioGarciach](https://github.com/MarioGarciach)  
Enlace del proyecto: [auditoria-windows](https://github.com/tuusuario/auditoria-windows)


