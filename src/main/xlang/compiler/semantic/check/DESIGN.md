# Semantic Check Design

Status: planned. Run after namespace imports, type binding, and selective imports.

## Pass order

| Pass | Traversal | Output |
| --- | --- | --- |
| 1. DeclarationCheck | Field, function, and constructor registries; no bodies or initializers | Validated field and overload tables |
| 2. BodyCheck | Field initializers, function bodies, constructor bodies, and clinit bodies when represented | Expression types, resolved member references, control flow |
| 3. DependencyCheck | Bound initialization and call dependencies | Cycle diagnostics and initialization constraints |

Visit each normalized program, including nested programs, exactly once per pass.

## 1. DeclarationCheck

Check fields, functions, and constructors in one pass over each program. Keep three
separate duplicate tables: field names, function signatures, and constructor signatures.
Share parameter validation between functions and constructors. Do not enter initializers
or bodies until declaration tables for all programs are available.

### Fields

- Reject duplicate field names within a type, regardless of field type.
- Report all declaration locations for each duplicate name.
- Validate field modifiers and storage types.
- Reject `blob[expression]` as a field type under the current storage rules.

### Functions and constructors

- Function key: name + ordered parameter types.
- Constructor key: ordered parameter types.
- Return types and parameter names do not distinguish overloads.
- Use `Type.equals`; do not compare `memSize` or require layout to be known.
- Reject duplicate signatures and report every conflicting declaration.
- Check duplicate parameter names, parameter types, and allowed modifiers.
- Validate function return types and constructor-specific declaration rules.
- Do not enter bodies until all callable tables are available.

## 2. BodyCheck

Combine statement checking, expression checking, type deduction, return checking,
and control-flow analysis in one recursive traversal.

Context: current program/callable, expected return type, lexical scopes, loop depth,
and static or instance context.

- Register parameters and process local declarations in source order.
- Maintain block scopes; check duplicate local names and valid uses.
- Infer and record expression types bottom-up, using expected types where needed.
- Resolve fields, overloads, and constructors; validate visibility and receivers.
- Check operands, arguments, assignments, writable targets, casts, indexes, and conditions.
- Infer omitted local types from initializers; diagnose cases without enough information.
- Check field initializers against declared types and initialization scope rules.
- Check each return value against the callable's return rules.
- Propagate fallthrough, return, break, and continue outcomes through blocks and branches.
- Reject invalid break/continue and non-void functions that may fall through.
- Detect unreachable statements from the same flow results.
- Visit all components of unexpanded for loops and multi-variable declarations if present.
- Retain resolved field and call targets for dependency analysis.

## 3. DependencyCheck

Check static field initialization and constructor dependencies after call targets
are known. An edge `A -> B` means initializing A requires B; it is not merely a
reference to B's type.

- Collect static field reads from initializers, including cross-type references.
- Include `clinit` (the class static initializer) and any static initialization blocks.
  Before a clinit node exists in the AST, summarize the corresponding static field initializers.
- Track initialization progress: a clinit assigning its own fields is normal execution,
  not automatically a cycle. Distinguish completed fields from pending prerequisites.
- Include indirect dependencies through functions, constructors, and instance initializers.
- Compute reusable call summaries; propagate dependencies to a fixed point for recursive calls.
- Detect self-cycles and multi-node cycles using DFS or strongly connected components.
- Reject cyclic static initialization requirements, including mixed cycles such as
  `static field initializer -> constructor -> the same static field`.
- Check constructor initialization prerequisites and reads before instance fields are ready.
- When constructor delegation is supported, reject direct and indirect delegation cycles.
- When inheritance is supported, include base-constructor and base-field initialization order.
- Ordinary function recursion or an occurrence of `new` alone is not an initialization cycle.
- Diagnose cycles with the relevant field accesses and constructor/call locations.
- Keep unresolved dynamic dependencies explicit; do not claim they are cycle-free.

Open decisions: declaration-order versus dependency-ordered static initialization,
and the policy for conditional or dynamically dispatched initialization dependencies.
These rules must be settled before accepting potentially cyclic initialization.

### Planned cycle tests

These are test requirements for DependencyCheck, not implemented tests yet. Arrows
below represent actual prerequisites, not merely calls or membership in a class.

| Case | Expected result |
| --- | --- |
| Static field reads its own value before initialization | Reject |
| `A.x -> B.y -> A.x` | Reject and report both accesses |
| `A.clinit -> B.clinit -> A.clinit`, requiring unfinished initialization | Reject |
| Static initializer calls a function that reads the same pending field | Reject |
| `A.x -> constructor B -> A.x` | Reject |
| Direct or indirect constructor delegation cycle | Reject when delegation is supported |
| Acyclic initialization chain | Accept when it respects the selected initialization-order policy |
| clinit assigns its own fields and reads fields already initialized | Accept; no artificial ownership cycle |
| Ordinary recursion with no initialization prerequisite cycle | Do not report an initialization cycle |

Keep cycle detection after BodyCheck: declaration signatures alone cannot reveal
field reads or the targets of overloaded calls in initialization code.

## Imports and future work

- Import validation belongs to binding; no separate import-check pass here.
- Allow `cos(int) as fun1` and `cos(double) as fun1` as overloads of the same alias.
- Complete selective field-import validation and retain bound targets before relying on them.
- PackageTree already checks duplicate type paths.
- Add inheritance and override checks before BodyCheck when those features are implemented.
- Add generic constraint/instantiation checks when template expansion is implemented.
- Analyze storage layout separately: distinguish by-value dependencies from pointer references.
- Keep unknown sizes as `-1`; type identity must not depend on completed layout.

## Diagnostics

Continue checking independent declarations within a pass. Record local failures so
one error does not suppress unrelated diagnostics. Stop dependent work on invalid
inputs; gate later passes when their prerequisites have failed.
