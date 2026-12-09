# KAN-1 — SObjectException Case.AccountId al cambiar el Tier de una cuenta con casos abiertos

## Resumen

Al cambiar `Account.Tier__c` en una cuenta que tiene casos abiertos, el guardado falla en el `after update` de `AccountTrigger` y la cuenta no se guarda. Afecta a cualquier usuario que edite el Nivel de una cuenta con al menos un caso abierto. Por eso los casos no reciben la prioridad de `Tier_Priority__mdt` (Bronze→Low, Silver→Medium, Gold→High).

## Evidencia

- **Error visible (Jira KAN-1):**
  `AccountTrigger: execution of AfterUpdate caused by: System.SObjectException: SObject row was retrieved via SOQL without querying the requested field: Case.AccountId`
- **Reproducción (2026-12-08, org `Ambiente01`):** cuenta `DEMO Debug Tier` (001bm00003RMFs9AAH), Nivel Bronze, con el caso abierto 00001028 en Low. Al editar Nivel a Gold y guardar aparece el error. Después la cuenta sigue en Bronze y el caso en Low: la transacción se revierte.
- **Log:** `logs/07Lbm00000U2hqnEAB.log`
  - L108 `CODE_UNIT_STARTED ... AccountTrigger on Account trigger event AfterUpdate`
  - L181 `SOQL_EXECUTE_BEGIN|[15]|... SELECT Id, Priority FROM Case WHERE (AccountId = :tmpVar1 AND IsClosed = FALSE)`: `AccountId` no está en el SELECT
  - L182 `SOQL_EXECUTE_END|[15]|Rows:1`
  - L235 `EXCEPTION_THROWN|[17]|System.SObjectException: SObject row was retrieved via SOQL without querying the requested field: Case.AccountId`
  - L243 `FATAL_ERROR` (mismo mensaje)
  - Stack (UI): `CasePriorityService.applyTierPriority: line 17` → `AccountTierService.casesWithNewPriority: line 38` → `AccountTierService.propagateTierToOpenCases: line 20` → `AccountTriggerHandler.onAfterUpdate: line 62` → `AccountTriggerHandler.run: line 13` → `Trigger.AccountTrigger: line 6`
- **Capturas** (`docs/bugs/KAN-1/`):
  - `01-cuenta-antes.png`: cuenta en Bronze con un caso abierto en Low
  - `02-formulario-nivel-gold.png`: formulario de edición con Nivel = Gold
  - `03-error-al-guardar.png`: "We hit a snag." con la excepción y el stack trace completo

## Causa raíz

- **Origen:** `AccountTierService.cls:15-19`. La SOQL consulta `SELECT Id, Priority FROM Case ...` y no incluye `AccountId`. Ese campo solo aparece en el `WHERE`, y eso no lo carga en el registro.
- **Efecto:** `CasePriorityService.cls:17` lee `c.AccountId` (`if (c.AccountId != null)`) sobre esos casos y lanza `SObjectException`. La excepción no se captura y sube por `AccountTierService.cls:38` → `AccountTierService.cls:20` → `AccountTriggerHandler.cls:62`, así que el after update de Account falla y se revierte la transacción.
- `CasePriorityService` se escribió para contexto _before_ del trigger de Case, donde `Trigger.new` trae todos los campos. En este flujo nuevo recibe registros que vienen de una SOQL, y depende de que quien llama haya consultado `AccountId`.
- **Por qué los tests no lo detectaron** (`AccountTierServiceTest.cls`):
  - `cambioDeTierSinCasosNoFalla` (línea 13) cambia el tier de una cuenta **sin casos**. La SOQL devuelve 0 filas y nunca se lee `AccountId`.
  - `devuelveSoloLosCasosQueCambian` (línea 29) arma los casos **en memoria** con `AccountId` asignado (líneas 36-37). No pasa por la SOQL defectuosa.
  - No hay ningún test de "cuenta con caso abierto + update de tier" por el trigger. La cobertura es alta, pero el camino real no se prueba.

## Cambios propuestos

| Archivo                                                     | Cambio                                                                                                                        | Motivo                                                                                                                               |
| ----------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------ |
| `force-app/main/default/classes/AccountTierService.cls`     | Agregar `AccountId` a la SOQL: `SELECT Id, AccountId, Priority FROM Case WHERE AccountId IN :accountIds AND IsClosed = FALSE` | `CasePriorityService.applyTierPriority` necesita `AccountId` para buscar el tier de la cuenta. Es la corrección mínima en el origen. |
| `force-app/main/default/classes/AccountTierServiceTest.cls` | Agregar los tests de la sección siguiente, que pasan por el trigger con casos reales                                          | Cubrir el camino que falló y evitar regresiones.                                                                                     |
| `manifest/bugs/KAN-1.xml` (lo crea `/resolver-bug`)         | `ApexClass`: `AccountTierService`, `AccountTierServiceTest`                                                                   | Paquete de despliegue del bug.                                                                                                       |
| `manifest/package.xml`                                      | Confirmar que ya incluye ambas clases (si no, agregarlas)                                                                     | Regla del proyecto: todo cambio va en `package.xml`.                                                                                 |

No hace falta tocar `CasePriorityService`. Es opcional (no se propone ahora) volverlo robusto y que consulte el `AccountId` por sí mismo. Eso cambiaría su contrato para el trigger de Case.

## Tests

Todos los tests insertan datos reales, sin `SeeAllData`. `Tier_Priority__mdt` se lee de la org con `getAll()`, y el valor esperado se obtiene con `CasePriorityService.getPriorityByTier()` para no dejarlo fijo en el código.

1. **`cambioDeTierActualizaPrioridadDelCasoAbierto`**: cuenta Bronze con un caso abierto en Low. Se cambia a Gold y se valida que la cuenta se guarda, sin excepción, y que el caso queda en la prioridad mapeada para Gold (High).
2. **`cambioDeTierMasivo200Casos`**: 200 cuentas Bronze con un caso abierto cada una (o una cuenta con 200 casos). Se cambian todas a Silver en un solo `update` y se valida que los 200 casos quedan en Medium. Prueba que es bulk-safe y que no hay SOQL ni DML en loops.
3. **`casoCerradoNoCambia`**: cuenta Bronze con un caso cerrado en Low. Se cambia a Gold y se valida que el caso cerrado sigue en Low.
4. **`sinCambioDeTierNoActualizaCasos`**: se actualiza otro campo de la cuenta (por ejemplo `Description`) y el caso abierto mantiene su prioridad. Se valida también con `LastModifiedDate`/`SystemModstamp` sin cambio o con `Limits.getDmlStatements()` dentro de `startTest`/`stopTest`.
5. **`casoYaEnPrioridadCorrectaNoSeActualiza`**: cuenta Bronze con un caso abierto que ya está en High. Se cambia a Gold y se valida que el caso no se modificó (regla: solo update si cambió el dato).
6. **`tierSinMapeoNoModificaPrioridad`**: cuenta con un tier sin registro en `Tier_Priority__mdt`, o con el tier vaciado. El caso abierto conserva su prioridad y la cuenta se guarda.

Los tests actuales se mantienen.

## Riesgos

- **Recursión y choques:** el `update toUpdate` de casos dispara `CaseTrigger` (before update). `CaseTriggerHandler.beforeUpdate` solo actúa si cambió `AccountId`, y aquí no cambia, así que no hay doble proceso ni recursión. No hay trigger after sobre Case que vuelva a tocar Account.
- **Sharing:** `AccountTierService` es `with sharing` y su SOQL respeta la visibilidad del usuario. Los casos abiertos que el usuario no ve no se actualizan. Es el comportamiento actual (no lo introduce el fix), pero conviene que negocio lo confirme.
- **Errores en casos:** si un caso falla una validación al actualizarse, el `update` sin `allOrNone=false` revierte también la cuenta. Es el comportamiento actual.
- **Límites:** 2 SOQL (Case + Account) y 1 DML por transacción, sin importar el volumen. Por encima de unos 10.000 casos abiertos en la transacción se alcanzaría el límite de filas DML. No es un escenario actual.
- **Otros consumidores:** `CasePriorityService` no se modifica, así que no hay impacto en `CaseTriggerHandler`.

## Cómo validarlo

1. Crear una cuenta con Nivel = Bronze.
2. Crear un caso abierto en esa cuenta (prioridad Low).
3. Editar la cuenta, poner Nivel = Gold y guardar.
4. **Esperado:** la cuenta se guarda sin error y el caso pasa a prioridad High.
5. Repetir con un caso cerrado: su prioridad no cambia.

Comando de deploy (no ejecutar):
`sf project deploy start --manifest manifest/bugs/KAN-1.xml --test-level RunSpecifiedTests --tests AccountTierServiceTest --tests CasePriorityServiceTest`
(el paquete `manifest/bugs/KAN-1.xml` lo crea `/resolver-bug` con los componentes de la tabla de cambios)

> Generado por IA: requiere revisión humana.
