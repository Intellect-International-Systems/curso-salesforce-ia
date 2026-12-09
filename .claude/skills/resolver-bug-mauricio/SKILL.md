---
name: resolver-bug-mauricio
description: Implementa en el proyecto SFDX un plan de corrección de bug ya aprobado (docs/bugs/<CLAVE>-plan.md, generado por la skill analizar-bug). Aplica el cambio y los tests, arma el paquete manifest/bugs/<CLAVE>.xml y muestra el comando de deploy esperando confirmación.
argument-hint: <ruta-del-plan>
disable-model-invocation: true
---

# Resolver bug de Salesforce

Entrada: `$ARGUMENTS` → ruta del plan aprobado (`docs/bugs/<CLAVE>-plan.md`).
Si no la recibes o el archivo no existe, detente y pídela.

**Reglas**

- Implementa **solo** lo que dice el plan. Si algo del plan no cuadra con el código, detente y reporta; no improvises.
- Sigue el `CLAUDE.md` del proyecto: trigger → handler → servicio; sin SOQL ni DML en loops; 200 registros; update solo si cambió el dato; `with sharing`; Custom Metadata con `getAll()` / `getInstance()`.
- Tests: asserts de negocio, mínimo 5 casos, sin `SeeAllData`, el CMDT se lee. Incluye el caso que reproduce el bug.
- Todo archivo nuevo o tocado va en un paquete propio del ticket: `manifest/bugs/<CLAVE>.xml`.
  **Excepción explícita al CLAUDE.md** («Todo cambio a manifest/package.xml» / «Deploy solo con manifest/package.xml»): en correcciones de bug el paquete y el deploy son los del ticket. No toques `manifest/package.xml` salvo que el fix cree un componente nuevo (entonces agrégalo también allí).
- No hagas `git commit` ni `git push`. El deploy solo tras confirmación explícita.

## Paso 1 — Preparar

1. Lee el plan completo y los archivos que menciona.
2. Rama: si estás en `main`, crea `bugfix/<CLAVE>` desde `main`. Si ya estás en la rama del bug, sigue en ella.
3. Muestra en 3-5 líneas lo que vas a cambiar.

## Paso 2 — Corregir

Aplica los cambios de la tabla «Cambios propuestos» del plan, uno por uno.

## Paso 3 — Tests

Agrega o actualiza los tests de la sección «Tests» del plan. Primero el que reproduce el bug con datos reales (insert + SOQL), no armados en memoria.

## Paso 4 — Paquete del ticket y revisión

1. Crea (o actualiza) `manifest/bugs/<CLAVE>.xml` solo con los componentes tocados por el fix, incluidos los tests. Misma `<version>` que `manifest/package.xml`. Ejemplo:
   ```xml
   <?xml version="1.0" encoding="UTF-8" ?>
   <Package xmlns="http://soap.sforce.com/2006/04/metadata">
       <types>
           <members>AccountTierService</members>
           <members>AccountTierServiceTest</members>
           <name>ApexClass</name>
       </types>
       <version>67.0</version>
   </Package>
   ```
2. Revisa `git diff` contra el plan: nada de más, nada de menos.

## Paso 5 — Deploy (con confirmación)

Muestra el comando exacto y **espera confirmación**:

```bash
sf project deploy start --manifest manifest/bugs/<CLAVE>.xml \
  --test-level RunSpecifiedTests --tests <Test1> --tests <Test2>
```

Si se confirma, ejecútalo y reporta el resultado real (tests que pasan/fallan, cobertura).

## Paso 6 — Responder

- **Resumen**: qué cambió.
- **Cambios**: archivo → cambio (una línea cada uno), incluido `manifest/bugs/<CLAVE>.xml`.
- **Riesgos**: lo que el revisor debe mirar.
- **Cómo validarlo**: pasos del plan para reproducir de nuevo y resultado esperado.
- Sugerencia: comentar el ticket de Jira con la causa y el cambio (MCP Atlassian).

> Generado por IA: requiere revisión humana.
