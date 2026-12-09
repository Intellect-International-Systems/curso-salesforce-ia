---
paths:
  - "force-app/**/lwc/**"
---

# Reglas de Lightning Web Components

## Estructura y nombres

- Carpeta y archivos en camelCase; en el markup, kebab-case con prefijo `c-`
- Un componente = una responsabilidad; si pasa de unas 300 líneas, divídelo
- `isExposed` solo si el componente va en App Builder; declara `targets` explícitos

## Datos

- Primero Lightning Data Service (`lightning-record-form`, `getRecord`, `updateRecord`)
- Apex solo si LDS no alcanza; los métodos `@AuraEnabled(cacheable=true)` solo leen
- Apex con `with sharing` y `WITH USER_MODE` en SOQL
- No pongas IDs, URLs ni textos de negocio en el código: usa Custom Labels o CMDT
- Tras un DML, `refreshApex` o `notifyRecordUpdateAvailable`

## UI y accesibilidad

- Componentes base `lightning-*` y SLDS antes que HTML o CSS a medida
- Estados de carga, vacío y error
- Etiquetas y `alternative-text` en inputs e iconos
- Errores al usuario con `ShowToastEvent` y un mensaje legible

## Rendimiento y seguridad

- No llames a Apex dentro de un loop ni en `renderedCallback` sin una guarda
- Usa `lwc:ref` en vez de `querySelector` cuando aplique
- Nada de `innerHTML` con datos del usuario; Lightning Locker / LWS siempre activo

## Pruebas

- Cada componente lleva su test Jest en `__tests__/`
