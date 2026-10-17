---
description: Revisión de Apex con el checklist del curso
argument-hint: [rama, archivo o diff a revisar]
---

Revisa el código Apex indicado: $ARGUMENTS
Si es una rama, compara con main usando `git diff main...<rama> -- force-app`.

Aplica este checklist y no omitas ningún punto:

1. Bulkificación: SOQL o DML dentro de loops.
2. Governor limits: consultas no selectivas, CPU, heap, callouts.
3. Sharing: `with sharing` declarado o justificado.
4. CRUD/FLS: `WITH USER_MODE`, `as user` o `stripInaccessible`.
5. SOQL injection: concatenación de input en SOQL dinámico.
6. IDs, URLs o valores de negocio hardcodeados.
7. Manejo de excepciones: catch vacíos o genéricos.
8. Tests: asserts de negocio, 200 registros, negativo, runAs.
9. Naming y responsabilidad única.
10. ApexDoc.

Formato de salida: tabla con archivo, línea, severidad (Bloqueante, Mayor, Menor),
hallazgo, por qué importa y corrección sugerida. Al final, veredicto: Aprobar o Rechazar.
Marca como "A verificar" lo que no puedas confirmar leyendo el código.
No modifiques archivos.
