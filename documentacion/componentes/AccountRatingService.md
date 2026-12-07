# AccountRatingService

**Tipo:** Apex (Servicio)
**Objeto(s):** Account, Rating_Threshold__mdt
**Última actualización:** 2026-12-07

## 1. Propósito

Tiene la regla de negocio de `Account.Rating` basada en la facturación anual: si `AnnualRevenue` es **mayor** que el umbral `Min_Annual_Revenue__c` del registro `Hot` de `Rating_Threshold__mdt`, el Rating pasa a `'Hot'`. Si la facturación es igual, menor o vacía, el Rating no cambia, y tampoco se revierte cuando la facturación baja.

## 2. Quién lo usa

- `AccountTriggerHandler` (`force-app/main/default/classes/AccountTriggerHandler.cls`), en `before insert` y `before update`.
- `AccountRatingServiceTest` (`force-app/main/default/classes/AccountRatingServiceTest.cls`).

## 3. Qué usa

- **Custom Metadata:** `Rating_Threshold__mdt`, registro `Hot`, campo `Min_Annual_Revenue__c` (hoy 1.000.000).
- **Objeto:** Account (`AnnualRevenue`, `Rating`).

## 4. Diagrama de conexiones

```mermaid
flowchart LR
    Hdl["AccountTriggerHandler (Apex)"]:::apex
    Test["AccountRatingServiceTest (Apex)"]:::apex
    Svc["AccountRatingService (Apex)"]:::apex
    CMDT{{"Rating_Threshold__mdt.Hot"}}:::cmdt
    Acc[("Account.Rating")]:::objeto

    Hdl -->|"applyHotRating()"| Svc
    Test -->|"getHotMinRevenue() / DML"| Svc
    Svc -->|"getInstance()"| CMDT
    Svc -->|"asigna en memoria (before)"| Acc

    classDef apex fill:#cfe2ff,stroke:#0b5ed7,color:#000
    classDef cmdt fill:#fff3cd,stroke:#ffc107,color:#000
    classDef objeto fill:#e2d9f3,stroke:#6f42c1,color:#000
```

## 5. Cómo funciona

1. Si la lista es nula o está vacía, termina.
2. Lee el umbral una sola vez con `Rating_Threshold__mdt.getInstance('Hot')`. Si el registro no existe o no tiene valor, termina sin cambios.
3. Recorre las cuentas. Si `AnnualRevenue != null`, `AnnualRevenue > umbral` y `Rating != 'Hot'`, asigna `Rating = 'Hot'`.
4. No hace DML: el cambio se guarda porque el servicio se ejecuta en contexto `before`.

## 6. Detalle por tipo

| Método                                              | Parámetros               | Retorno            | Excepciones | Descripción                                                        |
| --------------------------------------------------- | ------------------------ | ------------------ | ----------- | ------------------------------------------------------------------ |
| `applyHotRating` (public static)                    | `List<Account> accounts` | `void`             | No captura  | Aplica la regla Rating = Hot sobre los registros en memoria        |
| `sendNotification` (public static)                  | `List<Account> accounts` | `void`             | No          | Solo escribe `System.debug('enviar notificacion')`; nadie lo llama |
| `getHotMinRevenue` (private static, `@TestVisible`) | Ninguno                  | `Decimal` o `null` | No          | Devuelve `Min_Annual_Revenue__c` del registro `Hot`                |

| Constante                                 | Valor   | Uso                                   |
| ----------------------------------------- | ------- | ------------------------------------- |
| `RATING_HOT` (public)                     | `'Hot'` | Valor de picklist de `Account.Rating` |
| `THRESHOLD_HOT` (private, `@TestVisible`) | `'Hot'` | DeveloperName del registro CMDT       |

## 7. Datos que lee y escribe

| Objeto                | Operación                                        | Campos                                    | ¿Seguro con 200 registros?                       |
| --------------------- | ------------------------------------------------ | ----------------------------------------- | ------------------------------------------------ |
| Rating_Threshold__mdt | Lectura (`getInstance`, sin SOQL)                | `Min_Annual_Revenue__c`                   | Sí: una lectura por lote                         |
| Account               | Lectura y escritura en memoria (before, sin DML) | `AnnualRevenue` (lee), `Rating` (escribe) | Sí: probado con 200 registros en insert y update |

Solo asigna `Rating` si el valor cambia (`Rating != 'Hot'`), como pide la regla "Update: solo si cambió el dato".

## 8. Configuración

- **Custom Metadata:** `Rating_Threshold.Hot` → `Min_Annual_Revenue__c`. El umbral se puede cambiar sin desarrollo.
- **Labels / Permission Sets:** No aplica.

## 9. Seguridad

La clase es `with sharing`. No hace SOQL (no aplica `USER_MODE`) ni DML. La lectura de Custom Metadata con `getInstance()` no depende de los permisos del usuario.

## 10. Pruebas

**Clase de test:** `AccountRatingServiceTest` (8 casos, sin `SeeAllData`; lee el CMDT real y calcula los valores de prueba a partir del umbral).

| Caso                                             | Qué valida                                            |
| ------------------------------------------------ | ----------------------------------------------------- |
| `insertAboveThresholdSetsHot`                    | Umbral + 1 → `Hot`                                    |
| `insertEqualToThresholdKeepsRating`              | Igual al umbral → conserva `Warm`                     |
| `insertBelowThresholdKeepsRating`                | Umbral − 1 → conserva `Cold`                          |
| `insertWithoutRevenueKeepsRating`                | Sin facturación → Rating vacío                        |
| `updateRevenueAboveThresholdSetsHot`             | Update que supera el umbral → `Hot`                   |
| `updateRevenueDropKeepsHot`                      | Si baja la facturación, sigue `Hot`                   |
| `updateWithoutRevenueChangeRespectsManualRating` | Un Rating manual sin cambio de facturación se respeta |
| `bulkInsertAndUpdate200Records`                  | 200 cuentas en insert y update → 200 `Hot`            |

**Casos que faltan:**

- Registro `Hot` inexistente o vacío (no hay forma de cambiar `THRESHOLD_HOT` en el test porque es `final`).
- `applyHotRating(null)` y lista vacía.
- `sendNotification`, que no tiene cobertura.

## 11. Riesgos y consideraciones

- **Diferencia con el panel:** aquí la regla es `>`, mientras que `accountKeyClientPanel` usa `>=` para "cliente clave".
- **Código sin uso:** `sendNotification` resta cobertura y no hace nada.
- **El servicio no avisa si falta el umbral:** si el CMDT no tiene valor, la regla deja de aplicarse sin dejar rastro.
- **Los tests dependen del registro `Hot` en la org.**

## 12. Pendiente de validar

- Si `sendNotification` debe implementarse (y con qué canal) o eliminarse.
- Si la regla correcta en el umbral es `>` o `>=`.

---

Generado por IA: requiere revisión humana
