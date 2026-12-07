# accountRevenueEditModal

**Tipo:** LWC
**Objeto(s):** Account
**Última actualización:** 2026-12-07

## 1. Propósito

Modal para editar la facturación anual (`AnnualRevenue`) de una cuenta sin salir del panel de cliente clave. Guarda con Lightning Data Service (`lightning-record-edit-form`), que respeta la FLS y actualiza la caché de LDS. Al cerrarse, le dice al componente que lo abrió si se guardó el cambio.

## 2. Quién lo usa

| Consumidor                  | Ruta                                                                                              | Cómo                                                                                         |
| --------------------------- | ------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------- |
| LWC `accountKeyClientPanel` | `force-app/main/default/lwc/accountKeyClientPanel/accountKeyClientPanel.js` (líneas 22 y 235-254) | `AccountRevenueEditModal.open({ size: "small", label, recordId })` desde `handleEditRevenue` |
| Test Jest del panel (mock)  | `force-app/main/default/lwc/accountKeyClientPanel/__tests__/accountKeyClientPanel.test.js`        | `jest.mock("c/accountRevenueEditModal")`                                                     |

Usuarios: quienes ven el panel en la página de Account. El panel solo muestra el botón de edición (`data-id="edit-revenue"`) si `getObjectInfo` indica que el usuario puede actualizar `AnnualRevenue` (`updateable === true`).

## 3. Qué usa

- **Componente base:** `lightning/modal` (`LightningModal`): `lightning-modal-header`, `lightning-modal-body`, `lightning-modal-footer`.
- **LDS:** `lightning-record-edit-form`, `lightning-input-field`, `lightning-messages`.
- **Otros componentes base:** `lightning-spinner`, `lightning-button`.
- **Objeto / campo:** `Account.AnnualRevenue` (import `@salesforce/schema`).
- **Custom Labels:** `AKC_EditRevenue` ("Editar facturación anual"), `AKC_Save` ("Guardar"), `AKC_Cancel` ("Cancelar").
- **Apex / Custom Metadata / Named Credentials / sistemas externos:** No aplica.

## 4. Diagrama de conexiones

```mermaid
flowchart LR
    Panel["accountKeyClientPanel (LWC)"]:::lwc
    Modal["accountRevenueEditModal (LWC)"]:::lwc
    Form["lightning-record-edit-form (LDS)"]:::externo
    Acc[("Account.AnnualRevenue")]:::objeto
    Labels["Custom Labels AKC_EditRevenue / AKC_Save / AKC_Cancel"]:::externo

    Panel -->|"open() / resultado saved"| Modal
    Modal -->|"submit()"| Form
    Form -->|"DML update (LDS)"| Acc
    Modal -->|"@salesforce/label"| Labels

    classDef lwc fill:#d1e7dd,stroke:#198754,color:#000
    classDef objeto fill:#e2d9f3,stroke:#6f42c1,color:#000
    classDef externo fill:#e9ecef,stroke:#6c757d,color:#000
```

## 5. Cómo funciona

```mermaid
sequenceDiagram
    actor U as Usuario
    participant P as accountKeyClientPanel
    participant M as accountRevenueEditModal
    participant F as lightning-record-edit-form
    participant LDS as LDS / Account

    U->>P: Clic en "Editar facturación anual"
    P->>M: open({ size: small, label, recordId })
    M->>F: Carga el registro (recordId, AnnualRevenue)
    U->>M: Edita el valor y pulsa Guardar
    M->>M: setSaving(true): spinner, botones y cierre deshabilitados
    M->>F: refs.form.submit()
    F->>LDS: Actualiza Account
    alt Éxito
        F-->>M: evento success
        M-->>P: close({ saved: true })
        P->>LDS: notifyRecordUpdateAvailable([recordId])
        P->>U: Toast AKC_RevenueUpdated
    else Error
        F-->>M: evento error
        M->>M: setSaving(false), lightning-messages muestra el error
    end
    opt Cancelar
        U->>M: Clic en Cancelar
        M-->>P: close({ saved: false }), sin refresco ni toast
    end
```

## 6. Detalle por tipo (LWC)

**Propiedades `@api`:**

| Propiedad                              | Tipo   | Descripción                                                                                                                                                                       |
| -------------------------------------- | ------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `recordId`                             | String | Id de la cuenta que se edita; se pasa a `lightning-record-edit-form`                                                                                                              |
| `label` (heredada de `LightningModal`) | String | El panel la envía en `open()`. El modal no la usa para sus textos: usa `labels`, para que `open({ label })` no los sobrescriba (comentario en `accountRevenueEditModal.js:20-21`) |

**Métodos internos:**

| Método             | Qué hace                                                                                 |
| ------------------ | ---------------------------------------------------------------------------------------- |
| `handleSave()`     | Activa el estado de guardado y llama a `this.refs.form.submit()` (`lwc:ref`)             |
| `handleSuccess()`  | Desactiva el guardado y cierra con `{ saved: true }`                                     |
| `handleError()`    | Desactiva el guardado; el error lo muestra `lightning-messages` dentro del modal         |
| `handleCancel()`   | Cierra con `{ saved: false }`                                                            |
| `setSaving(value)` | Cambia `isSaving` (spinner y botones) y `disableClose` (bloquea Esc y X mientras guarda) |

**Eventos:**

- Emite: ninguno con `dispatchEvent`. Comunica el resultado con `close({ saved })`, que el panel recibe como valor de la promesa de `open()`.
- Escucha: `success` y `error` de `lightning-record-edit-form`, y `click` de los botones Guardar y Cancelar.

**Fuente de datos:** LDS (`lightning-record-edit-form`), sin Apex. El refresco del resto de la página lo hace el panel con `notifyRecordUpdateAvailable` tras `saved: true`.

**Targets:** `isExposed = false`, sin targets. No aparece en App Builder; solo se abre por código desde otro LWC.

## 7. Datos que lee y escribe

| Objeto  | Operación     | Campos          | ¿Seguro con 200 registros?                                                                             |
| ------- | ------------- | --------------- | ------------------------------------------------------------------------------------------------------ |
| Account | Lectura (LDS) | `AnnualRevenue` | Sí: un solo registro por apertura                                                                      |
| Account | Update (LDS)  | `AnnualRevenue` | Sí: un registro por guardado. Los triggers de Account que existan en la org se ejecutan con ese update |

## 8. Configuración

- **Custom Labels:** `AKC_EditRevenue`, `AKC_Save`, `AKC_Cancel` (en `CustomLabels.labels-meta.xml` y en `manifest/package.xml`).
- **Custom Metadata:** No aplica.
- **Permission Sets:** ninguno específico. Editar `AnnualRevenue` depende de los permisos de objeto y campo del usuario; el permission set del proyecto (`curso_accesoCampos_RatingThreshold`) no da permiso sobre ese campo.
- **Manifest:** el componente está en `manifest/package.xml` (`accountRevenueEditModal`).

## 9. Seguridad

- Guarda con LDS: respeta CRUD, FLS y sharing del usuario. No hay Apex.
- El panel oculta el botón si el usuario no puede actualizar el campo. Aun así, el formulario LDS valida de nuevo los permisos al guardar.
- No usa `innerHTML`; los errores los muestra el componente base `lightning-messages`.
- `disableClose` impide cerrar el modal a mitad del guardado.

## 10. Pruebas

**Jest:** `force-app/main/default/lwc/accountRevenueEditModal/__tests__/accountRevenueEditModal.test.js` (6 casos). Usa un mock propio de `lightning/modal` (`jest-mocks/lightning/modal.js`, mapeado en `jest.config.js`) porque `sfdx-lwc-jest` no trae stub para ese módulo.

| Caso                                         | Qué valida                                                                              |
| -------------------------------------------- | --------------------------------------------------------------------------------------- |
| Abre el formulario con solo `AnnualRevenue`  | `recordId`, `objectApiName = Account`, un único campo y sin spinner                     |
| Textos aunque `open()` reciba `label`        | El encabezado y los botones usan los Custom Labels                                      |
| Al guardar bloquea botones y muestra spinner | `isSaving` activo y el modal no se cierra                                               |
| Guardado exitoso                             | `close({ saved: true })` una sola vez                                                   |
| Error al guardar                             | El modal sigue abierto, sin spinner, Guardar habilitado y `lightning-messages` presente |
| Cancelar                                     | `close({ saved: false })`                                                               |

**Casos que faltan:**

- Que `disableClose` sea `true` durante el guardado y vuelva a `false` después (el mock lo tiene, pero ningún test lo verifica).
- Que el formulario no se envíe si la validación del cliente falla (valor no válido en el campo).
- Que el spinner tenga `alternative-text`.

## 11. Riesgos y consideraciones

- **Validación del lado del cliente:** si `submit()` no se completa porque el valor del campo no es válido, puede que no se dispare ni `success` ni `error`. En ese caso `isSaving` y `disableClose` quedarían en `true`, con los botones deshabilitados y sin poder cerrar el modal. Ver "Pendiente de validar".
- **Triggers y automatizaciones de Account:** el update ejecuta lo que haya en la org (por ejemplo, la lógica de rating de la rama `feature/account-rating-hot`). Si fallan, el error se ve en `lightning-messages`.
- **El modal es específico de un campo:** solo edita `AnnualRevenue`; para otros campos haría falta otro componente o parametrizarlo.
- **Accesibilidad:** el spinner usa `AKC_Save` ("Guardar") como `alternative-text`. Funciona, pero un texto como "Guardando" describiría mejor el estado.

## 12. Pendiente de validar

- Qué pasa con `lightning-record-edit-form.submit()` cuando la validación del cliente falla: si emite `error` o si deja el modal bloqueado con `isSaving = true`.
- Qué perfiles pueden editar `Account.AnnualRevenue` en la org (no lo da ningún permission set del repo).
- Si guardar sin cambiar el valor genera de todas formas un update en Account y dispara los triggers.

---

Generado por IA: requiere revisión humana
