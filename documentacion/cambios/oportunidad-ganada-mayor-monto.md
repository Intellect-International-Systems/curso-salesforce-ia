# oportunidad-ganada-mayor-monto: Oportunidad ganada de mayor monto por cuenta

**Tipo:** Funcionalidad nueva
**Rama:** `feature/oportunidad-ganada-mayor-monto` (commit `090cd7a`, PR #21 hacia `main`)
**Fecha:** 2026-12-10

## 1. Propósito

Se pidió una clase Apex que, a partir de una lista de Ids de cuentas, devuelva la oportunidad ganada de mayor monto de cada una. Debe funcionar con lotes de hasta 200 cuentas.

Decisiones tomadas con el usuario antes de implementar:
- El requerimiento original mencionaba excluir las cuentas "sin oportunidades abiertas". Se acordó que era un error de redacción: se excluyen las cuentas **sin oportunidades ganadas** con monto.
- Si hay empate de monto, gana la de `CloseDate` más reciente. Las ganadas sin `Amount` se ignoran.
- La firma es `Map<Id, Opportunity> getTopWonByAccount(List<Id>)` y se llama desde Apex, no desde Flow.

El repo no indica qué proceso ni qué usuarios lo van a usar (ver "Pendiente de validar").

## 2. Solo para bug — Causa y corrección

No aplica.

## 3. Componentes

| Componente                    | Tipo                | Nuevo / Modificado | Qué cambió                                                                                    | Documento                                                                                     |
| ----------------------------- | ------------------- | ------------------ | --------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| AccountTopWonOppService       | Apex Servicio       | Nuevo              | Una SOQL `WITH USER_MODE` con subconsulta `LIMIT 1` por cuenta. Devuelve la ganada de mayor monto | [AccountTopWonOppService](../componentes/AccountTopWonOppService.md)                         |
| AccountTopWonOppServiceTest   | Apex Test           | Nuevo              | 6 casos, incluido un lote de 200 cuentas con verificación de 1 sola SOQL                       | [AccountTopWonOppService § Pruebas](../componentes/AccountTopWonOppService.md#10-pruebas)    |
| manifest/package.xml          | Manifest            | Modificado         | Agrega las 2 clases al bloque `ApexClass`                                                     | No aplica                                                                                     |
| Account                       | Objeto estándar     | Existente          | Sin cambios; se lee por Id                                                                    | No aplica                                                                                     |
| Opportunity                   | Objeto estándar     | Existente          | Sin cambios; se lee en la subconsulta                                                         | No aplica                                                                                     |

## 4. Mapa de componentes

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

    class Test,Svc nuevo

    classDef apex fill:#cfe2ff,stroke:#0b5ed7,color:#000
    classDef objeto fill:#e2d9f3,stroke:#6f42c1,color:#000
    classDef externo fill:#e9ecef,stroke:#6c757d,color:#000
    classDef nuevo stroke:#2e7d32,stroke-width:3px,stroke-dasharray:5
    classDef modificado stroke:#c62828,stroke-width:3px
```

**Leyenda:** borde verde punteado = nuevo · borde rojo = modificado · flecha punteada = inferida, no confirmada en el código.

## 5. Flujo principal

```mermaid
sequenceDiagram
    participant C as Llamador (Apex)
    participant S as AccountTopWonOppService
    participant DB as Base de datos (Account + Opportunity)

    C->>S: getTopWonByAccount(accountIds)
    alt lista nula, vacía o solo nulos
        S-->>C: mapa vacío (sin SOQL)
    else hay Ids
        S->>S: Set sin nulos ni duplicados
        S->>DB: SELECT Account + subconsulta Opportunities<br/>IsWon = TRUE AND Amount != NULL<br/>ORDER BY Amount DESC, CloseDate DESC, CreatedDate DESC, Id LIMIT 1<br/>WITH USER_MODE
        DB-->>S: cuentas con 0 o 1 oportunidad
        S->>S: agrega solo las cuentas con oportunidad
        S-->>C: Map Id de cuenta → Opportunity
    end
```

## 6. Modelo de datos

```mermaid
erDiagram
    Account ||--o{ Opportunity : "AccountId"
    Account {
        Id Id
    }
    Opportunity {
        Id Id
        Id AccountId
        String Name
        Currency Amount
        Date CloseDate
        Boolean IsWon
        DateTime CreatedDate
    }
```

No se crearon objetos ni campos.

## 7. Configuración

No aplica. No hay Custom Metadata, Labels ni cambios en Permission Sets. No hubo campos nuevos, así que no se tocó el permission set del proyecto.

## 8. Cómo validarlo

**En la org** (desplegado en `cursorgaleano` con el Deploy ID `0Afaj00000um0gbCAA`):
1. Elige una cuenta con varias oportunidades ganadas de distinto monto.
2. En Developer Console → Execute Anonymous:
   ```apex
   System.debug(AccountTopWonOppService.getTopWonByAccount(new List<Id>{ '<IdCuenta>' }));
   ```
3. Debe mostrar la ganada de mayor monto. Con una cuenta sin ganadas, el mapa sale vacío.

**Tests:** `AccountTopWonOppServiceTest` tiene 6 casos y deja la clase con 100 % de cobertura. En el deploy pasaron los 70 tests del proyecto.

**Comando de deploy usado:**
```
sf project deploy start --manifest manifest/package.xml --test-level RunSpecifiedTests --tests AccountKeyClientControllerTest AccountRatingServiceTest AccountTierServiceTest AccountTopWonOppServiceTest AccountWonOpportunityServiceTest CasePriorityServiceTest ContactActiveCountServiceTest TriggerHandler_Test --wait 20
```
Con `RunSpecifiedTests` y el manifest completo hay que incluir todas las clases de test del proyecto. Una primera validación solo con el test nuevo falló: Salesforce exige 75 % de cobertura a cada clase del paquete.

## 9. Pendiente de validar

- Qué componente o proceso va a llamar al servicio. En el repo hoy solo lo llama su test.
- Qué perfiles lo usarán y si todos pueden leer Opportunity y sus campos. Sin ese permiso, `WITH USER_MODE` lanza una excepción.
- Si la org tiene multimoneda, cómo ordena `ORDER BY Amount` cuando hay monedas distintas.
- El deploy también subió componentes de `main` ajenos a este cambio: el perfil `Admin`, el permission set `curso_accesoCampos_RatingThreshold` y los LWC `accountKeyClientPanel` y `accountRevenueEditModal`. Conviene confirmar que no se pisó ninguna configuración hecha directamente en la org.
