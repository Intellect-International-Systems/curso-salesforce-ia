# AccountTrigger

**Tipo:** Apex (Trigger)
**Objeto(s):** Account
**Última actualización:** 2026-12-07

## 1. Propósito

Es el punto de entrada de la automatización de Account. No tiene lógica propia: delega en `AccountTriggerHandler`, siguiendo el patrón trigger → handler → servicio del proyecto. Hoy se usa para asignar `Rating = 'Hot'` según la facturación anual (PR2323-23).

## 2. Quién lo usa

Lo dispara la plataforma con cualquier insert o update de Account: UI estándar, `accountRevenueEditModal` (LDS), API, Data Loader, Apex y flows.

## 3. Qué usa

- `AccountTriggerHandler` (`force-app/main/default/classes/AccountTriggerHandler.cls`).

## 4. Diagrama de conexiones

```mermaid
flowchart LR
    DML[("Account: insert / update")]:::objeto
    Trg["AccountTrigger (Trigger)"]:::apex
    Hdl["AccountTriggerHandler (Apex)"]:::apex

    DML -->|"before insert / before update"| Trg
    Trg -->|"new AccountTriggerHandler().run()"| Hdl

    classDef apex fill:#cfe2ff,stroke:#0b5ed7,color:#000
    classDef objeto fill:#e2d9f3,stroke:#6f42c1,color:#000
```

## 5. Cómo funciona

1. La plataforma ejecuta el trigger en `before insert` o `before update` de Account.
2. El trigger crea un `AccountTriggerHandler` y llama a `run()`.

## 6. Detalle por tipo

| Eventos                          | Handler                       |
| -------------------------------- | ----------------------------- |
| `before insert`, `before update` | `AccountTriggerHandler.run()` |

API 67.0, estado `Active`. No maneja `after`, `delete` ni `undelete`.

## 7. Datos que lee y escribe

| Objeto  | Operación                                          | Campos    | ¿Seguro con 200 registros?               |
| ------- | -------------------------------------------------- | --------- | ---------------------------------------- |
| Account | No lee ni escribe por sí mismo; lo hace el handler | No aplica | Sí: una sola llamada al handler por lote |

## 8. Configuración

No aplica. Está en `manifest/package.xml` (`ApexTrigger`).

## 9. Seguridad

Los triggers se ejecutan en contexto de sistema; la lógica y el sharing están en el handler y el servicio (`with sharing`).

## 10. Pruebas

Lo cubre `AccountRatingServiceTest`, que hace insert y update de Account. No tiene una clase de test propia.

## 11. Riesgos y consideraciones

- No hay mecanismo para desactivar el trigger (bypass) por configuración.
- La versión de API (67.0) es distinta de la de las clases (68.0).

## 12. Pendiente de validar

- Si existen en la org otros triggers sobre Account que no están en el repo. Si hay varios, no se puede garantizar el orden en que se ejecutan.

---

Generado por IA: requiere revisión humana
