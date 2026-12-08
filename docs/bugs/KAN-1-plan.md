# KAN-1 — Error al cambiar el Tier de una cuenta con casos abiertos (SObjectException Case.AccountId)

## Resumen
Al cambiar `Account.Tier__c` en una cuenta que tiene casos abiertos, el `after update` de `AccountTrigger` lanza
`System.SObjectException` y se revierte toda la transacción: la cuenta no se guarda y los casos no reciben la
prioridad definida en `Tier_Priority__mdt`. Afecta a cualquier usuario que edite el Tier de una cuenta con al menos
un caso abierto. Las cuentas sin casos abiertos no fallan.

## Evidencia
- **Ticket:** `force-app/main/default/docs/bugs/KAN-1.doc` (exportación de Jira KAN-1, prioridad High).
- **Error visible:**
  ```
  AccountTrigger: execution of AfterUpdate caused by: System.SObjectException:
  SObject row was retrieved via SOQL without querying the requested field: Case.AccountId
  ```
- **Log:** no se capturó debug log (no existe `logs/` y no hay org por defecto configurada en el CLI).
  El error del ticket nombra exactamente el campo y el contexto, y el código lo confirma (ver abajo).
  Se puede capturar con `scripts/apex/debug-tier-setup.apex` + `scripts/apex/debug-tier-reproduce.apex`.
- **Capturas:** ninguna en el reporte.

## Causa raíz
**Origen — `AccountTierService.cls:15-19`**: la SOQL de casos abiertos no selecciona `AccountId`:
```apex
List<Case> openCases = [
  SELECT Id, Priority          // ← falta AccountId
  FROM Case
  WHERE AccountId IN :accountIds AND IsClosed = FALSE
];
```
(usar `AccountId` en el `WHERE` no lo hace legible en el resultado).

**Efecto — `CasePriorityService.cls:17`**: `applyTierPriority` lee `c.AccountId` para armar el set de cuentas →
el campo no fue consultado → `SObjectException`.

Cadena: `AccountTrigger` (after update) → `AccountTriggerHandler.onAfterUpdate` (:62) →
`AccountTierService.propagateTierToOpenCases` (:20) → `casesWithNewPriority` (:38) →
`CasePriorityService.applyTierPriority` (:17) 💥.

**Por qué los tests no lo detectaron** (`AccountTierServiceTest`):
- `cambioDeTierSinCasosNoFalla` dispara el trigger con una cuenta **sin casos**: la SOQL devuelve 0 filas y nunca se lee `AccountId`.
- `devuelveSoloLosCasosQueCambian` llama a `casesWithNewPriority` con casos **construidos en memoria** que ya traen `AccountId`: nunca pasa por la SOQL defectuosa.
- Ningún test cubre el escenario del ticket: cuenta con caso abierto real + cambio de Tier vía trigger.

## Cambios propuestos
| Archivo | Cambio | Motivo |
|---|---|---|
| `force-app/main/default/classes/AccountTierService.cls` | Agregar `AccountId` a la SOQL: `SELECT Id, AccountId, Priority FROM Case ...` (línea 16). Quitar el comentario "DEMO DE DEBUGGING / bug intencional". | Corrige la causa raíz: `CasePriorityService` necesita `AccountId`. |
| `force-app/main/default/classes/AccountTierServiceTest.cls` | Agregar tests de integración vía trigger con casos reales (ver sección Tests). Actualizar el comentario de cabecera. | Cubrir el escenario del ticket y evitar regresiones. |

No se toca `CasePriorityService` (su contrato —recibir casos con `AccountId`— es correcto y lo cumple `CaseTriggerHandler`).
Ambas clases ya están en `manifest/package.xml`.

## Tests
Nuevos casos en `AccountTierServiceTest` (sin `SeeAllData`; el CMDT `Tier_Priority__mdt` se lee con `getAll()`;
prioridades esperadas obtenidas de `CasePriorityService.getPriorityByTier()`, no fijas en el código):

1. **cambioDeTierActualizaCasoAbierto** — cuenta Bronze + caso abierto Low; update a Gold → la cuenta se guarda y el caso queda con la prioridad de Gold. *(Escenario exacto del ticket.)*
2. **casoCerradoNoSeModifica** — cuenta con un caso cerrado y uno abierto; cambio de Tier → solo cambia el abierto; el cerrado conserva su prioridad.
3. **cambioDeOtroCampoNoTocaCasos** — se actualiza solo `Name`/`AnnualRevenue` → la prioridad del caso no cambia.
4. **tierSinMapeoNoCambiaPrioridad** — Tier vacío (null) → la cuenta se guarda y el caso conserva su prioridad.
5. **bulk200Cuentas** — 200 cuentas Bronze con 1 caso abierto cada una; update masivo a Gold → los 200 casos con prioridad de Gold, dentro de límites (1 SOQL de casos, 1 DML).
6. **casoYaConPrioridadCorrectaNoSeActualiza** — caso ya en la prioridad destino → `LastModifiedDate`/`SystemModstamp` sin cambio (valida "update solo si cambió").

Se mantienen los 3 tests existentes.

## Riesgos
- **Recursión:** el `update` de casos dispara `CaseTrigger` before update; `CaseTriggerHandler.beforeUpdate` solo actúa si cambió `AccountId`, así que no re-procesa ni vuelve a `AccountTrigger`. Sin riesgo de bucle.
- **Validaciones/automatizaciones en Case:** al empezar a actualizar casos de verdad (antes fallaba siempre), cualquier regla de validación o Flow sobre Case puede ahora bloquear el guardado de la cuenta. Revisar en la org antes de desplegar.
- **Sharing:** `AccountTierService` es `with sharing`; si el usuario no ve algunos casos de la cuenta, esos casos no se repriorizan (comportamiento existente, no lo introduce el fix).
- **Volumen:** cuentas con muchos casos abiertos → riesgo de límite de DML rows (10.000) en un update masivo. Igual que antes del fix.
- **Otros consumidores:** `CasePriorityService` también lo usa `CaseTriggerHandler`; no se modifica.
- **Ruta del reporte:** `force-app/main/default/docs/` no es una carpeta de metadata; conviene moverla fuera de `force-app` para evitar avisos del CLI.

## Cómo validarlo
1. Ejecutar `scripts/apex/debug-tier-setup.apex` (cuenta Bronze + caso abierto Low).
2. Ejecutar `scripts/apex/debug-tier-reproduce.apex` → **esperado:** sin excepción y `Prioridad del caso: High`.
3. En UI: editar la cuenta, cambiar Nivel a Gold, guardar → se guarda y el caso abierto queda en High.
4. Tests en verde y cobertura ≥ 75 % de `AccountTierService`.

Comando de deploy (no ejecutar):
`sf project deploy start --manifest manifest/bugs/KAN-1.xml --test-level RunSpecifiedTests --tests AccountTierServiceTest --tests CasePriorityServiceTest`
(el paquete `manifest/bugs/KAN-1.xml` lo crea `/resolver-bug` con los componentes de la tabla de cambios)

> Generado por IA: requiere revisión humana.
