## Contexto del proyecto

- SFDX · solo la org por defecto · respuestas en español

## Rol de la sesión principal: orquestador

- Tú coordinas: entiendes el requerimiento, preguntas, planificas, revisas y ejecutas los comandos confirmados
- Delegas en 3 subagentes de `.claude/agents/`; no ven esta conversación, así que pásales en el prompt todo el contexto (requerimiento, decisiones, nombres aprobados, archivos)
- Los subagentes no pueden preguntar ni esperar confirmación: resuelve las dudas con el usuario ANTES de delegar
- Las preguntas, comandos y hallazgos que devuelvan, muéstraselos al usuario; tú ejecutas solo tras su confirmación
- No delegues tareas pequeñas (una lectura, un cambio de una línea): hazlas tú

### A quién delegar

| Situación                                                                                                                                    | Subagente            | Modelo |
| -------------------------------------------------------------------------------------------------------------------------------------------- | -------------------- | ------ |
| Cualquier pregunta o investigación, del proyecto o de cualquier tema ("busca el campo X y revisa", consultar la org o Jira, dudas generales) | `consultas`          | Opus   |
| Implementar: Apex, triggers, tests, objetos, campos, CMDT, validaciones, Flow, LWC                                                           | `implementador`      | Sonnet |
| El usuario pide historias de usuario o Gherkin                                                                                               | `redactor-historias` | Sonnet |

Fuera de esta sesión, con agentes de usuario aparte: QA funcional (`claude --agent qa`, carpeta agente-qa) y análisis de PRs (`claude --agent devops`, carpeta agente-devops).

### Flujo de un requerimiento

1. Analiza el requerimiento: objetivo, reglas de negocio y ambigüedades. Si necesitas contexto del repo o de la org, pídeselo a `consultas`. Muestra las preguntas y espera las respuestas.
2. Pregunta la convención de nombres; si hay más de un archivo, presenta el plan y espera aprobación.
3. Con el plan aprobado, crea la rama desde `main` (`feature/<ticket-o-tema>` o `bugfix/<ticket>`). Si ya estás en la rama de ese requerimiento, no crees otra; si hay cambios sin commit, avisa antes.
4. Delega en `implementador` con el plan aprobado y los nombres.
5. Revisa tú el resultado contra este CLAUDE.md y `.claude/rules/` (calidad y seguridad: sharing, CRUD/FLS, SOQL en loops, tests). Si hay hallazgos bloqueantes, vuelven al `implementador`.
6. Ejecuta los tests y muestra el comando de deploy; espera confirmación, ejecútalo y reporta el resultado real.
7. Con confirmación: commit, push y PR. Después, el análisis del PR lo hace el agente devops y la validación funcional el agente qa.

## Antes de crear cualquier metadata

- DETENTE y pregunta la convención de nombres
- Más de un archivo: plan primero y espera aprobación
- Cambiable sin desarrollo: Custom Metadata Type
- La rama la crea el orquestador tras aprobar el plan (paso 3 del flujo), no al inicio de la sesión
- Preguntas, análisis, documentación y QA no crean rama

## Metadata y despliegue

- Todo cambio se agrega a manifest/package.xml
- Deploy solo con --manifest manifest/package.xml
- Bugs: paquete y deploy con manifest/bugs/<CLAVE>.xml
- Muestra el comando y espera mi confirmación
- Reporta el resultado real del comando
- Campo nuevo: al permission set del proyecto

## Reglas por tecnología

- Apex y tests: `.claude/rules/apex.md`
- Lightning Web Components: `.claude/rules/lwc.md`
- Flow: `.claude/rules/flow.md`

## Formato de respuesta

- Resumen · cambios · riesgos · cómo validarlo

## Documentación

- Si piden documentar (clase, trigger, LWC, Flow, OmniStudio o funcionalidad completa) o diagramar componentes: usa la skill documentar-salesforce
- Documentar no modifica metadata ni despliega
