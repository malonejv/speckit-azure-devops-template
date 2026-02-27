# CLAUDE.md — Project Template

## Project

This is a Speckit-based project template for software development with Claude Code.

- **Repository**: [Update with your repository URL]
- **DevOps**: [Update with your Azure DevOps organization and project]

---

## Flujo de trabajo

### Fuente de verdad

- **Speckit + Git** son la fuente de verdad para requisitos y planificación.
- **Azure DevOps** refleja estructura y estado de ejecución (NO es fuente de verdad).
- Mapeo: `spec → Feature`, `plan → PBI`, `tasks → Task`.

### Reglas globales

- Specs, planes y tareas viven **solo en `main`**.
- El código vive **solo en ramas**.
- Nunca generar specs/planes en ramas feature.
- Nunca implementar desde `main`.
- Todos los elementos deben tener IDs estables y persistentes.

### Modos de trabajo

| Modo | Acción | Dónde |
|------|--------|-------|
| **Frío** (pensar) | Refinar specs, planes, tareas | `main` + Speckit |
| **Caliente** (codar) | Implementar PBIs | ramas + Git |
| **Seguimiento** | Priorización, asignación, estados | Azure DevOps |

### Refinamiento (Modo Frío)

1. Checkout a `main`, pull últimos cambios.
2. Ejecutar: `/speckit.specify`, `/speckit.plan`, `/speckit.tasks`.
3. Revisar artefactos generados.
4. Commit con prefijos: `chore(spec):`, `chore(plan):`, `chore(tasks):`.
5. Push a `main`.

### Implementación (Modo Caliente)

1. Crear rama: `feature/<id-pbi>-<nombre-corto>`.
2. Ejecutar: `/speckit.implement <id-pbi>`.
3. Implementar tareas, commits normales.
4. Pull Request → `develop`.

### Estrategia de ramas

- `main` — fuente de verdad de specs/planes/tareas, sin código nuevo.
- `develop` — rama de integración.
- `feature/*` — implementación de PBIs.
- `fix/*` — correcciones.
- `release/*` — preparación de versiones.

---

## Conventions for Claude

- Always read files before modifying code.
- Respect separation of responsibilities between modules.
- Do not mix planning artifacts with code implementation.
- Confirm before destructive actions (delete files, force push).
- Follow the commit prefixes established in the workflow.

### Code Style

- **Variables**: Must be in English.
- **Method, class, and property names**: In English.
- **String messages**: User messages and logs in English.
- **Code comments**: In English.
- **Technical documentation**: In English.
- **Avoid unnecessary comments**: Code should be self-explanatory.
- **Keep methods small and cohesive**: One responsibility per method.
