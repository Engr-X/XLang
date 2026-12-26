# Semantic Check Design

Status: planned. Run after namespace imports, type binding, and selective imports.

## Pass order

| Pass | Traversal | Output |
| --- | --- | --- |
| 1. MemberCheck | Field, function, and constructor declarations | Duplicate field names and invalid modifiers |
| 2. FieldCheck | Static fields first, then instance fields | Field types, resolved initializers and initialization dependency diagnostics |
| 3. BodyCheck | Constructors, initialization blocks and functions | Typed bodies, resolved calls and control flow |
| 4. StructLayout | Field blob sizes and layout prerequisites | Folded sizes, field offsets, alignment and total instance size |

`SemanticCheck` runs each pass across all normalized programs, including nested
programs, before starting the next pass.

### Shared ExpressionCheck

`FieldCheck` and `BodyCheck` call `ExpressionCheck` during their own traversals.
The caller supplies the current scope, receiver context and expected type when
available. The checker resolves names, fields, overloads and constructors,
validates visibility and receivers, and records inferred types and resolved
targets on the AST. It checks operands, arguments, assignments, writable targets,
casts, indexes and conditions. For blob sizes it checks name resolution and
integer types. Only `StructLayout` requires field sizes to be constant.

## 1. MemberCheck

Check for duplicate field names and validate modifiers and their combinations
on fields, functions, constructors, and parameters. Defer duplicate function and
constructor signatures to the unified duplicate declaration check.
Leave field initializers to FieldCheck and executable bodies to BodyCheck.

### Fields

- Reject duplicate field names within a type, regardless of field type.
- Report all declaration locations for each duplicate name.

## 2. FieldCheck

Run two traversals using the same recursive field checker. Visit static fields
across all programs first, then instance fields. For each field, check the
initializer against its declared type or infer the omitted type. Check any
blob size expression through `ExpressionCheck`.

### Recursive field resolution

Track each field's state across both traversals.

- `UNRESOLVED` — mark the field `RESOLVING` before checking its initializer.
- `RESOLVING` — if a required value depends on a field already on the active
  path, report the cycle with the relevant accesses. Diagnose circular type
  inference separately when the type itself cannot be determined.
- `RESOLVED` — reuse the checked field type and initialization requirements.

When an initializer needs another field's value, recursively check that field.
A declared type can settle type inference while the initializer still depends
on an unfinished value. Track failures so dependent checks can stop without
reporting the same error again.

### 2.1 Static fields

Check initializers in static scope. Reject uses of an implicit instance receiver.
Follow required field reads across types and files. For calls and constructor
invocations, request and cache initialization dependencies on demand.

### 2.2 Instance fields

Check initializers with the declaring type as the receiver. Reuse static field
results and check instance dependencies, including reads of unfinished fields.
Share the results across all constructors of the type.

### Initialization dependencies

An edge `A -> B` means that initializing A requires B's value. A reference to
B's type alone creates no such edge.

- Include `clinit` (the class static initializer) and any static initialization blocks.
  Before a clinit node exists in the AST, summarize the corresponding static field initializers.
- Track initialization progress: a clinit assigning its own fields is normal execution,
  not automatically a cycle. Distinguish completed fields from pending prerequisites.
- Include indirect dependencies through functions, constructors, and instance initializers.
- Compute reusable call summaries; propagate dependencies to a fixed point for recursive calls.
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

Arrows represent required initialization dependencies.

| Case | Expected result |
| --- | --- |
| Static field reads its own value before initialization | Reject during static field checking |
| `A.x -> B.y -> A.x` through direct static reads with declared types | Reject during static field checking and report both accesses |
| Instance field initializers require each other's values | Reject during instance field checking |
| `A.clinit -> B.clinit -> A.clinit`, requiring unfinished initialization | Reject |
| Static initializer calls a function that reads the same pending field | Reject |
| `A.x -> constructor B -> A.x` | Reject |
| Direct or indirect constructor delegation cycle | Reject when delegation is supported |
| Acyclic initialization chain | Accept when it respects the selected initialization-order policy |
| clinit assigns its own fields and reads fields already initialized | Accept; no artificial ownership cycle |
| Ordinary recursion with no initialization prerequisite cycle | Do not report an initialization cycle |

## 3. BodyCheck

Check each constructor and function body with its own lexical scopes, expected
return type, loop depth and receiver context. When supported, check each
`static {}` block in static scope and each `init {}` block in instance scope.
Use `StatementCheck` for statements and control flow. Delegate expressions to
`ExpressionCheck` with the current scope and receiver context.

- Register function and constructor parameters in declaration order before entering
  the body. Register them even when the declaration has no body.
- Process local declarations in source order and maintain block scopes. Use the
  same scope insertion rules and duplicate-variable diagnostic for parameters
  and locals. This also catches a local redeclaring a parameter in the same scope.
- Verify that variable references resolve to declarations allowed at their use sites.
- Infer omitted local types from initializers; diagnose cases without enough information.
- Check each return value against the callable's return rules.
- Propagate fallthrough, return, break, and continue outcomes through blocks and branches.
- Reject invalid break/continue and non-void functions that may fall through.
- Detect unreachable statements from the same flow results.
- Visit all components of unexpanded for loops and multi-variable declarations if present.
- Allow runtime sizes for local blobs such as `val buffer: blob[n]` where
  `n` is an integer parameter. Keep the expression for allocation at runtime.
- Reuse any call targets and dependency summaries already computed during FieldCheck.

## 4. StructLayout

### Fold field blob sizes

Every `blob` field in a struct or class must have a fixed byte count known at
compile time. This applies to both static and instance fields. Visit field
declarations only. Local blobs in executable bodies may be dynamically allocated.
Use an array for a field whose length must be chosen at runtime.

For example, given these fields in the same struct,

```x
val a = 10
val size: blob[a * 10]
```

follow the resolved reference to `a`, evaluate its constant initializer and fold
`a * 10` to `100`. Replace the size expression in the field's `BlobType` with
an integer literal and set its `memSize` to 100. The resulting field is
`val size: blob[100]`. Preserve the original source location for diagnostics.
An immutable field initialized from a runtime value cannot supply a constant size.

Do not report an undefined variable again as a non-constant field size.

- Collect compile-time value dependencies from blob field size expressions.
- Collect layout dependencies from by-value fields and `sizeof(Type)` expressions.
  Pointer fields require the target pointer size, not the pointed-to type's completed layout.
- Distinguish initialization, constant-value, and layout dependencies. Ordinary runtime
  initialization does not make a value usable as a compile-time constant.
- Detect cycles in required constant/layout dependencies, including mixed cases such as
  `struct layout -> blob size -> sizeof(the same struct)`.
- Evaluate acyclic prerequisites in dependency order, caching constant values and layouts.
- Accept blob sizes that evaluate to compile-time constants, such as `blob[16]` and
  `blob[4 * 8]`, and references permitted by the language's constant-expression rules.
- If a validly resolved expression depends on runtime values, report
  `FIELD_SIZE_NOT_CONSTANT` through `fieldSizeNoneConstant`, highlighting only its expression.
- Diagnose dependency cycles separately from non-constant expressions. Skip dependent
  layout calculations after an error instead of emitting cascaded size errors.
- Validate the resulting size's integer type, supported range, and arithmetic overflow.
  Decide explicitly whether zero-size blobs are allowed.
- Write back only successfully evaluated sizes. Leave invalid expressions intact.

### Compute layout

StructLayout uses the folded sizes to compute instance-field offsets, alignment
and total instance size. Static fields have separate storage. Resolve any layout
prerequisites for `sizeof` on demand and cache completed layouts.

### Planned layout tests

| Case | Expected result |
| --- | --- |
| Field `blob[a * 10]` with `val a = 10` | Rewrite to `blob[100]` and record 100 bytes |
| Static or instance blob field size reads a runtime value | Report FIELD_SIZE_NOT_CONSTANT on the size expression |
| Local `blob[n]` with integer parameter `n` | Keep the runtime size expression and allow dynamic allocation |
| Blob field size references an undefined variable | Report during FieldCheck and skip dependent size evaluation |
| Blob size requires sizeof its own incomplete struct | Report a layout dependency cycle |
| Two structs contain each other by value | Report a layout dependency cycle |
| A struct holds a pointer to itself | Allow; no recursive by-value layout requirement |

## Imports and future work

- Import validation belongs to binding; no separate import-check pass here.
- Allow `cos(int) as fun1` and `cos(double) as fun1` as overloads of the same alias.
- Complete selective field-import validation and retain bound targets before relying on them.
- PackageTree already checks duplicate type paths.
- Add inheritance and override checks before BodyCheck when those features are implemented.
- Add generic constraint/instantiation checks when template expansion is implemented.
- Constant-expression eligibility and target alignment rules must be specified for layout evaluation.

## Diagnostics

Continue checking independent declarations within a pass. Record local failures so
one error does not suppress unrelated diagnostics. Stop dependent work on invalid
inputs; gate later passes when their prerequisites have failed.
