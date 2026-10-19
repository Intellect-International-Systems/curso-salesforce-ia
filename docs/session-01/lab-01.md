# Lab 01 · Del requerimiento a la org

Trabajo individual, en tu repo y tu org. Duración: 28 minutos (min 64–92).

## Antes de empezar

- Estás en la rama `session-01` y ya guardaste tu `CLAUDE.md` con commit.
- `sf org display` responde sin errores con tu org por defecto.
- Tienes abierto `docs/session-01/requerimiento-cliente.md`.

## Parte 1 · Analiza (min 64–76)

Escribe tu propio prompt para Claude Code usando la anatomía vista en clase
(contexto, tarea, restricciones, formato). Lo que debes obtener:

1. Una historia de usuario por cada uno de los 7 puntos del requerimiento.
2. Criterios de aceptación **verificables**: con un número o una condición que se pueda probar.
3. La lista de metadata de Salesforce que necesita cada punto.

No crees nada todavía.

## Checkpoint (min 76)

Comparamos con la tabla de referencia que muestra el instructor.
Ajusta tus nombres API a esa tabla y escribe **1** en el chat.

## Parte 2 · Construye (min 76–92)

1. Pide a Claude que cree la metadata de los puntos 1 a 6 y que actualice `manifest/package.xml`.
2. Cuando Claude pregunte la convención de nombres, responde:
   "Usa los nombres de la tabla de referencia".
3. Revisa el plan antes de aprobarlo.
4. Confirma estos comandos cuando Claude los proponga:

```bash
sf project deploy start --manifest manifest/package.xml
sf org assign permset --name Curso_Developer
```

5. Si el deploy termina sin errores, escribe **2** en el chat.

## Si no llegas a tiempo

El instructor te indicará por chat privado que traigas la referencia y despliegues:

```bash
git checkout session-01-solution -- force-app manifest
sf project deploy start --manifest manifest/package.xml
sf org assign permset --name Curso_Developer
```

Sin esta metadata no podrás seguir la sesión 02.

## Nivel extendido

Pide a Claude las preguntas que le harías a negocio antes de construir. ¿Cuáles valen la pena?

## Después del lab: Demuéstralo

Completa `docs/session-01/demuestralo.md` siguiendo sus pasos.
