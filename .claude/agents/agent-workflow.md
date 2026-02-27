# Agent Workflow

This document maps the execution flow between specialized agents during feature development.

---

## Workflow Phases

### Phase 1: Requirements Analysis (Modo Frío — `main` branch)

**Agent**: `product-analyst`

**Trigger**: User provides a new feature idea or high-level requirement

**Actions**:
1. Clarify vague requirements
2. Define feature scope and boundaries
3. Identify edge cases
4. Define acceptance criteria
5. Document constraints and assumptions

**Output**: Clear feature specification (`spec.md`)

**Next**: → `solution-architect`

---

### Phase 2: Architectural Design (Modo Frío — `main` branch)

**Agent**: `solution-architect`

**Trigger**: Feature specification is complete

**Actions**:
1. Define layered structure (Core, Application, Infrastructure, Presentation)
2. Establish layer boundaries and dependency rules
3. Define extension strategy for future UI changes
4. Design dependency injection strategy
5. Define project structure

**Output**: Solution structure proposal and architecture documentation

**Next**: → `backend-designer` + `console-ui` (parallel)

---

### Phase 3a: Domain Design (Modo Frío — `main` branch)

**Agent**: `backend-designer`

**Trigger**: Architecture is defined

**Actions**:
1. Define core domain models
2. Define service contracts and interfaces
3. Design use cases
4. Define data flow between layers
5. Define error and result models
6. Design cancellation strategy

**Output**: Entity definitions, service interfaces, use case specifications (`plan.md`)

**Next**: → `console-ui` (if not already started)

---

### Phase 3b: UI Design (Modo Frío — `main` branch)

**Agent**: `console-ui`

**Trigger**: Architecture and use cases are defined

**Actions**:
1. Define command structure
2. Design argument parsing rules
3. Design help documentation
4. Define output formatting
5. Define progress reporting
6. Define error display style

**Output**: Command map, input/output specifications

**Next**: → Wait for `backend-designer` to complete → `implementation-agent`

---

### Phase 4: Implementation (Modo Caliente — feature branch)

**Agent**: `implementation-agent`

**Trigger**: Running `/speckit.implement <id-pbi>` on feature branch

**Actions**:
1. Implement core models
2. Implement services and use cases
3. Implement infrastructure adapters
4. Implement console command handlers
5. Configure dependency injection
6. Configure logging
7. Add async/cancellation support

**Output**: Working C# code following architecture

**Next**: → `test-agent`

---

### Phase 5: Testing (Modo Caliente — feature branch)

**Agent**: `test-agent`

**Trigger**: Feature implementation is complete

**Actions**:
1. Design test strategy
2. Implement unit tests for core logic
3. Implement integration tests
4. Create test fixtures and mocks
5. Ensure test coverage targets are met

**Output**: Comprehensive test suite

**Next**: → `qa-reviewer`

---

### Phase 6: Quality Review (Modo Caliente — feature branch)

**Agent**: `qa-reviewer`

**Trigger**: Implementation and tests are complete

**Actions**:
1. Verify UI independence (no Console in Core)
2. Detect layer boundary violations
3. Identify code duplication
4. Check async/error handling correctness
5. Verify performance characteristics
6. Classify risks

**Output**: Structured review report with findings

**Next**:
- If issues found → `refactor-agent` or `implementation-agent`
- If clean → Proceed to PR

---

### Phase 7: Refactoring (Optional — feature branch)

**Agent**: `refactor-agent`

**Trigger**: QA review identified structural issues or technical debt

**Actions**:
1. Extract reusable components
2. Simplify duplicated logic
3. Improve naming clarity
4. Optimize performance safely
5. Improve async flow

**Output**: Improved code structure without behavior changes

**Next**: → `qa-reviewer` (for re-validation)

---

## Workflow Diagram

```
┌─────────────────┐
│ User Feature    │
│ Request         │
└────────┬────────┘
         │
         v
┌─────────────────────────┐
│ product-analyst         │  (Modo Frío / main)
│ Define requirements     │
└────────┬────────────────┘
         │
         v
┌─────────────────────────┐
│ solution-architect      │  (Modo Frío / main)
│ Design architecture     │
└────────┬────────────────┘
         │
         ├──────────────────────────────┐
         │                              │
         v                              v
┌──────────────────┐          ┌──────────────────┐
│ backend-designer │          │ console-ui       │
│ Domain design    │          │ UI design        │
└────────┬─────────┘          └────────┬─────────┘
         │                              │
         └──────────────┬───────────────┘
                        │
                        v
         ┌──────────────────────────────┐
         │ Create feature branch        │
         └──────────────┬───────────────┘
                        │
                        v
         ┌──────────────────────────────┐
         │ implementation-agent         │  (Modo Caliente / feature)
         │ Write C# code                │
         └──────────────┬───────────────┘
                        │
                        v
         ┌──────────────────────────────┐
         │ test-agent                   │  (Modo Caliente / feature)
         │ Write tests                  │
         └──────────────┬───────────────┘
                        │
                        v
         ┌──────────────────────────────┐
         │ qa-reviewer                  │  (Modo Caliente / feature)
         │ Review quality               │
         └──────────────┬───────────────┘
                        │
                        ├─── Issues? ───┐
                        │                │
                        NO               YES
                        │                │
                        │                v
                        │       ┌─────────────────┐
                        │       │ refactor-agent  │
                        │       │ Fix issues      │
                        │       └────────┬────────┘
                        │                │
                        │<───────────────┘
                        │
                        v
         ┌──────────────────────────────┐
         │ Pull Request → develop       │
         └──────────────────────────────┘
```

---

## Agent Invocation Examples

### Starting a new feature

```bash
# 1. Analyze requirements (Modo Frío on main)
/speckit.specify "Add fuzzy duplicate detection using pHash"

# Product analyst will clarify and document the feature

# 2. Design architecture and domain (Modo Frío on main)
/speckit.plan

# Solution architect → Backend designer → Console UI (in sequence)

# 3. Generate tasks
/speckit.tasks

# 4. Implement (Modo Caliente on feature branch)
git checkout -b feature/PBI-123-fuzzy-duplicates
/speckit.implement PBI-123

# Implementation agent → Test agent → QA reviewer → (Refactor if needed)
```

### Reviewing existing code

```bash
# Direct agent invocation for code review
Task tool with agent: qa-reviewer
Prompt: "Review the duplicate detection module for architectural violations"
```

### Refactoring without new features

```bash
# Direct agent invocation for refactoring
Task tool with agent: refactor-agent
Prompt: "Simplify the hash calculation logic in FileIndexer.cs"
```

---

## Key Rules

1. **Never skip phases**: Follow the workflow sequence unless explicitly justified.
2. **Modo Frío vs Caliente**: Design happens on `main`, implementation on feature branches.
3. **One agent, one responsibility**: Don't mix concerns (e.g., don't design architecture in implementation-agent).
4. **QA before merge**: Always run qa-reviewer before creating a Pull Request.
5. **Iterative refinement**: If QA finds issues, use refactor-agent or implementation-agent to fix, then re-review.
