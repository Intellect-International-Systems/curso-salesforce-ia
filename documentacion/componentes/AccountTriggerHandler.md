# AccountTriggerHandler

**Tipo:** Apex (Handler)
**Objeto(s):** Account
**Última actualización:** 2026-12-07

## 1. Propósito

Decide qué cuentas pasan al servicio de reglas según el contexto del trigger. En inserts evalúa todas las cuentas. En updates evalúa solo las cuentas cuyo `AnnualRevenue` cambió, para respetar un `Rating` puesto a mano y no repetir trabajo.

## 2. Quién lo usa

- `AccountTrigger` (`force-app/main/default/triggers/AccountTrigger.trigger`): `new AccountTriggerHandler().run()`.

## 3. Qué usa

- `AccountRatingService.applyHotRating` (`force-app/main/default/classes/AccountRatingService.cls`).
- Variables de contexto `Trigger.new` y `Trigger.oldMap`.

## 4. Diagrama de conexiones

```mermaid
flowchart LR
    Trg["AccountTrigger (Trigger)"]:::apex
    Hdl["AccountTriggerHandler (Apex)"]:::apex
    Svc["AccountRatingService (Apex)"]:::apex

    Trg -->|"run()"| Hdl
    Hdl -->|"applyHotRating()"| Svc

    classDef apex fill:#cfe2ff,stroke:#0b5ed7,color:#000
```

## 5. Cómo funciona

1. `run()` termina sin hacer nada si no está en un trigger (`!Trigger.isExecuting`) o si el contexto no es `before`.
2. En **insert**, pasa todo `Trigger.new` a `AccountRatingService.applyHotRating`.
3. En **update**, recorre `Trigger.new`, compara `AnnualRevenue` con `Trigger.oldMap` y arma la lista `revenueChanged`.
4. Si la lista no está vacía, llama a `applyHotRating(revenueChanged)`.

## 6. Detalle por tipo

| Método                     | Parámetros                                             | Retorno | Excepciones | Descripción                                              |
| -------------------------- | ------------------------------------------------------ | ------- | ----------- | -------------------------------------------------------- |
| `run()` (public)           | Ninguno                                                | `void`  | No captura  | Enruta según `Trigger.isBefore`, `isInsert` e `isUpdate` |
| `onBeforeInsert` (private) | `List<Account> newAccounts`                            | `void`  | No captura  | Delega todas las cuentas al servicio                     |
| `onBeforeUpdate` (private) | `List<Account> newAccounts`, `Map<Id, Account> oldMap` | `void`  | No captura  | Filtra las cuentas con `AnnualRevenue` cambiado y delega |

## 7. Datos que lee y escribe

| Objeto  | Operación                                     | Campos          | ¿Seguro con 200 registros?               |
| ------- | --------------------------------------------- | --------------- | ---------------------------------------- |
| Account | Lectura en memoria (`Trigger.new` / `oldMap`) | `AnnualRevenue` | Sí: sin SOQL ni DML; un bucle en memoria |

## 8. Configuración

No aplica.

## 9. Seguridad

La clase es `with sharing`. No hace consultas ni DML.

## 10. Pruebas

Lo cubre de forma indirecta `AccountRatingServiceTest`, que incluye update sin cambio de facturación (respeta el Rating manual) y un caso con 200 registros.

**Casos faltantes:** llamada a `run()` fuera de un trigger (la salida temprana con `!Trigger.isExecuting`).

## 11. Riesgos y consideraciones

- No hay control de recursión. Hoy no hace falta porque solo actúa en `before` y no hace DML. Habría que revisarlo si se agregan contextos `after` con DML.
- El handler solo enruta una regla. Si se agregan más reglas, conviene mantener un método por contexto.

## 12. Pendiente de validar

No hay pendientes.

---

Generado por IA: requiere revisión humana
