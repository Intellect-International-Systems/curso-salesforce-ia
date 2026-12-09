# AccountKeyClientController

**Tipo:** Apex (Controller)
**Objeto(s):** Rating_Threshold__mdt (Custom Metadata Type)
**Última actualización:** 2026-12-07

## 1. Propósito

Entrega al LWC `accountKeyClientPanel` el umbral mínimo de facturación anual (`AnnualRevenue`) para que una cuenta se considere "cliente clave". El valor se toma del registro `Hot` de `Rating_Threshold__mdt`. Existe porque la UI API (Lightning Data Service) no lee Custom Metadata, así que el dato no puede venir de LDS.

## 2. Quién lo usa

| Consumidor                                 | Ruta                                                                                         | Cómo                                  |
| ------------------------------------------ | -------------------------------------------------------------------------------------------- | ------------------------------------- |
| LWC `accountKeyClientPanel`                | `force-app/main/default/lwc/accountKeyClientPanel/accountKeyClientPanel.js` (línea 21 y 119) | `@wire(getKeyClientThreshold)`        |
| Test Apex `AccountKeyClientControllerTest` | `force-app/main/default/classes/AccountKeyClientControllerTest.cls`                          | Llamada directa                       |
| Test Jest del LWC (mock)                   | `force-app/main/default/lwc/accountKeyClientPanel/__tests__/accountKeyClientPanel.test.js`   | Mock del adaptador `@salesforce/apex` |

Usuarios: quienes vean la página de registro de Account donde esté el panel y tengan acceso a la clase. El acceso a la clase se otorga con el permission set `curso_accesoCampos_RatingThreshold`.

## 3. Qué usa

- **Custom Metadata:** `Rating_Threshold__mdt`, registro `Hot`, campo `Min_Annual_Revenue__c` (Number 18,0). Valor actual en el repo: `1000000`.
- **Clases / objetos / Labels / Named Credentials / sistemas externos:** No aplica.

## 4. Diagrama de conexiones

```mermaid
flowchart LR
    LWC["accountKeyClientPanel (LWC)"]:::lwc
    Test["AccountKeyClientControllerTest (Apex)"]:::apex
    Ctrl["AccountKeyClientController (Apex)"]:::apex
    CMDT{{"Rating_Threshold__mdt.Hot"}}:::cmdt

    LWC -->|"@wire (cacheable)"| Ctrl
    Test -->|"llamada directa"| Ctrl
    Ctrl -->|"getInstance()"| CMDT

    classDef apex fill:#cfe2ff,stroke:#0b5ed7,color:#000
    classDef lwc fill:#d1e7dd,stroke:#198754,color:#000
    classDef cmdt fill:#fff3cd,stroke:#ffc107,color:#000
```

## 5. Cómo funciona

1. El LWC `accountKeyClientPanel` se carga en la página de Account y ejecuta `@wire(getKeyClientThreshold)` (sin parámetros).
2. El método llama a `Rating_Threshold__mdt.getInstance(thresholdName)`; `thresholdName` vale `'Hot'` por defecto.
3. Si el registro no existe, devuelve `null`; si existe, devuelve `Min_Annual_Revenue__c`, que también puede ser `null` si el campo está vacío.
4. El LWC compara `AnnualRevenue` con el umbral: si `AnnualRevenue >= umbral`, la cuenta es cliente clave. Si no llega un número, muestra la etiqueta `AKC_ThresholdNotConfigured`.
5. Como el método es `cacheable=true`, el resultado queda en la caché del cliente (LDS/Apex wire).

## 6. Detalle por tipo (Apex)

| Método                                                                       | Parámetros | Retorno                                                   | Excepciones                             | Descripción                                                  |
| ---------------------------------------------------------------------------- | ---------- | --------------------------------------------------------- | --------------------------------------- | ------------------------------------------------------------ |
| `getKeyClientThreshold()` · `public static` · `@AuraEnabled(cacheable=true)` | Ninguno    | `Decimal`: `Min_Annual_Revenue__c` del registro, o `null` | No lanza ni captura excepciones propias | Lee el umbral de cliente clave desde `Rating_Threshold__mdt` |

| Miembro         | Tipo                                    | Descripción                                                                                                              |
| --------------- | --------------------------------------- | ------------------------------------------------------------------------------------------------------------------------ |
| `thresholdName` | `private static String`, `@TestVisible` | DeveloperName del registro de CMDT; valor por defecto `'Hot'`. Los tests lo cambian para simular un registro inexistente |

## 7. Datos que lee y escribe

| Objeto                | Operación                         | Campos                  | ¿Seguro con 200 registros?                                                                |
| --------------------- | --------------------------------- | ----------------------- | ----------------------------------------------------------------------------------------- |
| Rating_Threshold__mdt | Lectura (`getInstance`, sin SOQL) | `Min_Annual_Revenue__c` | Sí: no consume SOQL, se llama una vez por carga del LWC y no procesa registros de Account |

No escribe datos (sin DML).

## 8. Configuración

- **Custom Metadata:** `Rating_Threshold.Hot` → `Min_Annual_Revenue__c = 1000000`. Cambiar el umbral no requiere desarrollo.
- **Custom Labels:** No aplica en la clase. El LWC sí usa los labels `AKC_*`.
- **Permission Sets:** `curso_accesoCampos_RatingThreshold` da acceso a la clase (`classAccesses`) y lectura de `Rating_Threshold__mdt.Min_Annual_Revenue__c`.
- **Manifest:** la clase y su test están en `manifest/package.xml`.

## 9. Seguridad

- Clase `with sharing`.
- No hay SOQL, así que no aplica `WITH USER_MODE`. La lectura es con `getInstance()`, como piden las reglas del proyecto para Custom Metadata.
- Método `cacheable=true` de solo lectura, sin DML, como piden las reglas de LWC.
- El acceso de los usuarios a la clase se otorga con el permission set `curso_accesoCampos_RatingThreshold`.

## 10. Pruebas

**Clase de test:** `AccountKeyClientControllerTest` (5 casos, sin `SeeAllData`, lee el CMDT real).

| Caso                                             | Qué valida                                                                                |
| ------------------------------------------------ | ----------------------------------------------------------------------------------------- |
| `devuelveElUmbralDelRegistroHot`                 | El retorno es igual a `Min_Annual_Revenue__c` de `Hot`                                    |
| `elUmbralHotEsPositivo`                          | El umbral no es nulo y es mayor que 0                                                     |
| `registroInexistenteDevuelveNull`                | Con un `thresholdName` que no existe, devuelve `null`                                     |
| `coincideConElRegistroDeGetAll`                  | `getInstance` y `getAll()` dan el mismo valor                                             |
| `usuarioEstandarConPermissionSetObtieneElUmbral` | Un usuario estándar con el permission set del proyecto obtiene el umbral (`System.runAs`) |

**Jest (LWC):** el test de `accountKeyClientPanel` simula el método con `emit(THRESHOLD)`, `emit(null)` y `error(...)`.

**Casos que faltan:**

- Registro `Hot` existente con `Min_Annual_Revenue__c` vacío. No se puede crear un registro de CMDT en un test, así que hoy no se cubre.
- Usuario sin el permission set (sin acceso a la clase). Este caso solo se puede validar desde el LWC o con una prueba manual.

## 11. Riesgos y consideraciones

- **Los tests dependen de los datos de la org:** si se borra el registro `Hot` o su valor queda en 0 o vacío, fallan 4 de los 5 tests y el despliegue con `RunSpecifiedTests` no pasa.
- **`'Hot'` está fijo en el código:** para cambiar qué registro define al cliente clave hay que modificar la clase.
- **Caché del cliente:** al ser `cacheable=true`, un cambio en el CMDT puede no verse en el panel hasta que se refresque la caché o se recargue la página.
- **Escala del campo:** `Min_Annual_Revenue__c` es Number(18,0), así que no admite decimales.
- **Nombre del permission set:** se llama `curso_accesoCampos_RatingThreshold`, pero además de campos da acceso a la clase. Además, el permission set tiene campos de otras funcionalidades (Opportunity, Stale_Opportunity_Rule__mdt).

## 12. Pendiente de validar

- Si `Rating_Threshold__mdt.getInstance()` respeta la FLS de `Min_Annual_Revenue__c` en contexto de usuario. Lo esperado es que no (los métodos de CMDT leen en modo sistema), y entonces el `fieldPermissions` del permission set no sería necesario para esta clase. Hay que confirmarlo en la org.
- Si el panel está agregado a alguna Lightning Record Page de Account en la org; el repo no incluye FlexiPages que lo referencien.
- Qué perfiles o usuarios tienen asignado `curso_accesoCampos_RatingThreshold` en la org.

---

Generado por IA: requiere revisión humana
