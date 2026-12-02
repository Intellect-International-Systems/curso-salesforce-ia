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

## Tests

- Asserts de negocio; 5 casos mínimos
- Sin SeeAllData; CMDT se lee

## Formato de respuesta

- Resumen · cambios · riesgos · cómo validarlo

## Recordatorio permanente

- Generado por IA: requiere revisión humana
