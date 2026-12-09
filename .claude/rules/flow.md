---
paths:
  - "force-app/**/flows/**"
---

# Reglas de Flow

## Antes de diseñar

- Pregunta al usuario si quiere una guía paso a paso para crear el Flow o el XML completo
- Pregunta lo que no está precisado
- Justifica el tipo de Flow (record-triggered before/after, screen, scheduled, autolaunched)

## Diseño

- Valores configurables en Custom Metadata, no fijos en el Flow
- Sin Get, Create, Update ni Delete dentro de loops
- Fault path en cada elemento que toque datos
- Revisa criterios de entrada, recursión y choques con triggers u otros Flows del mismo objeto
