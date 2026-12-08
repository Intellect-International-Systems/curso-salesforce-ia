# Sesión: Debugging con IA en Salesforce

> Rama: `feature/debug-tier-case-priority` — contiene un **bug intencional**. No fusionar a `main`.
> Generado por IA: requiere revisión humana.

## Flujo de la sesión

| #   | Paso                                                         | Herramienta                         |
| --- | ------------------------------------------------------------ | ----------------------------------- |
| 0   | (Antes de clase) Provocar el error y crear el ticket en Jira | Esta rama + Jira                    |
| 1   | Conectar el MCP de Jira y leer el ticket                     | MCP Atlassian                       |
| 2   | Reproducir el error para entenderlo y capturar el log        | `sf` CLI                            |
| 3   | Claude navega a la cuenta, reproduce y saca capturas         | Navegador (Chrome / Playwright MCP) |
| 4   | Analizar el bug y obtener un plan                            | Skill / subagente de análisis       |
| 5   | Implementar el fix con el plan                               | Claude Code (o subagente)           |
| 6   | Validar y cerrar                                             | Deploy + repetir paso 2/3           |

---

## 0. Antes de la clase

```bash
sf project deploy start --manifest manifest/package.xml --target-org Ambiente01 \
  --test-level RunSpecifiedTests \
  --tests AccountTierServiceTest --tests CasePriorityServiceTest \
  --tests AccountRatingServiceTest --tests TriggerHandler_Test \
  --tests AccountKeyClientControllerTest
sf apex run --file scripts/apex/debug-tier-setup.apex
```

Ticket en Jira creado con el contenido de la sección **Ticket de referencia** (al final).
El log **no** está en el repo: se captura en vivo en el paso 2 (carpeta `logs/`, ignorada por git).

## 1. Conectar el MCP de Jira y leer el ticket

```bash
# Opción A: plugin de Atlassian para Claude Code
/plugin install atlassian
# Opción B: servidor MCP remoto de Atlassian
claude mcp add --transport http atlassian https://mcp.atlassian.com/v1/mcp
```

Dentro de Claude Code: `/mcp` → **atlassian** → autenticar en el navegador (OAuth).

**Prompt**

> Lee el ticket `<CLAVE-123>` de Jira. Resúmeme el problema, los pasos para reproducir, el resultado esperado y el actual. No toques código todavía.

Punto de clase: Claude trae el ticket por MCP; no hace falta copiar/pegar.

## 2. Reproducir el error y capturar el log

Terminal 1 (deja el log escuchando y lo guarda en `logs/`):

```bash
mkdir -p logs
sf apex tail log | tee logs/tail.log
```

(`--color` solo para verlo en pantalla; sin color el archivo queda limpio para Claude.)

> Si sale _"You already have a debug level with that name"_, usar el existente:
> `sf apex tail log --debug-level SFDC_DevConsole | tee logs/tail.log`

Terminal 2:

```bash
sf apex run --file scripts/apex/debug-tier-reproduce.apex
```

Error esperado:

```
AccountTrigger: execution of AfterUpdate caused by: System.SObjectException:
SObject row was retrieved via SOQL without querying the requested field: Case.AccountId
Class.CasePriorityService.applyTierPriority: line 17, column 1
Class.AccountTierService.casesWithNewPriority: line 38, column 1
Class.AccountTierService.propagateTierToOpenCases: line 20, column 1
Class.AccountTriggerHandler.onAfterUpdate: line 62, column 1
Class.AccountTriggerHandler.run: line 13, column 1
Trigger.AccountTrigger: line 6, column 1
```

Bajar un log puntual:

```bash
sf apex list log
sf apex get log --log-id <ID> --output-dir logs/
```

## 3. Claude navega a la cuenta y reproduce (con capturas)

Requiere una herramienta de navegador en Claude Code:

- **Claude in Chrome**: `claude --chrome` (o `/chrome` dentro de la sesión), o
- **Playwright MCP**: `claude mcp add playwright -- npx @playwright/mcp@latest`

Iniciar sesión en la org sin escribir contraseña:

```bash
sf org open --target-org Ambiente01 --url-only
```

> ⚠ La URL lleva un token de sesión: no la proyectes ni la pegues en el chat compartido.

Si el error se reprodujo antes, volver la cuenta a Bronze (el guardado falló, así que debería seguir en Bronze).

**Prompt**

> Abre Salesforce, busca la cuenta "DEMO Debug Tier", saca una captura del detalle y de sus casos. Edita el campo Nivel a Gold, guarda y saca una captura del error que aparezca. Guarda las capturas en `docs/capturas/`. No cambies ningún otro dato.

Punto de clase: la evidencia visual (capturas) + el log técnico = ticket completo.

## 4. Análisis del bug → plan

**Prompt (sin skill)**

> Con el ticket `<CLAVE-123>`, el log `logs/tail.log` y las capturas de `docs/capturas/`: dime clase y línea donde falla, la cadena de llamadas y la causa raíz. Luego dame un plan de corrección (archivos, cambio, tests, comando de deploy) respetando el CLAUDE.md. No modifiques nada.

Lo que debe encontrar: la `SOQL_EXECUTE_BEGIN` de `AccountTierService` (`SELECT Id, Priority FROM Case ...`) no trae `AccountId`, y `CasePriorityService` lo lee en la línea 17 → `EXCEPTION_THROWN`.

**Reflexión**

> ¿Por qué los tests pasaron y no detectaron el error?

Respuesta: probaban la lógica con casos armados en memoria —que sí traen `AccountId`— y el trigger solo con cuentas _sin_ casos. Nunca con datos reales consultados por SOQL.

**Con skill (se crea en vivo en la clase)**

Crear `.claude/skills/analizar-bug/SKILL.md` y luego:

> /analizar-bug <CLAVE-123> logs/tail.log

Resultado: `docs/bugs/<CLAVE-123>-plan.md` con causa raíz y plan. No modifica código.

## 5. Implementar el fix

**Con subagente (se crea en vivo en la clase)**

Crear `.claude/agents/implementador-salesforce.md` (o con `/agents`) y luego:

> Usa el subagente implementador-salesforce con el plan `docs/bugs/<CLAVE-123>-plan.md`.

Punto de clase: el subagente trabaja solo con el plan (contexto aislado) y devuelve el comando de deploy sin ejecutarlo.

**Sin subagente — prompt**

> Implementa el plan aprobado. Agrega el test que habría detectado el bug. Muéstrame el comando de deploy antes de ejecutarlo.

Cambio esperado — `AccountTierService.cls`, línea 16:

```apex
SELECT Id, AccountId, Priority
```

Tests nuevos en `AccountTierServiceTest`: cuenta Bronze→Gold con caso abierto ⇒ High; caso cerrado no cambia; 200 cuentas.

## 6. Validar y cerrar

1. Deploy con el comando del paso 0.
2. Repetir paso 2 o 3: la cuenta se guarda y el caso queda en **High**.
3. Comentar el ticket en Jira con el resultado (por MCP):

> Agrega un comentario al ticket `<CLAVE-123>` con la causa raíz, el cambio realizado y la evidencia de la validación.

## Limpieza

```bash
echo "delete [SELECT Id FROM Account WHERE Name = 'DEMO Debug Tier'];" | sf apex run --target-org Ambiente01
```

---

## Ticket de referencia

**Título:** [Bug] Error al cambiar el Tier de una cuenta con casos abiertos — SObjectException Case.AccountId

**Tipo:** Bug · **Prioridad:** Alta · **Componente:** Apex / AccountTrigger
**Entorno:** Org Ambiente01 · rama `feature/debug-tier-case-priority`

**Descripción**
Al cambiar el Nivel (`Account.Tier__c`) de una cuenta que tiene casos abiertos, el guardado falla y la prioridad de los casos no se actualiza según `Tier_Priority__mdt`.

**Pasos para reproducir**

1. Crear una cuenta con Nivel = Bronze.
2. Crear un caso abierto asociado (prioridad Low).
3. Editar la cuenta → Nivel = Gold → Guardar.

**Resultado esperado:** la cuenta se guarda y el caso pasa a prioridad **High**.

**Resultado actual:** no se puede guardar. Mensaje:
`AccountTrigger: execution of AfterUpdate caused by: System.SObjectException: SObject row was retrieved via SOQL without querying the requested field: Case.AccountId`

**Evidencia (debug log)**

```
SOQL_EXECUTE_BEGIN|[15]|SELECT Id, Priority FROM Case WHERE (AccountId = :tmpVar1 AND IsClosed = FALSE)
SOQL_EXECUTE_END|[15]|Rows:1
EXCEPTION_THROWN|[17]|System.SObjectException: SObject row was retrieved via SOQL without querying the requested field: Case.AccountId

Class.CasePriorityService.applyTierPriority: line 17, column 1
Class.AccountTierService.casesWithNewPriority: line 38, column 1
Class.AccountTierService.propagateTierToOpenCases: line 20, column 1
Class.AccountTriggerHandler.onAfterUpdate: line 62, column 1
Class.AccountTriggerHandler.run: line 13, column 1
Trigger.AccountTrigger: line 6, column 1
```

**Causa raíz**
`AccountTierService.propagateTierToOpenCases` (línea 16) consulta los casos sin el campo `AccountId`. `CasePriorityService.applyTierPriority` lee `c.AccountId` (línea 17) para resolver el tier y lanza la excepción. Los tests no lo detectaron: usaban casos armados en memoria y cuentas sin casos.

**Impacto:** ningún usuario puede cambiar el Tier de cuentas con casos abiertos; la regla de prioridad por Tier no se aplica.

**Criterios de aceptación**

- [ ] Cambiar el Tier de una cuenta con casos abiertos se guarda sin error.
- [ ] Los casos abiertos toman la prioridad de `Tier_Priority__mdt` (Gold → High, Silver → Medium, Bronze → Low).
- [ ] Los casos cerrados no se modifican.
- [ ] Solo se actualizan los casos cuya prioridad cambia.
- [ ] Funciona con 200 cuentas en una sola transacción.
- [ ] Tests con asserts de negocio que cubren "cuenta con caso abierto" y "caso cerrado sin cambios".
