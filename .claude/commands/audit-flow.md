---
description: Auditoría de un Flow desde su metadata XML
argument-hint: [ruta al .flow-meta.xml]
---

Analiza el Flow en: $ARGUMENTS
Reporta, con el nombre del elemento afectado:

1. Consultas (Get Records) o DML (Create/Update/Delete) dentro de loops.
2. Elementos sin fault path.
3. Criterios de entrada demasiado amplios.
4. Riesgo de recursión o actualizaciones del mismo registro.
5. Choques con triggers del mismo objeto en force-app/main/default/triggers.
6. Mantenibilidad: nombres, descripciones, complejidad.
   Cierra con una recomendación: mantener en Flow, simplificar o migrar a Apex, y por qué.
   No generes XML nuevo.
