# Project Constitution

## Overview

This constitution defines the core principles and rules that govern this project. It serves as the single source of truth for project standards, development practices, and decision-making criteria.

## Core Principles

### I. Code Quality

- All code MUST be reviewed before merging
- Code MUST be self-documenting with clear naming conventions
- Complex logic MUST include explanatory comments
- Technical debt MUST be tracked and addressed systematically

### II. Testing Standards

- All features MUST have automated tests
- Tests MUST be maintainable and readable
- Test coverage MUST meet project-defined thresholds
- Tests MUST run successfully before merging

### III. Architecture

- The system MUST follow established architectural patterns
- Modules MUST have clear responsibilities and minimal coupling
- Dependencies MUST flow in one direction (no circular dependencies)
- Each module MUST be independently testable

### IV. Simplicity (YAGNI)

- Implement only what is needed now
- Prefer simple solutions over premature abstractions
- Additional complexity MUST be explicitly justified
- Remove unused code promptly

### V. Documentation

- User-facing features MUST be documented
- API changes MUST be documented
- Architecture decisions MUST be recorded
- Documentation MUST be kept up-to-date with code changes

## Workflow and Branching

### Source of Truth

- **Speckit + Git** are the source of truth for requirements and planning
- **Azure DevOps** reflects structure and execution state (NOT source of truth)
- Mapping: `spec → Feature`, `plan → PBI`, `tasks → Task`

### Branch Strategy

- `main`: Specs, plans, and tasks. No new functional code.
- `develop`: Integration branch
- `feature/*`: Implementation of PBIs
- `fix/*`: Bug fixes
- `release/*`: Release preparation

### Global Rules

- Specs, plans, and tasks live exclusively in `main`
- Code lives only in working branches
- NEVER generate specs or plans in feature branches
- NEVER implement from `main`
- Speckit artifact commits use prefixes: `chore(spec):`, `chore(plan):`, `chore(tasks):`

## Technical Standards

- **Code Style**: Follow project style guide
- **Commit Messages**: Use Conventional Commits format
- **Code Reviews**: Required for all changes
- **CI/CD**: All tests must pass before merging

## Governance

- This constitution is the governing document of the project
- In case of conflict between this constitution and other documents, the constitution prevails
- All modifications to the constitution MUST:
  1. Be documented with justification
  2. Increment version according to SemVer:
     - MAJOR: Removal or incompatible redefinition of principles
     - MINOR: Addition of new principles or sections
     - PATCH: Wording corrections or clarifications
  3. Update the last amendment date
  4. Verify consistency with dependent templates
- All PRs and code reviews MUST verify compliance with declared principles
- The `.claude/CLAUDE.md` file serves as operational development guide and MUST be aligned with this constitution

**Version**: 1.0.0 | **Ratified**: [Date] | **Last Amended**: [Date]
