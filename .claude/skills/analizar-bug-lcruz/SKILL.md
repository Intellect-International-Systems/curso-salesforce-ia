---
name: analizar-bug-lcruz
description: Analiza un bug de Salesforce a partir de un ticket de Jira o de un documento Word con el reporte, un debug log y capturas; encuentra la causa raíz y deja un plan de corrección listo para implementar (docs/bugs/<CLAVE>-plan.md, entrada de la skill resolver-bug-lcruz). Úsala cuando pidan analizar, entender o diagnosticar un bug, un error de Apex, un stack trace o un debug log. No modifica código ni despliega.
argument-hint: <CLAVE-JIRA | ruta/reporte.docx> [ruta-del-log]
---

# Analizar bug de Salesforce

Entrada: `$ARGUMENTS` → el origen del reporte y, opcionalmente, la ruta del debug log.
El origen puede ser:
- Una **clave de Jira** (patrón `ABC-123`, por ejemplo `KAN-1`).
- Un **documento Word** del proyecto (`.docx`), por ejemplo `docs/bugs/reporte-tier.docx`.
- Ambos (clave + documento): se combinan; si se contradicen, repórtalo.

Si no recibes ningún origen, detente y pídelo.

**Reglas**
- Solo lectura: no edites metadata, no hagas deploy, no hagas commit ni push. El único archivo que escribes es el plan.
- No inventes: toda afirmación sobre el código lleva archivo y línea. Lo que no puedas confirmar va en «Pendiente de validar».
- El plan respeta el `CLAUDE.md` del proyecto: trigger → handler → servicio; sin SOQL ni DML en loops; 200 registros; update solo si cambió el dato; `with sharing`; Custom Metadata con `getAll()` / `getInstance()`; tests con asserts de negocio, mínimo 5 casos, sin `SeeAllData`.
- Solo la org por defecto. Consultas a la org (`sf data query`, `sf apex get log`) solo de lectura y mostrando el comando antes.

## Pasos

1. **Leer el reporte**
   - **Jira**: lee el ticket por el MCP de Atlassian (título, descripción, pasos, esperado/actual, comentarios y adjuntos). Si el MCP no está conectado o autenticado, detente e indica que se conecte con `/mcp` → atlassian.
   - **Word**: extrae el texto del `.docx` (skill `docx`, o `pandoc <archivo> -t markdown`). Incluye tablas e imágenes embebidas si las hay.
   - Define `<CLAVE>`: la clave de Jira; si solo hay documento, el nombre del archivo en kebab-case sin extensión.
   - Resume: problema, pasos para reproducir, resultado esperado, resultado actual, entorno.

2. **Leer la evidencia**
   - **Debug log** (si se pasó ruta; si no, busca en `logs/`): ubica `EXCEPTION_THROWN`, `FATAL_ERROR`, el stack trace y las `SOQL_EXECUTE_BEGIN` / `DML_BEGIN` previas al error. Anota límites de gobernador si aparecen (`LIMIT_USAGE`).
   - **Capturas** en `docs/capturas/` (o las adjuntas al ticket / documento): mensaje que ve el usuario, registro y campos involucrados.
   - Si no hay log ni stack trace, propone el comando para capturarlo (`sf apex tail log | tee logs/tail.log`) y espera.

3. **Ubicar el fallo en el código**
   - Recorre la cadena de llamadas del stack trace en `force-app/` (trigger → handler → servicio) y abre cada archivo en la línea indicada.
   - Revisa también: CMDT y Custom Labels que lea la lógica, Flows o triggers del mismo objeto que puedan chocar, y la clase de test correspondiente.

4. **Causa raíz**
   - Explica en 2–4 frases por qué falla (no solo dónde).
   - Explica por qué los tests actuales no lo detectaron.
   - Indica el impacto (quién y qué proceso queda bloqueado).

5. **Plan de corrección**
   - Cambio mínimo que corrige la causa raíz, con archivo, método y línea.
   - Alternativas descartadas y por qué (si hubo).
   - Tests propuestos: primero el que reproduce el bug; hasta mínimo 5 casos (positivo, negativo / sin cambio, borde, masivo de 200).
   - Componentes para `manifest/bugs/<CLAVE>.xml` y comando de deploy con `RunSpecifiedTests`.
   - Riesgos y efectos colaterales.

6. **Escribir el plan**
   - Crea `docs/bugs/<CLAVE>-plan.md` (crea la carpeta si no existe; si el archivo existe, actualízalo) con esta estructura, que es la que espera `resolver-bug-lcruz`:

     ```markdown
     # Plan de corrección — <CLAVE>: <título>

     **Estado:** Pendiente de aprobación
     **Origen:** Jira <CLAVE> | <ruta.docx>
     **Fecha:** <AAAA-MM-DD>

     ## Resumen del bug
     ## Evidencia
     (fragmento del log, stack trace, capturas referenciadas)
     ## Causa raíz
     ## Por qué los tests no lo detectaron
     ## Archivos afectados
     | Archivo | Línea | Qué cambia |
     ## Cambio propuesto
     (diff o fragmento antes / después)
     ## Tests propuestos
     | # | Caso | Datos | Resultado esperado |
     ## Paquete y deploy
     (componentes de manifest/bugs/<CLAVE>.xml y comando sf project deploy start)
     ## Riesgos
     ## Pendiente de validar

     > Generado por IA: requiere revisión humana.
     ```

   - El estado queda en «Pendiente de aprobación»: solo la persona lo cambia a «Aprobado».

## Respuesta final

Resumen · causa raíz (clase y línea) · cambios propuestos · riesgos · cómo validarlo.
Termina indicando la ruta del plan y el siguiente paso: revisarlo, marcarlo como «Aprobado» y ejecutar `/resolver-bug-lcruz docs/bugs/<CLAVE>-plan.md`.

> Generado por IA: requiere revisión humana.
