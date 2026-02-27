# Product Specifications Guide

**Source**: [product-spec.md](product-spec.md), [product-requirements.md](product-requirements.md)
**Date**: [Update with current date]

This document outlines how to organize and create specifications using `/speckit.specify` for your project. Each spec becomes a Feature in Azure DevOps.

---

## Specification Map Template

| #   | Spec (short name)    | Description                      | Requirements Covered | Dependencies | Priority |
|-----|----------------------|----------------------------------|----------------------|--------------|----------|
| 001 | feature-name         | Brief description of the feature | RF-01, RF-02         | —            | P1       |
| 002 | another-feature      | Brief description                | RF-03                | 001          | P2       |

---

## How to Create Specifications

### 1. Define Your Features

Break down your product into logical features that can be:
- Independently specified
- Independently implemented
- Independently tested
- Mapped to Azure DevOps Features and PBIs

### 2. Create Spec Directory Structure

For each spec, create a directory under `specs/`:

```
specs/
└── 001-feature-name/
    ├── spec.md           # Feature specification
    ├── plan.md           # Implementation plan
    ├── tasks.md          # Task breakdown
    └── checklists/       # (optional) Feature checklists
```

### 3. Use Speckit Commands

```bash
# Create or update specification
/speckit.specify

# Create implementation plan
/speckit.plan

# Generate task breakdown
/speckit.tasks

# Generate checklist
/speckit.checklist
```

### 4. Recommended Execution Order

When you have multiple features with dependencies:

```text
SPEC-001 (foundation feature)
    ├── SPEC-002 (depends on 001)
    │       └── SPEC-003 (depends on 002)
    └── SPEC-004 (depends on 001)
```

Implement foundation features first, then build dependent features.

---

## Example: Feature Specification Template

### SPEC-001: [Feature Name]

**Status**: [Created / Pending / In Progress]

**Description**: Brief description of what this feature does and why it's needed.

**Functional Requirements**: RF-01, RF-02, RF-03
**Non-Functional Requirements**: NFR-01, NFR-02

**Dependencies**: [None / SPEC-XXX]

**Command to create**:
```bash
/speckit.specify
```

---

## Cross-Cutting Requirements

Some requirements apply to all specifications:

| Requirement  | Description                    | Validated In      |
|--------------|--------------------------------|-------------------|
| NFR-XX       | Architecture patterns          | All specs         |
| NFR-XX       | Testing standards              | All specs         |
| NFR-XX       | Code quality                   | All specs         |

---

## Notes

- Each spec should be independently valuable
- Keep specs focused on a single feature or capability
- Use dependencies to manage feature relationships
- Priority helps with implementation sequencing
