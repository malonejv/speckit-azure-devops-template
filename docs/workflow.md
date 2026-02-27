# Flujo de Trabajo: Speckit + Azure DevOps + Git

## Objetivo

Usar Speckit como única fuente de verdad para requisitos y planificación.
Git almacena todas las especificaciones, planes y tareas.
Azure DevOps refleja únicamente la estructura y el estado de ejecución.

Azure DevOps NO es la fuente de verdad.

---

## Mapeo de Artefactos

Speckit → Azure DevOps

- spec → Feature
- plan → PBI
- tasks → Task

La jerarquía y relaciones deben mantenerse siempre.

---

## Reglas Globales

- Las specs, planes y tareas viven exclusivamente en `main`
- El código solo vive en ramas
- Nunca generar specs o planes dentro de ramas feature
- Nunca ejecutar implementación desde `main`
- Azure DevOps se sincroniza automáticamente desde Git
- Todos los elementos deben tener IDs estables y persistentes

---

## Flujo de Refinamiento (Modo Frío)

1. Checkout a `main`
2. Pull de últimos cambios
3. Ejecutar comandos Speckit:

   /speckit.specify  
   /speckit.plan  
   /speckit.tasks

4. Revisar artefactos generados
5. Commit con prefijo:

   chore(spec): refinar definición de feature  
   chore(plan): actualizar desglose  
   chore(tasks): regenerar tareas

6. Push a `main`

7. Un webhook o pipeline debe:
   - Leer specs
   - Crear o actualizar Features en Azure DevOps
   - Leer planes
   - Crear o actualizar PBIs bajo cada Feature
   - Leer tasks
   - Crear o actualizar Tasks bajo cada PBI
   - Mantener IDs existentes para evitar duplicados

---

## Planificación de Sprint (Modo Operativo)

En Azure DevOps:

- Reordenar PBIs en el backlog
- Mover PBIs seleccionados al sprint
- Cambiar estados (Approved, Committed, etc.)

Speckit NO modifica estados.

Los estados pertenecen exclusivamente a Azure DevOps.

---

## Validación de Dependencias

Antes de iniciar el sprint:

Speckit puede:

- Leer PBIs del sprint desde Azure DevOps
- Analizar dependencias declaradas
- Detectar prerequisitos faltantes
- Sugerir ajustes

Cualquier ajuste estructural debe:

- Modificarse en `main`
- Hacer commit
- Sincronizar nuevamente

---

## Flujo de Implementación (Modo Caliente)

Para cada PBI:

1. Crear rama manualmente:

   feature/<id-pbi>-<nombre-corto>

2. Checkout a la rama

3. Ejecutar:

   /speckit.implement <id-pbi>

4. Implementar tareas

5. Commits normales de desarrollo

6. Pull Request → `develop`

Nunca ejecutar implementación desde `main`.

---

## Estrategia de Ramas

main

- fuente de verdad de specs, planes y tareas
- sin código funcional nuevo

develop

- rama de integración

feature/\*

- implementación de PBIs

fix/\*

- correcciones

release/\*

- preparación de versiones

Los artefactos Speckit viven solo en `main`.

El código vive solo en ramas de trabajo.

---

## Responsabilidades

Speckit

- estructura
- requisitos
- descomposición

Azure DevOps

- priorización
- asignación
- estado de ejecución

Git

- versionado
- aislamiento
- merges

Nunca mezclar responsabilidades.

---

## Modelo Mental

Modo Frío (pensar) → main + Speckit  
Modo Caliente (codar) → ramas + Git  
Seguimiento → Azure DevOps

Las specs definen la realidad.  
Los planes definen la estructura.  
Las tareas definen el trabajo.  
Las ramas implementan el trabajo.  
DevOps refleja el progreso.
