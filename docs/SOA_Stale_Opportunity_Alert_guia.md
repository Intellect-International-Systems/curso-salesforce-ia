# Guía: crear el flow `SOA_Stale_Opportunity_Alert` en Flow Builder

> Generado por IA: requiere revisión humana.

## Qué hace

Cada día revisa las oportunidades abiertas. Si una tiene **monto ≥ umbral** y lleva **N días o más sin cambiar de etapa**, envía una notificación en Salesforce al **owner** y a su **gerente**. Solo avisa **una vez por etapa**.

| Regla de negocio            | Dónde vive                                                         |
| --------------------------- | ------------------------------------------------------------------ |
| Umbral de monto (500.000)   | `Stale_Opportunity_Rule__mdt.Default.Min_Amount__c`                |
| Días sin cambio (14)        | `Stale_Opportunity_Rule__mdt.Default.Days_Without_Stage_Change__c` |
| "Ya se avisó en esta etapa" | `Opportunity.Stale_Alert_Stage__c`                                 |
| Notificación                | Custom Notification Type `Stale_Opportunity_Alert`                 |
| Textos del aviso            | Labels `SOA_NotificationTitle` y `SOA_NotificationBody`            |

### Por qué Schedule-Triggered Flow

- "Estancada" significa que algo **no** pasó durante N días. Un Flow con disparo por registro solo corre cuando alguien guarda la oportunidad, así que no puede detectar que no hubo cambios.
- Un _scheduled path_ tiene un offset fijo, por ejemplo +14 días. No puede leer el número de días desde el Custom Metadata, así que no sería configurable.
- Un flow programado que corre a diario sí detecta la inactividad y lee los valores del CMDT en cada ejecución.

## Diagrama

```
Start (diario 07:00, Opportunity, IsClosed = false)
  └─ Get Rule (CMDT "Default") ──fault──┐
      └─ Rule Found? ── no → fin         │
          └─ Is Stale? ── no → fin       │
              └─ Get Notification Type ──fault──┤
                  └─ Add Owner                   │
                      └─ Has Manager?            │
                          ├─ sí → Add Manager    │
                          └─ Send Notification ──fault──┤
                              └─ Update Opportunity ──fault──┤
                                                             └─ Handle Fault
```

## Antes de empezar

En la org ya deben estar desplegados el CMDT y su registro `Default`, el campo `Stale_Alert_Stage__c`, la notificación y los labels. Si falta algo, no vas a poder seleccionarlo en los pasos siguientes.

## Paso 1. Crear el flow

1. Ve a **Setup → Process Automation → Flows → New Flow**.
2. Elige **Schedule-Triggered Flow** y pulsa **Create**.
3. En la parte superior, cambia el lienzo a **Free-Form**. Es opcional, pero así es más fácil conectar varios fault paths al mismo elemento.

## Paso 2. Configurar el Start

Haz clic en el elemento **Start** y completa:

| Campo                  | Valor                         |
| ---------------------- | ----------------------------- |
| Start Date             | Mañana                        |
| Start Time             | 07:00 (hora de la org)        |
| Frequency              | Daily                         |
| Object                 | Opportunity                   |
| Condition Requirements | All Conditions Are Met (AND)  |
| Condition              | `IsClosed` **Equals** `False` |

> El filtro del Start no puede leer el CMDT. Por eso el monto y los días se comparan más adelante, en una fórmula.

## Paso 3. Crear los recursos

En **Toolbox → Manager → New Resource**, crea estos recursos:

### Constantes

| API Name                 | Tipo | Valor                     |
| ------------------------ | ---- | ------------------------- |
| `c_RuleName`             | Text | `Default`                 |
| `c_NotificationTypeName` | Text | `Stale_Opportunity_Alert` |

### Variables

| API Name         | Tipo | Colección | Uso                                 |
| ---------------- | ---- | --------- | ----------------------------------- |
| `v_RecipientIds` | Text | ✅ Sí     | IDs del owner y del gerente         |
| `v_FaultMessage` | Text | No        | Mensaje de error de los fault paths |

### Fórmulas

Crea primero `f_CurrentStage` y `f_DaysInStage`, porque las demás fórmulas las usan.

**`f_CurrentStage`**: Text

```
TEXT({!$Record.StageName})
```

**`f_DaysInStage`**: Number, 0 decimales

```
{!$Flow.CurrentDate} - IF(ISBLANK({!$Record.LastStageChangeDate}), DATEVALUE({!$Record.CreatedDate}), DATEVALUE({!$Record.LastStageChangeDate}))
```

**`f_Title`**: Text

```
{!$Label.SOA_NotificationTitle}
```

**`f_Body`**: Text

```
SUBSTITUTE(SUBSTITUTE(SUBSTITUTE({!$Label.SOA_NotificationBody}, "{0}", {!$Record.Name}), "{1}", TEXT({!f_DaysInStage})), "{2}", {!f_CurrentStage})
```

**`f_IsStale`**: Boolean. Créala después del Paso 4, porque usa `Get_Rule`.

```
AND(
    NOT(ISBLANK({!$Record.Amount})),
    {!$Record.Amount} >= {!Get_Rule.Min_Amount__c},
    {!f_DaysInStage} >= {!Get_Rule.Days_Without_Stage_Change__c},
    OR(
        ISBLANK({!$Record.Stale_Alert_Stage__c}),
        {!$Record.Stale_Alert_Stage__c} <> {!f_CurrentStage}
    )
)
```

## Paso 4. Get Records: `Get_Rule`

Agrega un elemento **Get Records** debajo del Start:

| Campo                     | Valor                                                  |
| ------------------------- | ------------------------------------------------------ |
| Label / API Name          | Get Rule / `Get_Rule`                                  |
| Object                    | Stale Opportunity Rule (`Stale_Opportunity_Rule__mdt`) |
| Condition                 | `DeveloperName` **Equals** `{!c_RuleName}`             |
| How Many Records to Store | Only the first record                                  |
| How to Store Record Data  | Automatically store all fields                         |

Después vuelve al Paso 3 y crea la fórmula `f_IsStale`.

## Paso 5. Decision: `Rule_Found`

| Campo            | Valor                                           |
| ---------------- | ----------------------------------------------- |
| Label / API Name | Rule Found? / `Rule_Found`                      |
| Outcome 1        | Label `Regla encontrada`, API `Rule_Exists`     |
| Condición        | `{!Get_Rule}` **Is Null** `False`               |
| Default Outcome  | `Sin regla` (no conectar nada: el flow termina) |

## Paso 6. Decision: `Is_Stale`

Conéctala a la salida **Regla encontrada**.

| Campo            | Valor                            |
| ---------------- | -------------------------------- |
| Label / API Name | Is Stale? / `Is_Stale`           |
| Outcome 1        | Label `Estancada`, API `Stale`   |
| Condición        | `{!f_IsStale}` **Equals** `True` |
| Default Outcome  | `No estancada` (sin conectar)    |

## Paso 7. Get Records: `Get_Notification_Type`

Conéctalo a la salida **Estancada**.

| Campo                     | Valor                                                  |
| ------------------------- | ------------------------------------------------------ |
| Label / API Name          | Get Notification Type / `Get_Notification_Type`        |
| Object                    | Custom Notification Type                               |
| Condition                 | `DeveloperName` **Equals** `{!c_NotificationTypeName}` |
| How Many Records to Store | Only the first record                                  |
| How to Store Record Data  | Choose fields and let Salesforce do the rest → `Id`    |

## Paso 8. Assignment: `Add_Owner`

| Campo            | Valor                                            |
| ---------------- | ------------------------------------------------ |
| Label / API Name | Add Owner / `Add_Owner`                          |
| Variable         | `{!v_RecipientIds}` **Add** `{!$Record.OwnerId}` |

## Paso 9. Decision: `Has_Manager`

| Campo            | Valor                                                      |
| ---------------- | ---------------------------------------------------------- |
| Label / API Name | Has Manager? / `Has_Manager`                               |
| Outcome 1        | Label `Con gerente`, API `Manager_Exists`                  |
| Condición        | `{!$Record.Owner.ManagerId}` **Is Null** `False`           |
| Default Outcome  | `Sin gerente` → conectar a **Send Notification** (Paso 11) |

## Paso 10. Assignment: `Add_Manager`

Conéctalo a la salida **Con gerente**.

| Campo            | Valor                                                    |
| ---------------- | -------------------------------------------------------- |
| Label / API Name | Add Manager / `Add_Manager`                              |
| Variable         | `{!v_RecipientIds}` **Add** `{!$Record.Owner.ManagerId}` |

## Paso 11. Action: `Send_Notification`

Agrega un elemento **Action**, busca **Send Custom Notification** y llega a él desde las dos ramas de `Has_Manager`.

| Parámetro                   | Valor                                   |
| --------------------------- | --------------------------------------- |
| Label / API Name            | Send Notification / `Send_Notification` |
| Custom Notification Type ID | `{!Get_Notification_Type.Id}`           |
| Recipient IDs               | `{!v_RecipientIds}`                     |
| Notification Title          | `{!f_Title}`                            |
| Notification Body           | `{!f_Body}`                             |
| Target ID                   | `{!$Record.Id}`                         |

## Paso 12. Update Records: `Update_Opportunity`

| Campo               | Valor                                                               |
| ------------------- | ------------------------------------------------------------------- |
| Label / API Name    | Update Opportunity / `Update_Opportunity`                           |
| How to Find Records | Specify conditions to identify records, and set fields individually |
| Object              | Opportunity                                                         |
| Condition           | `Id` **Equals** `{!$Record.Id}`                                     |
| Set Field Values    | `Stale_Alert_Stage__c` ← `{!f_CurrentStage}`                        |

> Este paso guarda la etapa en la que se avisó. Mientras la oportunidad no cambie de etapa, `f_IsStale` devuelve falso y no se repite el aviso.

## Paso 13. Fault paths → `Handle_Fault`

1. Crea un **Assignment** con Label `Handle Fault`, API `Handle_Fault`, y asígnale `{!v_FaultMessage}` **Equals** `{!$Flow.FaultMessage}`.
2. En cada uno de estos elementos, abre el menú del elemento y elige **Add Fault Path**, o arrastra el conector _Fault_, hasta `Handle_Fault`:
   - `Get_Rule`
   - `Get_Notification_Type`
   - `Send_Notification`
   - `Update_Opportunity`

> Las Decisions y los Assignments no tienen fault path.

## Paso 14. Guardar y probar

1. **Save** con Label `SOA Stale Opportunity Alert` y API Name `SOA_Stale_Opportunity_Alert`.
2. Prepara los datos de prueba:
   - Una oportunidad abierta con Amount 600.000.
   - En Setup → Custom Metadata Types → Stale Opportunity Rule → `Default`, cambia temporalmente los días a `0`.
3. Usa **Debug**, elige esa oportunidad como `$Record` y ejecuta.
4. Verifica:
   - La campana de notificaciones del owner, y la del gerente si tiene.
   - Que `Stale_Alert_Stage__c` = etapa actual.
5. Vuelve a ejecutar el Debug: **no** debe avisar de nuevo.
6. Cambia la etapa de la oportunidad y ejecútalo otra vez: **sí** debe avisar.
7. Vuelve a poner los días en `14` y **Activate**.

## Paso 15. Traer el flow al repo

```bash
sf project retrieve start --metadata Flow:SOA_Stale_Opportunity_Alert
```

El flow ya está en `manifest/package.xml` (tipo `Flow`).

## Casos de prueba

| #   | Caso                                                 | Resultado esperado      |
| --- | ---------------------------------------------------- | ----------------------- |
| 1   | Monto 600.000, 20 días en la etapa, sin aviso previo | Avisa a owner y gerente |
| 2   | Monto 400.000, 20 días                               | No avisa                |
| 3   | Monto 600.000, 5 días                                | No avisa                |
| 4   | Caso 1 ejecutado dos veces                           | Solo un aviso           |
| 5   | Caso 1, luego cambia de etapa y pasan N días         | Nuevo aviso             |
| 6   | Owner sin gerente                                    | Avisa solo al owner     |
| 7   | Amount vacío                                         | No avisa                |
| 8   | Oportunidad cerrada                                  | No entra al flow        |

## Criterios, recursión y choques

- **Criterios:** el monto y los días se leen del CMDT `Default`. Si ese registro no existe, el flow termina sin avisar y sin error.
- **Recursión:** `Update_Opportunity` solo cambia `Stale_Alert_Stage__c`, no `StageName`. Por eso no se reinicia `LastStageChangeDate` y el flow no se dispara a sí mismo, porque es programado y no se activa al guardar un registro.
- **Choques:** el Update dispara los triggers, flows y validation rules de Opportunity que existan. Si una validation rule bloquea el guardado, el error se va al fault path.
- **Límites:** los flows programados tienen un tope de 250.000 interviews por cada 24 horas, o 200 por licencia de usuario si ese número es mayor. Los Get Records se agrupan entre interviews del mismo lote.
