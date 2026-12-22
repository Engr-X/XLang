# Semantic Check Design

Status: planned. Run after namespace imports, type binding, and selective imports.

## Pass order

| Pass | Traversal | Output |
| --- | --- | --- |
| 1. DeclarationCheck | Field, function, and constructor registries; no bodies or initializers | Validated field and overload tables |
| 2. BodyCheck | Field initializers, function bodies, constructor bodies, and clinit bodies when represented | Expression types, resolved member references, control flow |
| 3. DependencyCheck | Bound initialization and call dependencies | Initialization and constructor cycle diagnostics |
| 4. StructLayout | Struct fields, resolved size expressions, and layout prerequisites | Constant field sizes, offsets, alignment, and struct memSize |

Visit each normalized program, including nested programs, once when collecting each
pass's inputs. Dependency analysis may then iterate its graphs without rewalking the AST.

## 1. DeclarationCheck

Check fields, functions, and constructors in one pass over each program. Keep a
field name set and one signature set shared by functions and constructors.
Share parameter validation between functions and constructors. Do not enter initializers
or bodies until declaration tables for all programs are available.

### Fields

- Reject duplicate field names within a type, regardless of field type.
- Report all declaration locations for each duplicate name.
- Validate field modifiers and storage types.
- Allow blob field declarations provisionally; defer constant-size validation until the final StructLayout pass.

### Functions and constructors

- Use the name and ordered parameter types as the signature key.
- Constructors use `__init__`. Prepend the declaring type for constructors and instance functions.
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
- Verify that variable references resolve to declarations allowed at their use sites.
  Report undefined variables here, including references inside blob size expressions.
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
- Check size-expression types, but defer their constant values and `sizeof` layout results.

## 3. DependencyCheck

Run a separate traversal after BodyCheck has resolved variable references and call
targets. This pass checks initialization and constructor cycles only; it does not
evaluate blob sizes, assign field offsets, or calculate struct memSize.

### Initialization and constructor dependencies

An initialization edge `A -> B` means initializing A requires B; it is not merely
a reference to B's type.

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

## 4. StructLayout (final pass)

Start a new traversal after BodyCheck and DependencyCheck succeed. All variable
references and expression types must already be validated. Compute struct memSize
here, not during declaration checking or initialization-cycle analysis.

Process struct layouts in prerequisite order; cache completed layouts. Layout-cycle
guards prevent infinite recursion during size calculation and are distinct from
static-initialization and constructor-cycle checks in pass 3.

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
- Compute instance-field offsets, alignment, and total struct size only after prerequisites
  are known. Static fields have separate storage and do not contribute to instance size.
- Keep unresolved sizes as `-1` until computation succeeds; `Type.equals` still ignores size.

Outputs: evaluated blob sizes, instance-field offsets, alignment, and total struct memSize.
Resolve deferred sizeof results from completed layouts. Do not rerun initialization-cycle checking.

### Planned layout tests

| Case | Expected result |
| --- | --- |
| Blob field size is a literal or constant arithmetic expression | Evaluate and include it in layout |
| Blob field size reads a defined runtime variable | Report FIELD_SIZE_NOT_CONSTANT on the size expression |
| Blob field size references an undefined variable | Report during BodyCheck; skip dependent size evaluation |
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
