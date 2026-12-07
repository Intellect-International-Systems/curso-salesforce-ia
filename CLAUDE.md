## Contexto del proyecto

- SFDX · solo la org por defecto · respuestas en español

## Antes de crear cualquier metadata

- DETENTE y pregunta la convención de nombres
- Más de un archivo: plan primero y espera aprobación
- Cambiable sin desarrollo: Custom Metadata Type
- Cada requerimiento nuevo debes crear una nueva rama desde Main.

## Metadata y despliegue

- Todo cambio se agrega a manifest/package.xml
- Deploy solo con --manifest manifest/package.xml
- Muestra el comando y espera mi confirmación
- Reporta el resultado real del comando
- Campo nuevo: al permission set del proyecto

## Reglas de Apex

- Trigger → handler → servicio
- Sin SOQL ni DML en loops; 200 registros
- Custom Metadata con getAll() / getInstance()
- Update: solo si cambió el dato
- with sharing; USER_MODE con criterio
- Código: deploy con RunSpecifiedTests

## Tests

- Asserts de negocio; 5 casos mínimos
- Sin SeeAllData; CMDT se lee

## Lightning Web Components

### Estructura y nombres

- Carpeta y archivos en camelCase; en el markup, kebab-case con prefijo `c-`
- Un componente = una responsabilidad; si pasa de unas 300 líneas, divídelo
- `isExposed` solo si el componente va en App Builder; declara `targets` explícitos

### Datos LWC

- Primero Lightning Data Service (`lightning-record-form`, `getRecord`, `updateRecord`)
- Apex solo si LDS no alcanza; los métodos `@AuraEnabled(cacheable=true)` solo leen
- Apex con `with sharing` y `WITH USER_MODE` en SOQL
- No pongas IDs, URLs ni textos de negocio en el código: usa Custom Labels o CMDT
- Tras un DML, `refreshApex` o `notifyRecordUpdateAvailable`

### UI y accesibilidad

- Componentes base `lightning-*` y SLDS antes que HTML o CSS a medida
- Etiquetas y `alternative-text` en inputs e iconos
- Errores al usuario con `ShowToastEvent` y un mensaje legible

### Rendimiento y seguridad

- No llames a Apex dentro de un loop ni en `renderedCallback` sin una guarda
- Usa `lwc:ref` en vez de `querySelector` cuando aplique
- Nada de `innerHTML` con datos del usuario; Lightning Locker / LWS siempre activo

### Pruebas

- Cada componente lleva su test Jest en `__tests__/`

## Flow

- Pregunta al usuario si quiere una guia paso a paso para crear el flow o si creas el xml completo
- Pregunta lo que no está precisado
- Justifica el tipo de Flow
- Valores en Custom Metadata
- Sin datos dentro de loops
- Fault path en cada elemento
- Criterios, recursión y choques

## Formato de respuesta

- Resumen · cambios · riesgos · cómo validarlo

## Documentación

- Si piden documentar (clase, trigger, LWC, Flow, OmniStudio o funcionalidad completa) o diagramar componentes: usa la skill documentar-salesforce
- Documentar no modifica metadata ni despliega

## Recordatorio permanente

- Generado por IA: requiere revisión humana
