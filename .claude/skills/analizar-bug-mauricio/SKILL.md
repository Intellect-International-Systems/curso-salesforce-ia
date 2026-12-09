---
name: analizar-bug-mauricio
description: Analiza un bug de Salesforce a partir de un ticket de Jira o de un documento Word con el reporte, un debug log y capturas, encuentra la causa raíz y deja un plan de corrección listo para implementar. Úsala cuando pidan analizar, entender o diagnosticar un bug, un error de Apex, un stack trace o un debug log. No modifica código ni despliega.
argument-hint: <CLAVE-JIRA | ruta/reporte.docx> [ruta-del-log]
---

# Analizar bug de Salesforce

Entrada: `$ARGUMENTS` → el origen del reporte y, opcionalmente, la ruta del debug log.
El origen puede ser:

- Una **clave de Jira** (patrón `ABC-123`, por ejemplo `KAN-1`).
- Un **documento Word** del proyecto (`.docx`), por ejemplo `docs/bugs/reporte-tier.docx`.
- Ambos (clave + documento): se combinan.

**Reglas**

- Solo lectura: no edites metadata, no hagas deploy, no hagas commit.
- Respeta el `CLAUDE.md` del proyecto (respuestas en español, convenciones, reglas de Apex y tests).
- Si falta un dato (clave, log, org), pregúntalo antes de suponer.
- Toda afirmación sobre la causa debe apoyarse en una línea del log o del código.

## Paso 1 — Leer el reporte

Identifica el tipo de cada argumento y léelo:

**a) Clave de Jira** → con el MCP de Atlassian (`getJiraIssue`).
Si el MCP no está conectado, dilo e indica: `/mcp` → atlassian → autenticar.

**b) Documento Word (`.docx`)** → el archivo es binario, no lo leas directo. Conviértelo a texto:

```bash
textutil -convert txt -stdout "<ruta>.docx"
```

Si trae capturas pegadas, extráelas para verlas:

```bash
mkdir -p /tmp/reporte-bug && unzip -o -q "<ruta>.docx" "word/media/*" -d /tmp/reporte-bug
```

y abre las imágenes de `/tmp/reporte-bug/word/media/` con la herramienta de lectura.
(`.md`, `.txt` o `.pdf` se leen directo.)

De cualquiera de las fuentes extrae:

- Resumen, pasos para reproducir, resultado esperado y actual.
- Mensaje de error, entorno y capturas.
- Si hay Jira y Word y se contradicen, señálalo y pregunta cuál vale.

**Clave para el plan:** la de Jira; si solo hay Word, el nombre del archivo sin extensión.

## Paso 2 — Conseguir el log

Si el usuario dio una ruta, úsala. Si no:

1. Busca en `logs/` el más reciente.
2. Si no hay, propone (no ejecutes sin confirmación):
   ```bash
   mkdir -p logs
   sf apex tail log | tee logs/tail.log
   ```
   y pide reproducir el error con los pasos del ticket.
3. Alternativa: `sf apex list log` + `sf apex get log --log-id <ID> --output-dir logs/`.

## Paso 3 — Leer el log

Busca, en este orden:

1. `FATAL_ERROR` y `EXCEPTION_THROWN` → tipo de excepción, mensaje y stack trace (`Class.X.metodo: line N`).
2. El `CODE_UNIT_STARTED` que la contiene → qué disparó la ejecución (trigger y evento, LWC, Flow, anónimo).
3. Hacia atrás desde la excepción: `SOQL_EXECUTE_BEGIN` (campos consultados, filas), `DML_BEGIN`, `VALIDATION_FAIL`, `FLOW_ELEMENT_ERROR`.
4. `LIMIT_USAGE_FOR_NS` si la excepción es de límites.

Ignora `HEAP_ALLOCATE`, `STATEMENT_EXECUTE` y `VARIABLE_*` salvo que hagan falta.

## Paso 4 — Ir al código

Para cada línea del stack trace, abre el archivo en `force-app/` y lee la línea y su contexto.
Responde:

- ¿Dónde se lanza la excepción? (clase:línea)
- ¿Dónde está el origen real? (puede ser otra clase: quien preparó los datos)
- ¿Por qué los tests existentes no lo detectaron? Revisa la clase `*Test` correspondiente.

## Paso 5 — Escribir el plan

Crea `docs/bugs/<CLAVE>-plan.md` con esta estructura:

```markdown
# <CLAVE> — <título corto>

## Resumen

Qué falla, para quién y cuándo (2-3 líneas).

## Evidencia

- Error visible: ...
- Log: líneas clave (SOQL / excepción / stack trace)
- Capturas: rutas, si las hay

## Causa raíz

Origen (clase:línea) → efecto (clase:línea). Por qué los tests no lo detectaron.

## Cambios propuestos

| Archivo | Cambio | Motivo |
| ------- | ------ | ------ |

## Tests

Casos nuevos con asserts de negocio (mínimo 5, sin SeeAllData, 200 registros).

## Riesgos

Efectos colaterales, recursión, otros consumidores del código tocado.

## Cómo validarlo

Pasos para reproducir de nuevo y resultado esperado.
Comando de deploy (no ejecutar):
`sf project deploy start --manifest manifest/bugs/<CLAVE>.xml --test-level RunSpecifiedTests --tests ...`
(el paquete `manifest/bugs/<CLAVE>.xml` lo crea `/resolver-bug` con los componentes de la tabla de cambios)

> Generado por IA: requiere revisión humana.
```

## Paso 6 — Responder

En el chat, solo:

- Causa raíz en una frase.
- Ruta del plan.
- Pregunta: «¿Apruebas el plan? Para implementarlo: `/resolver-bug docs/bugs/<CLAVE>-plan.md`»
