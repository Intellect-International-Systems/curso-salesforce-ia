# AccountTopWonOppService

**Tipo:** Apex (Servicio)
**Objeto(s):** Account, Opportunity
**Última actualización:** 2026-12-10

## 1. Propósito

Devuelve, para cada cuenta de una lista de Ids, su oportunidad ganada de mayor monto. Solo cuentan las oportunidades con `IsWon = true` y `Amount` informado. Las cuentas sin oportunidades ganadas con monto no aparecen en el resultado. Está pensado para lotes de hasta 200 cuentas.

## 2. Quién lo usa

- `AccountTopWonOppServiceTest` (`force-app/main/default/classes/AccountTopWonOppServiceTest.cls`).
- En el repo, ninguna otra clase, trigger, LWC ni Flow lo llama todavía (ver "Pendiente de validar").

## 3. Qué usa

- **Objeto:** Account (`Id`) y su relación hija `Opportunities`.
- **Objeto:** Opportunity (`Id`, `Name`, `Amount`, `CloseDate`, `AccountId`, `IsWon`, `CreatedDate`).
- No usa otras clases, Custom Metadata, Labels ni sistemas externos.

## 4. Diagrama de conexiones

```mermaid
flowchart LR
    Test["AccountTopWonOppServiceTest (Apex)"]:::apex
    Caller["Llamador futuro (pendiente)"]:::externo
    Svc["AccountTopWonOppService (Apex)"]:::apex
    Acc[("Account")]:::objeto
    Opp[("Opportunity")]:::objeto

    Test -->|"getTopWonByAccount()"| Svc
    Caller -.->|"getTopWonByAccount()"| Svc
    Svc -->|"SOQL lee (USER_MODE)"| Acc
    Svc -->|"SOQL lee (subconsulta)"| Opp

    classDef apex fill:#cfe2ff,stroke:#0b5ed7,color:#000
    classDef objeto fill:#e2d9f3,stroke:#6f42c1,color:#000
    classDef externo fill:#e9ecef,stroke:#6c757d,color:#000
```

## 5. Cómo funciona

1. Si la lista es nula o está vacía, devuelve un mapa vacío sin hacer consultas.
2. Pasa los Ids a un `Set`, lo que quita los duplicados, y elimina los nulos. Si no queda ningún Id, devuelve un mapa vacío sin hacer consultas.
3. Hace **una sola** consulta SOQL a Account `WITH USER_MODE`. Incluye una subconsulta de `Opportunities` filtrada por `IsWon = TRUE AND Amount != NULL`, con el orden `Amount DESC, CloseDate DESC, CreatedDate DESC, Id` y `LIMIT 1`.
4. Recorre las cuentas y agrega al mapa solo las que tienen una oportunidad en la subconsulta.
5. Devuelve el mapa Id de cuenta → oportunidad. Nunca devuelve `null`.

## 6. Detalle por tipo

| Método                                | Parámetros            | Retorno                 | Excepciones                                                                                  | Descripción                                                                 |
| ------------------------------------- | --------------------- | ----------------------- | -------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------- |
| `getTopWonByAccount` (public static)  | `List<Id> accountIds` | `Map<Id, Opportunity>`  | `System.QueryException` si el usuario no puede leer Opportunity o alguno de sus campos (no la captura) | Por cada cuenta, devuelve la oportunidad ganada de mayor monto. Las cuentas sin ganadas con monto no aparecen |

**Campos de la oportunidad devuelta:** `Id`, `Name`, `Amount`, `CloseDate`, `AccountId`.

**Orden de desempate:** mayor `Amount` → `CloseDate` más reciente → `CreatedDate` más reciente → `Id`.

## 7. Datos que lee y escribe

| Objeto      | Operación                  | Campos                                                         | ¿Seguro con 200 registros?                                                                 |
| ----------- | -------------------------- | -------------------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| Account     | Lectura (SOQL)             | `Id`                                                           | Sí: una sola consulta, sin SOQL en loops                                                   |
| Opportunity | Lectura (subconsulta)      | `Id`, `Name`, `Amount`, `CloseDate`, `AccountId` (filtro `IsWon`, orden `CreatedDate`) | Sí: `LIMIT 1` por cuenta, como máximo 200 filas hijas. El test lo comprueba con 200 cuentas |

No escribe datos (sin DML).

## 8. Configuración

No aplica. No usa Custom Metadata, Labels ni Permission Sets propios.

## 9. Seguridad

- `with sharing`: solo ve las cuentas y oportunidades que el usuario puede ver.
- `WITH USER_MODE`: aplica CRUD y FLS del usuario. Si falta lectura sobre Opportunity o alguno de los campos consultados, lanza `System.QueryException`.
- Si un proceso automático o de integración necesitara ver todas las oportunidades, habría que pasar a modo sistema y justificarlo en un comentario, según `.claude/rules/apex.md`.

## 10. Pruebas

Clase `AccountTopWonOppServiceTest`. Usa datos reales (insert más consulta) y `@TestSetup`, sin `SeeAllData`. Las etapas de oportunidad se leen de `OpportunityStage`, no se escriben en el código. Cobertura de la clase: 100 %.

| Test                                     | Qué comprueba                                                                                  |
| ---------------------------------------- | ---------------------------------------------------------------------------------------------- |
| `devuelveLaGanadaDeMayorMonto`           | Entre 3 ganadas (100, 300, 900) devuelve la de 900                                              |
| `empateDeMontoGanaCloseDateMasReciente`  | Con 3 ganadas de 500, devuelve la de `CloseDate` más reciente                                   |
| `soloAbiertasOPerdidasNoApareceEnElMapa` | Una cuenta con solo abiertas o perdidas, y otra sin oportunidades, no aparecen                  |
| `ganadasSinMontoSeIgnoran`               | Una cuenta con solo ganadas sin monto no aparece. En una cuenta mixta, devuelve la que tiene monto |
| `listaNullVaciaNulosYDuplicados`         | Lista nula, vacía o solo con nulos → mapa vacío. `{a, null, a}` → una sola entrada              |
| `loteDe200CuentasUnSoloSoql`             | 200 cuentas: 160 con ganadas y 40 sin ellas. Montos correctos y 1 sola consulta SOQL            |

**Casos faltantes:**
- Un usuario sin acceso de lectura a Opportunity, para comprobar la excepción de `USER_MODE` con `System.runAs`.
- Visibilidad por sharing: que no devuelva oportunidades que el usuario no puede ver.

## 11. Pendiente de validar

- Qué componente o proceso va a llamar al servicio. En el repo hoy solo lo llama su test.
- Qué perfiles lo usarán y si todos tienen lectura sobre Opportunity y los campos `Name`, `Amount` y `CloseDate`.
- Si la org tiene multimoneda, falta comprobar cómo ordena `ORDER BY Amount` cuando las oportunidades están en monedas distintas. No se verificó si la org la tiene activada.
