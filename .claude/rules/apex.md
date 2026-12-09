---
paths:
  - "force-app/**/classes/**"
  - "force-app/**/triggers/**"
---

# Reglas de Apex

## Arquitectura

- Trigger → handler → servicio; el trigger no tiene lógica
- Sin SOQL ni DML en loops; todo pensado para 200 registros
- Custom Metadata con `getAll()` / `getInstance()`, no con SOQL
- Update: solo si cambió el dato
- `with sharing` por defecto; `WITH USER_MODE` con criterio. Si se usa modo sistema, justificarlo en un comentario
- Nada de IDs, URLs ni textos de negocio en el código: Custom Labels o Custom Metadata

## Despliegue

- Código: deploy con `--test-level RunSpecifiedTests` y los tests de las clases tocadas

## Tests

- Asserts de negocio (qué debía pasar), no solo cobertura; 5 casos mínimos
- Sin `SeeAllData`; el Custom Metadata se lee, no se inventa
- Un caso con 200 registros
- Datos reales (insert + SOQL), no solo registros armados en memoria
