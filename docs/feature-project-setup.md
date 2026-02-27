# Feature: Configuración del proyecto y repositorio

**Tipo**: Infraestructura / DevOps
**Prioridad**: Bloqueante (debe completarse antes del primer sprint)
**Rama**: `chore/project-setup` o commits directos en `main`

Esta feature no es funcionalidad del producto sino configuración del
proyecto. No requiere spec de Speckit. Se gestiona directamente como
Feature en Azure DevOps con PBIs y Tasks.

---

## PBI-01: Pipeline CI (Integración continua)

**Objetivo**: Configurar un pipeline de GitHub Actions que valide
automáticamente cada push y PR según las reglas del workflow.

**Referencia**: Workflows existentes en `YourProject-abandoned/.github/workflows/`

### Tareas

- [ ] T01.1: Crear `.github/workflows/ci.yml` con los siguientes jobs:

  **Job: build-and-test**
  - Trigger: push a `master`, `develop`, `release/*` y PRs a
    `develop`/`master`.
  - Setup .NET (última LTS).
  - `dotnet restore` → `dotnet build --configuration Release` →
    `dotnet test` con resultados en formato TRX.
  - Publicar resultados de tests como artefacto.
  - Matrix: `ubuntu-latest` como mínimo (Windows opcional según
    constitución: Windows obligatorio, Linux/macOS deseable).

  **Job: code-quality** (solo en PRs)
  - `dotnet format --verify-no-changes`
  - `dotnet build` con `TreatWarningsAsErrors=true`

- [ ] T01.2: Configurar protección de rama `develop`:
  - Requerir PR para merge.
  - Requerir que el pipeline CI pase antes de merge.

- [ ] T01.3: Configurar protección de rama `master`:
  - Requerir PR para merge.
  - Requerir que el pipeline CI pase.
  - Solo merge desde `release/*` o `fix/*`.

**Commit sugerido**: `chore(ci): configure CI pipeline for build, test and code quality`

---

## PBI-02: Pipeline de release (paquete en GitHub)

**Objetivo**: Configurar un pipeline que genere y publique paquetes
(NuGet + binarios) en GitHub Releases y GitHub Packages.

**Referencia**: `YourProject-abandoned/.github/workflows/ci-cd.yml` y
`release.yml`

### Tareas

- [ ] T02.1: Crear `.github/workflows/release.yml` con los siguientes
  jobs:

  **Job: package-release-candidate** (ramas `release/*`)
  - Extraer versión del nombre de rama.
  - Calcular número RC (release candidate).
  - `dotnet pack` con sufijo `-rcN`.
  - Push a GitHub Packages (NuGet).
  - Crear draft release en GitHub (prerelease: true).

  **Job: package-and-release** (tags `v*.*.*`)
  - Extraer versión del tag.
  - `dotnet pack` versión final.
  - Publicar binarios self-contained para:
    - win-x64
    - win-arm64
    - linux-x64
    - linux-arm64
    - osx-x64
    - osx-arm64
    - framework-dependent (zip)
  - Generar checksums SHA-256.
  - Push NuGet a GitHub Packages.
  - Crear GitHub Release con binarios, nupkg y checksums.

- [ ] T02.2: Configurar el `.csproj` principal con las propiedades
  necesarias para dotnet tool:
  - `PackAsTool=true`
  - `ToolCommandName=YourProject`
  - `PackageId=<YourProject>`
  - Versión inicial `0.1.0`.

- [ ] T02.3: Crear `.github/workflows/prerelease.yml` para tags
  `v*.*.*-*` (alpha, beta, rc):
  - Build + test.
  - Pack + push a GitHub Packages.
  - Publicar binarios reducidos (win-x64, linux-x64, osx-arm64).
  - Crear GitHub Release con `prerelease: true`.

**Commit sugerido**: `chore(ci): configure release pipeline with GitHub Packages and Releases`

---

## PBI-03: Webhook de sincronización con Azure DevOps

**Objetivo**: Implementar un mecanismo que sincronice automáticamente
los artefactos Speckit (specs, planes, tareas) con Azure DevOps al
hacer push a `main`.

**Referencia**: [workflow.md](workflow.md) — sección "Flujo de
Refinamiento", paso 7.

### Tareas

- [ ] T03.1: Diseñar el mapeo de artefactos a work items:

  | Artefacto Speckit      | Ruta en repo                          | Work item en DevOps |
  |------------------------|---------------------------------------|---------------------|
  | spec.md                | `specs/<id>-<nombre>/spec.md`         | Feature             |
  | plan.md                | `specs/<id>-<nombre>/plan.md`         | PBI (bajo Feature)  |
  | tasks.md (cada tarea)  | `specs/<id>-<nombre>/tasks.md`        | Task (bajo PBI)     |

  Definir cómo se extraen título, descripción y estado de cada
  artefacto markdown.

- [ ] T03.2: Crear GitHub Action o script que:
  - Se ejecute en push a `main` cuando cambien archivos en `specs/`.
  - Parse los archivos markdown (spec.md, plan.md, tasks.md).
  - Use la API REST de Azure DevOps para crear/actualizar work items.
  - Mantenga un archivo de mapping (`specs/.devops-mapping.json`)
    con los IDs de Azure DevOps para evitar duplicados.
  - Respete la jerarquía: Feature → PBI → Task.

- [ ] T03.3: Crear `.github/workflows/sync-devops.yml`:
  - Trigger: push a `main` con paths `specs/**`.
  - Ejecutar el script de sincronización.
  - Requiere secret `AZURE_DEVOPS_PAT` con permisos de escritura
    en work items.
  - Organización: `<your-org>`, proyecto: `<YourProject>`.

- [ ] T03.4: Documentar en `docs/devops-sync.md`:
  - Cómo funciona la sincronización.
  - Cómo configurar el PAT de Azure DevOps.
  - Qué pasa si falla (idempotencia, reintentos).
  - Cómo se mapean los estados.

**Commit sugerido**: `chore(devops): configure webhook for specs sync with Azure DevOps`

---

## PBI-04: Configuración inicial del repositorio

**Objetivo**: Preparar la estructura base del repositorio para el
desarrollo.

### Tareas

- [ ] T04.1: Crear rama `develop` a partir de `master`.

- [ ] T04.2: Configurar `.gitignore` para .NET:
  - bin/, obj/, publish/
  - *.user, *.suo
  - .vs/, .idea/
  - *.db (SQLite de índice)

- [ ] T04.3: Crear `.editorconfig` con reglas de formato para C#.

- [ ] T04.4: Crear solución .NET (`<YourProject>.sln`) con estructura
  inicial de proyectos (vacíos, solo scaffolding):
  - `src/<YourProject>/<YourProject>.csproj` (aplicación principal)
  - `tests/<YourProject>.Tests/<YourProject>.Tests.csproj` (tests)

- [ ] T04.5: Configurar `Directory.Build.props` con propiedades
  compartidas (TargetFramework, LangVersion, Nullable, etc.).

**Commit sugerido**: `chore: initialize repository structure and .NET solution`

---

## Orden de ejecución

```text
PBI-04 (setup repo)
    ├── PBI-01 (CI pipeline)
    │       └── PBI-02 (release pipeline)
    └── PBI-03 (webhook DevOps sync)
```

1. **PBI-04** primero: sin estructura de repo no hay nada que buildear.
2. **PBI-01** segundo: CI debe funcionar antes de crear ramas feature.
3. **PBI-02** en paralelo o después de PBI-01: release depende de CI.
4. **PBI-03** puede ejecutarse en paralelo con PBI-01: solo necesita
   que existan specs en el repo (ya existen).

---

## Notas

- Esta feature NO pasa por Speckit (`/speckit.specify`). Es
  infraestructura del proyecto.
- Los commits van directamente a `main` con prefijo `chore(ci):`,
  `chore(devops):` o `chore:`.
- Una vez completado PBI-04 y PBI-01, el equipo puede empezar a
  trabajar en las specs del producto (SPEC-001 en adelante).
