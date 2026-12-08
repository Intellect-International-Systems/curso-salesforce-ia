---
name: resolver-bug-lcruz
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
  **Excepción explícita al CLAUDE.md** («Todo cambio a manifest/package.xml» / «Deploy solo con manifest/package.xml»): en correcciones de bug el paquete y el deploy son los del ticket.
  No toques `manifest/package.xml` salvo que el fix cree un componente nuevo (entonces agrégalo también allí).
- No hagas `git commit` ni `git push`. El deploy solo tras confirmación explícita.

## Pasos

1. **Leer el plan**
   - Obtén `<CLAVE>` del nombre del archivo (`docs/bugs/<CLAVE>-plan.md`).
   - Lee causa raíz, archivos afectados, cambio propuesto y tests propuestos.
   - Si el plan no indica que está aprobado o le falta alguna de esas secciones, detente y pregunta.

2. **Rama**
   - Si estás en `main`, propone crear una rama nueva desde `main` para el ticket y pregunta el nombre antes de crearla.
   - Si ya estás en una rama, indica cuál y pregunta si se trabaja ahí.

3. **Verificar contra el código**
   - Abre cada archivo que el plan menciona y confirma que el código actual coincide con lo que describe (líneas, consultas, métodos).
   - Cualquier diferencia: detente y reporta qué no cuadra.

4. **Aplicar el fix**
   - Cambios mínimos, exactamente los del plan.
   - Si el fix crea un componente nuevo (campo, clase, CMDT), agrégalo al permission set del proyecto cuando aplique y también a `manifest/package.xml`.

5. **Tests**
   - Agrega o ajusta la clase de test indicada en el plan.
   - Primer caso: el que reproduce el bug (fallaría sin el fix).
   - Completa hasta mínimo 5 casos: positivo, negativo / sin cambio, borde y masivo (200 registros).

6. **Paquete del ticket**
   - Crea o actualiza `manifest/bugs/<CLAVE>.xml` con todos los componentes tocados (incluidas las clases de test).
   - Usa la misma `version` de API que `manifest/package.xml` / `sfdx-project.json`.

7. **Comando de deploy**
   - Muestra el comando y **espera confirmación**:
     ```bash
     sf project deploy start --manifest manifest/bugs/<CLAVE>.xml \
       --test-level RunSpecifiedTests \
       --tests <ClaseTest1> --tests <ClaseTest2>
     ```
   - Solo la org por defecto (sin `--target-org` distinto).
   - Al ejecutarlo, reporta el resultado real (éxito, errores, tests y cobertura). Si falla, no reintentes con cambios fuera del plan: reporta y pregunta.

## Respuesta final

Resumen · cambios (archivo y qué se modificó) · riesgos · cómo validarlo (repetir la reproducción del bug).

> Generado por IA: requiere revisión humana.
