---
name: documentar-salesforce
description: Documenta un componente Salesforce específico (Apex, trigger, LWC, Flow, OmniStudio) o todo lo realizado en una funcionalidad nueva o corrección de bug que involucra varios archivos, con diagramas de conexión. Úsala cuando pidan documentar, ficha técnica, diagrama de componentes o "documenta lo que se hizo".
---

# Documentar Salesforce

## 1. Modo

- **Componente**: piden documentar un componente por nombre
- **Cambio**: piden documentar una funcionalidad nueva, un bug o "lo que se hizo" (puede incluir clave de ticket)
- Si no es claro, pregunta

## 2. Carpeta de salida

- Todo va en `documentacion/`, en la raíz del repo (fuera de `force-app/`)
- Si no existe, créala con: `README.md` (índice), `componentes/`, `cambios/`
- Componente: `documentacion/componentes/{Nombre}.md`
- Cambio: `documentacion/cambios/{CLAVE-o-nombre-kebab-case}.md`
- Si el archivo ya existe, actualízalo; no lo dupliques
- Al terminar, actualiza el índice en `documentacion/README.md`

## 3. Reglas

- Documenta solo lo que está en el código; no inventes comportamiento
- Lo que no puedas confirmar va en "Pendiente de validar"
- No modifiques metadata ni despliegues
- En español, Markdown; si una sección no aplica, escribe "No aplica"

## 4. Modo componente

Encabezado:

    # {Nombre}
    **Tipo:** Apex (Trigger | Handler | Servicio | Selector | Controller) | LWC | Flow | OmniScript | Integration Procedure | DataRaptor | FlexCard
    **Objeto(s):**
    **Última actualización:** {fecha}

Secciones, en este orden:

1. **Propósito**: qué problema de negocio resuelve, en 2 o 3 frases
2. **Quién lo usa**: usuarios o perfiles y componentes que lo llaman (con ruta)
3. **Qué usa**: clases, componentes, objetos, Custom Metadata, Labels, Named Credentials, sistemas externos
4. **Diagrama de conexiones**: `flowchart LR` con "Quién lo usa" a la izquierda, el componente al centro y "Qué usa" a la derecha
5. **Cómo funciona**: pasos numerados, o `sequenceDiagram` si hay 3 o más participantes
6. **Detalle por tipo**:
   - Apex: tabla `Método | Parámetros | Retorno | Excepciones | Descripción`; trigger: eventos y handler
   - LWC: propiedades `@api`, eventos que emite y escucha, fuente de datos (LDS / Apex, cacheable, refresco), targets
   - Flow: tipo y justificación, disparador, momento (before / after / async), criterio de entrada, subflows, Apex invocable, fault paths
   - OmniStudio: entradas y salidas (JSON de ejemplo), elementos en orden, IP y DataRaptors que llama
7. **Datos que lee y escribe**: tabla `Objeto | Operación | Campos | ¿Seguro con 200 registros?`
8. **Configuración**: Custom Metadata, Labels, Permission Sets
9. **Seguridad**: sharing, USER_MODE / FLS, permisos
10. **Pruebas**: clase de test o Jest, casos cubiertos y casos faltantes
11. **Pendiente de validar**

## 5. Modo cambio

### Identificar los archivos

1. Si el usuario los indica, usa esos
2. Si no, compara la rama actual con `main`: `git diff --name-only main...HEAD`
3. Muestra la lista de archivos y espera confirmación antes de documentar

### Documento del cambio

Encabezado:

    # {CLAVE o nombre}: {título corto}
    **Tipo:** Funcionalidad nueva | Corrección de bug
    **Rama:**
    **Fecha:**

Secciones, en este orden:

1. **Propósito**: qué se pidió y para quién
2. **Solo para bug — Causa y corrección**: síntoma, causa raíz encontrada en el código y qué se cambió para corregirla
3. **Componentes**: tabla `Componente | Tipo | Nuevo / Modificado | Qué cambió | Documento`
4. **Mapa de componentes**: `flowchart LR` con todos los componentes del cambio y sus vecinos directos; marca nuevos y modificados (ver sección 6)
5. **Flujo principal**: `sequenceDiagram` del caso principal
6. **Modelo de datos**: `erDiagram` si hay 2 o más objetos o se crearon campos u objetos
7. **Configuración**: Custom Metadata, Labels, Permission Sets agregados o modificados
8. **Cómo validarlo**: pasos para probar en la org y tests que cubren el cambio
9. **Pendiente de validar**

### Además

- Crea o actualiza el documento de modo componente de cada componente nuevo o modificado, y enlázalo desde la tabla "Componentes"

## 6. Diagramas (Mermaid)

### Evidencia de conexiones

Cada flecha debe salir del código:

- Trigger: `new XHandler()`
- Apex: llamadas a otras clases, `[SELECT ... FROM`, DML, `__mdt.getAll()`, `callout:`
- LWC: `import ... from '@salesforce/apex/Clase.metodo'`, `getRecord` / `updateRecord`, `<c-hijo>`, `dispatchEvent`, `lightning/messageService`
- Flow XML: `<actionCalls>`, `<subflows><flowName>`, `<recordLookups>` / `<recordUpdates>`, `<start><object>`
- OmniStudio: elementos IP / DataRaptor, data source de FlexCards
- Dinámicas (`Type.forName`, nombres en CMDT): línea punteada y "Pendiente de validar"

### Convenciones

- `-->` confirmada; `-.->` inferida
- Etiqueta cada flecha: `@wire`, `SOQL lee`, `DML update`, `evento`, `subflow`, `getAll()`
- Formas: Apex / LWC `[ ]`, objeto `[( )]`, Custom Metadata `{{ }}`, Flow `([ ])`
- Colores por tipo con `classDef`: apex azul, lwc verde, flow naranja, objeto morado, cmdt amarillo, externo gris
- Modo cambio: `classDef nuevo stroke:#2e7d32,stroke-width:3px,stroke-dasharray:5` y `classDef modificado stroke:#c62828,stroke-width:3px`; agrega leyenda debajo

### Sintaxis segura

- IDs sin espacios ni puntos; texto visible entre comillas: `Svc["AccountService (Apex)"]`
- Etiquetas con `( ) @ :` siempre entre comillas
- Máximo unos 15 nodos por diagrama; si hay más, divide por capa
- Un diagrama por bloque ```mermaid

## 7. Cierre

- Rutas de los archivos creados o actualizados
- Si se creó la carpeta `documentacion/`
- Lista de "Pendiente de validar"
- Termina con: "Generado por IA: requiere revisión humana"
