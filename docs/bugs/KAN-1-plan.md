# KAN-1 — Error al cambiar el Tier de una cuenta con casos abiertos (Case.AccountId)

## Resumen
Al cambiar `Account.Tier__c` en una cuenta que tiene casos abiertos, el `after update` de `AccountTrigger` lanza `System.SObjectException` y la cuenta no se guarda. Afecta a cualquier usuario que edite el Nivel de una cuenta con al menos un caso abierto. Por eso los casos no reciben la prioridad definida en `Tier_Priority__mdt`.

## Evidencia
- **Origen del reporte:** exportación de Jira `C:\Users\jsarzosa\Downloads\KAN-1.doc` (HTML). Prioridad High, informador Mauricio Ruiz, fecha de entrega 11/dic/26.
- **Pasos:** cuenta con Nivel = Bronze → caso abierto Low → cambiar el Nivel a Gold → guardar.
- **Esperado:** la cuenta se guarda y el caso pasa a High (`Tier_Priority.Gold` → `High`).
- **Error visible:**
  ```
  AccountTrigger: execution of AfterUpdate caused by: System.SObjectException:
  SObject row was retrieved via SOQL without querying the requested field: Case.AccountId
  ```
- **Log:** no se adjuntó debug log y no existe la carpeta `logs/`. La causa queda demostrada por el mensaje del ticket y el código (ver abajo). Para tener la traza completa, capturarla al reproducir el error:
  `sf apex tail log | Tee-Object logs\tail.log`
  Stack trace esperado: `Class.CasePriorityService.applyTierPriority: line 17` ← `Class.AccountTierService.casesWithNewPriority: line 38` ← `Class.AccountTierService.propagateTierToOpenCases: line 20` ← `Class.AccountTriggerHandler.onAfterUpdate: line 62`.
- **Capturas:** ninguna.

## Causa raíz
**Origen:** [AccountTierService.cls:15-19](../../force-app/main/default/classes/AccountTierService.cls#L15-L19). La SOQL de casos abiertos selecciona solo `Id, Priority`. `AccountId` aparece en el `WHERE`, pero eso no lo carga en el registro.

**Efecto:** [CasePriorityService.cls:17](../../force-app/main/default/classes/CasePriorityService.cls#L17) lee `c.AccountId` de cada caso para buscar el tier de su cuenta. Cuando el registro viene de SOQL sin ese campo, Apex lanza `SObjectException`. La excepción no se captura, así que se revierte toda la transacción, incluida la actualización de la cuenta.

Flujo: `AccountTrigger` (after update) → `AccountTriggerHandler.onAfterUpdate` (L62, solo si cambió `Tier__c`) → `AccountTierService.propagateTierToOpenCases` (L15-20) → `casesWithNewPriority` (L38) → `CasePriorityService.applyTierPriority` (L17, excepción).

**Por qué los tests no lo detectaron:** [AccountTierServiceTest.cls](../../force-app/main/default/classes/AccountTierServiceTest.cls)
- `cambioDeTierSinCasosNoFalla` (L13) recorre el trigger con una cuenta **sin casos**: la SOQL devuelve 0 filas y nunca se llega a leer `AccountId`.
- `devuelveSoloLosCasosQueCambian` (L29) arma los casos **en memoria con `AccountId`**: se salta la SOQL defectuosa.
- Ningún test cubre "cuenta con caso abierto + cambio de tier". La cobertura es alta, pero el camino real no se prueba. La propia clase avisa que es una demo con el bug intencional ([AccountTierService.cls:6-7](../../force-app/main/default/classes/AccountTierService.cls#L6-L7), `docs/sesion-debugging-ia.md`).

## Cambios propuestos
| Archivo | Cambio | Motivo |
|---|---|---|
| `force-app/main/default/classes/AccountTierService.cls` | SOQL de la L16: `SELECT Id, Priority, AccountId` | `CasePriorityService` necesita `AccountId` para resolver el tier. Es el cambio mínimo; no toca a otros consumidores. |
| `force-app/main/default/classes/AccountTierService.cls` | Quitar el aviso "DEMO DE DEBUGGING / bug intencional" del encabezado (L6-7) | Una vez corregido, ya no aplica. |
| `force-app/main/default/classes/AccountTierServiceTest.cls` | Agregar los tests de la sección siguiente y actualizar el encabezado (L4-7) | Cubrir el camino real trigger → SOQL → servicio, que hoy no tiene test. |

**Desviación (08/dic/26, al validar):** en la org `curso-ia` no estaban desplegados `AccountTrigger`, `AccountTriggerHandler`, `AccountRatingService` ni `AccountRatingServiceTest`. Sin ellos la validación falló: 3 tests de propagación no actualizaban los casos. Se agregan a `manifest/bugs/KAN-1.xml` **sin cambios de código**: ya existen en el repo y en `manifest/package.xml`.

No hacen falta metadata nueva, CMDT ni permission set: `Tier_Priority__mdt` ya tiene Bronze→Low, Silver→Medium y Gold→High.

## Tests
Agregar a `AccountTierServiceTest`. Usar `@TestSetup` y leer las prioridades esperadas del CMDT con `CasePriorityService.getPriorityByTier()`, sin valores fijos ni `SeeAllData`:

1. **`cambioDeTierActualizaCasoAbierto`** (reproduce KAN-1): cuenta Bronze + caso abierto Low; se cambia a Gold. Assert: no hay excepción y `Case.Priority` = prioridad de Gold.
2. **`cambioDeTierMasivo200Cuentas`**: 200 cuentas Bronze con 1 caso abierto cada una; un solo `update` a Gold. Asserts: los 200 casos tienen la prioridad de Gold y `Limits.getQueries()` no crece con el volumen (sin SOQL en loops).
3. **`casoCerradoNoCambia`**: cuenta Bronze con un caso cerrado Low; se cambia a Gold. Assert: el caso cerrado sigue en Low.
4. **`cambioSinTierNoTocaCasos`**: cuenta Gold con su caso puesto manualmente en Low; se actualiza solo `Name`. Assert: el caso sigue en Low, porque el handler solo propaga si cambió `Tier__c`.
5. **`tierSinMapeoONuloConservaPrioridad`**: cuenta Bronze + caso Low; se cambia `Tier__c` a null. Assert: el caso conserva Low.
6. **`variosCasosMismaCuenta`**: una cuenta con casos abiertos Low y High y uno cerrado; se cambia a Silver. Asserts: los abiertos quedan en la prioridad de Silver y el cerrado no cambia.

Mantener los 3 tests existentes.

## Riesgos
- **Recursión o choques:** el `update toUpdate` sobre Case dispara `CaseTrigger` (before update). [CaseTriggerHandler.cls:33](../../force-app/main/default/classes/CaseTriggerHandler.cls#L33) solo actúa si cambió `AccountId`, y aquí solo cambia `Priority`. No hay recursión y no vuelve a disparar `AccountTrigger`.
- **Bloqueo por errores de Case:** si una validation rule o un Flow de Case falla, el error sigue impidiendo guardar la cuenta. Es el comportamiento de antes (transacción atómica); queda fuera del alcance de KAN-1.
- **Volumen:** cuentas con muchos casos abiertos suman filas DML (límite de 10 000 por transacción). Es poco probable en el curso, pero conviene tenerlo en cuenta en producción.
- **Otros consumidores:** `CasePriorityService` no se modifica. `CaseTriggerHandler` le pasa registros de `Trigger.new`, que siempre traen `AccountId`.
- **Sharing:** la SOQL corre `with sharing`. Si el usuario no ve algún caso de la cuenta, ese caso no se actualiza (comportamiento esperado, sin cambio).

## Cómo validarlo
1. En la org: cuenta con Nivel = Bronze → caso abierto Low → cambiar el Nivel a Gold → guardar.
   **Esperado:** la cuenta se guarda sin error y el caso queda en **High**.
2. Repetir con el caso cerrado: no debe cambiar.
3. Ejecutar los tests: `AccountTierServiceTest`, `CasePriorityServiceTest` y `AccountRatingServiceTest` (este último porque comparte trigger).

Comando de deploy (no ejecutar):
`sf project deploy start --manifest manifest/bugs/KAN-1.xml --test-level RunSpecifiedTests --tests AccountTierServiceTest --tests CasePriorityServiceTest --tests AccountRatingServiceTest`
(el paquete `manifest/bugs/KAN-1.xml` lo crea `/resolver-bug` con los componentes de la tabla de cambios)

> Generado por IA: requiere revisión humana.
