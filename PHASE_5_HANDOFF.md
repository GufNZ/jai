# Jai Parser Phase 5 Handoff

**Checkpoint: 2026-12-09. Work is paused.** The latest request was to export context, not resume implementation.
On the new machine, resume only when asked.
The previous implementation request was to complete Phase 5 in a few semantically bounded batches at a time, validating, committing and pushing as each batch was ready.
Do not start Phase 6 under that request.

Note that there was a small amount of continued phase 5 work done since this handoff was drafted - verify current progress.

## Restore the Workspace

- Open the Jai SDK checkout root in VS Code.
The root is `D:/jai` (Cygwin path `/cygdrive/d/jai`).
`modules/Jai_Parser` is a Git submodule, not an ordinary directory in the parent repository.
Initialise the recorded submodule on a fresh checkout with `git submodule update --init --recursive -- modules/Jai_Parser`.
Before future commits, verify the parser's branch and upstream; a fresh submodule checkout may be detached.
- At export, root `main` and `origin/main` were at `251a8f6`; the gitlink and parser `main`/`origin/main` were at `78fb2b1`.
The `export` parser commit only added `chat.7z`.
The last Phase 5 code checkpoint is root `6151f22`, parser `65d1edf`.
The parser was clean; unrelated untracked files in the root were intentionally left alone and will not be present in a fresh clone unless transferred separately.
- Confirm SDK and tool availability rather than assuming the Git checkout ships every platform's binary.
The Windows compiler was `jai` on `PATH`; `JAI` can override the runner's compiler path.
The Linux runs used `bin/jai-linux`, Jai beta `0.3.002` (built 2026-12-06), in WSL Ubuntu.
The Git remotes and hook setup are machine configuration; verify them before committing or pushing.
- Start with the [migration plan](modules/Jai_Parser/CACHE_MIGRATION_PLAN.md#L176), [authored X traces](modules/Jai_Parser/CACHE_CONTRACTS.md#L1342), [correctness gates](modules/Jai_Parser/CACHE_ARCHITECTURE.md#L801), and [test entrypoints](modules/Jai_Parser/examples/README.md).
The implementation plan and live code supersede older design-draft notes.
Phase 5 implements milestone 4; milestone numbers in older design logs were one higher.

## What Is Done

The service-owned compute worker and independent shutdown reaper are implemented, with condition-variable waits, required/optional FIFO selection, cooperative cancellation, mailbox-validated delivery, off-gate cleanup, pinned lifetimes and reserved shutdown.
Production imports do not include test controls.
`TEST_HOOKS` enables deterministic instrumentation; `REAL_WORKER` exercises native execution with hooks.
The primary `X1`-`X8` traces are covered, but primary coverage does **not** close the per-boundary qualification or negative-control requirements.

| Parser commit | Change and evidence |
| --- | --- |
| `2ed5f18` and earlier | Exact partial-free source-admission matrices for source-update, registration, provider-array and provider-revision backing.  Paired coverage includes retry on/off, direct and blocking callbacks, lifecycle and frontier changes, quota saturation/recovery and capacity growth.  The no-quota combined frontier-first control ran 32 injected cases per Windows backend. |
| `c6509cd` | Fixed a flaky `test_terminal_owner_frees` oracle: ordinary release attains `.SELECTED` on a sentinel task, proving the previous compute cleanup has finished.  Exact frees are checked before resuming; shutdown/retirement overlap cases are unchanged.  Full Linux-local service: `run.fiticU`, 12/12.  Windows: `run.w1QSgb`, 12/12 plus static checks. |
| `69199b8` | Paired three-way publication/lifecycle/quota races with `prefer_stale_source_frontier`; `run.qkzYzq` logged 64 injected cases per Windows backend, across lifecycle actions, quotas, callback modes and retry settings.  The control changes the winner, not the exact-free or no-retry/no-ticket assertions. |
| `d2f0124` | `X1`: `.WAIT_SLEEP` signals while holding the session gate immediately before the condition wait, so publication cannot acquire it until the waiter enters the native wait.  `run.2Bl2ww`: 12/12 Windows configurations.  Added scoped `C3`/`C5` evidence, not closure. |
| `fe89afe` | Linux `strace -f -e trace=execve,execveat` on the optimised real-worker trace executable passed all `T` and `V` traces, including `T8` unsupported semantics/evaluation.  The only executable launch was the runner.  `/bin/sh -c '/bin/true & wait'` proved the observer captured a child launch. |
| `65d1edf` | `X1`: `.WAITER_ATTACHED` holds `observe_ticket` after registration and before pending return.  Force publication, then assert a live waiter and exactly one completion for its slot and generation.  `run.K2hWhX`: both worker logs show the new assertion passed; 12/12 Windows configurations and static checks passed. |

`C3` evidence includes `T5` retained exact results after newer publication and stale-generation rejection, `T6`/`T7` shared cancellation and duplicate/late delivery handling, `V7` caller input release, and `X3`/`X8` retirement and final allocation accounting.
`C5` evidence includes syntax publication, cancellation, supersession, failed analysis without rolling back accepted source, and `T8` explicit unsupported outcomes without new tasks or a compiler launch.
Linux process tracing is not Windows or macOS process evidence.
Store eviction/rehydration and store-failure branches of `T5`/`T8` belong to Phase 6; broader acceptance belongs to Phase 7.

## Resume Here

1. **Next edit was not applied:** add the `X1` lost-wake negative control.
Inspect `wait` and `Test_Boundary` in [the coordinator](modules/Jai_Parser/service/coordinator.jai) and `test_registration_and_wait` in [the worker fixture](modules/Jai_Parser/examples/service_worker_test.jai).
Hypothesis: if a test-only fault skips the repoll after `.WAIT_ARMING`, the waiter sees a stale pending observation and reaches `.WAIT_SLEEP` even though publication already completed.
Hold `.PUBLICATION` until `.WAIT_ARMING` is attained, publish and observe `.PUBLISHED`, then resume the waiter.
Use `.WAIT_SLEEP` to detect the bad path and an explicit wake under the gate to recover it; don't let the control hang or rely on a timeout as its oracle.
Verify the ordinary path returns the exact terminal observation without sleeping and the control detects the skipped check.
Keep the fault strictly test-only.
2. Compare the [open X qualification checklist](modules/Jai_Parser/CACHE_MIGRATION_PLAN.md#L363) and [owner allocation audit](modules/Jai_Parser/CACHE_MIGRATION_PLAN.md#L566) with the authored traces and actual fixtures.
Identify missing work by boundary, not by the number of test variants: provider construction/transfer, source and analysis admission, identities, results, candidates, task and queue backing, and per-path gate/lifetime ordering.
Some broad unchecked parents already have extensive checked children; add concrete unchecked leaves where a real gap remains.
Do not mark a parent done from a green service matrix alone.
3. Close `C3`/`C5` and Phase 5 only after the applicable `X1`-`X8` barriers are attained in both orderings with discriminating controls, including duplicate/late completions and allocator/provider failures; rerun real-worker `T1`-`T8`, assert zero owned allocations after final release, and record the evidence in the plan.
Do not silently promote historical run results to verification of newer code.

## Build, Test and Publish

Select the **Local** VS Code session target and use its integrated Bash via `run_in_terminal`, in `sync` mode for one-shot commands.
Do not substitute execution subagents or VS Code tasks.
Use short commands, an explicit working directory where it matters, and `pwsh` rather than `powershell` if needed.
Native Windows Git uses `D:/...` for `-C`, not `/cygdrive/...`.
Run file diffs and `diff --check` inside the parser repository; a root diff won't show nested file changes.
Preserve user changes; use `apply_patch` for manual edits, then immediately run the narrowest relevant executable check.
Keep the user updated before tool batches and edits and after roughly 3-5 calls or 30 seconds.

From the parser `examples` directory:

```bash
./run_all_tests.sh --batch-pool --jobs=4 --summary
./run_all_tests.sh --service --jobs=4 --summary
./run_all_tests.sh --check --jobs=4
git -C .. diff --check
```

Use `x64` or `llvm` to narrow a run; default validation covers both.
Keep native exit status when filtering output (`set -o pipefail`).
Keep full logs for inspection and filter agent-facing output only.
If the terminal shows just a prompt, `^C`, a missing capture or `outcome_unknown`, load `terminal_last_command` via tool search, verify it is the intended command, and check whether the old compiler/tests are still running before retrying.
Historical scrollback is not a fresh result.
Avoid top-level `exit` in the shared shell.
Compile once per unchanged driver/configuration and reuse the successful build across runtime modes; never run a stale executable after a failed build.

**Linux:** stage SDK `bin` and `modules` from the actual checkout onto a Linux-local filesystem in a fresh `mktemp -d` directory; exclude `.git` and `.build`.
In the same WSL invocation, run from the staged parser `examples` directory with `JAI` set to the staged `bin/jai-linux`.
The Windows-mounted checkout reported `EPOCH_UNAVAILABLE`; a fresh Linux-local copy worked.
The cause was not isolated, so don't attribute it solely to filesystem durability.
A separate WSL call did not retain the prior `/tmp` staging directory.
To repeat the child-launch check, compile `service_traces_test.jai` with `-o -llvm`, then trace only the resulting program with `- real-worker`, not the build.
`strace` was obtained without elevation using `apt-get download strace` and `dpkg-deb -x` in temporary storage.
Logs under `.build` and temporary Linux staging may not transfer with Git.

**Commit workflow:** before each approved commit, confirm the root index is empty and inspect **all** modified and untracked submodule files.
The root hook may stage everything inside a dirty submodule in noninteractive mode.
From the SDK root, with the intended hooks enabled:

```bash
git commit --allow-empty -m 'phase 5 progress...' && git push
git rev-parse HEAD origin/main
git ls-tree HEAD modules/Jai_Parser
git -C modules/Jai_Parser status --short --branch
```

The hook stages, commits and pushes the submodule, then records its gitlink in the root commit.
Verify the final root hash (the hook may rewrite it), the gitlink and the pushed submodule status.
Do not stage unrelated root files, disable hooks or include this handoff by accident.
The handoff itself was not authorised for commit or push.

## Service and Jai Gotchas

- `compute_job` delivers and wakes waiters before off-gate `cleanup_owned`.
Terminal notification alone does not prove the worker has finished cleanup.
`cleanup_owned` detaches lists under the session gate and destroys them off-gate with `cleanup_pins`; the release path may compete to detach the same retired objects.
Preserve the exact-free-by-release oracle and attain the correct barrier, rather than weakening the assertion.
- In delegate-free probes, require non-null `old_memory`.
Guard allocation-failure ordinals against nested exact-free callback allocations (`Registration_Probe.guard`, or `cleanup_callback_running` on the relevant fixture), but **keep** the nested allocations in the owner ledger.
Snapshots may legitimately differ by the competitor's recycled slot or shutdown's reserved `IN_FLIGHT_OPERATIONS` charge returning at `.STOPPED`; reject unrelated changes.
A held terminal operation ticket does not retain its in-flight charge; await competing analyses before taking retry-relative ledger baselines.
- Use block-taking `lock`/`unlock` macros with explicit `#code`, macro-local `defer` and `#insert`.
Expanding a macro containing `defer` directly inside a `defer` body leaked recursive Windows gate holds.
Use an ordinary helper for deferred cleanup and put the scoped macro in that helper.
For call pins, use the existing caller-scope `#expand`/backticked `defer` pattern.
- `array_free` takes the descriptor value and does not reset it.
When detaching dynamic-array backing under a gate for off-gate free, reset the entire descriptor, including the allocator, by assigning a default-initialised variable of the exact type.
Reserved capacity does not allow indexing past `.count`.
Use `array_add` or resize.
Nested byte slices and returned slices need real backing, not an inline nonconstant array literal that goes out of scope.
Use named backing arrays within the fixture lifetime or owned `NewArray(count, Type)` storage for returns.
Initialise independent snapshot pools with `set_allocators(*storage, upstream)` before switching context.
- Use postfix casts (`value.(Type)`), `xx` where appropriate, and mask a shifted wide value with `& 0xFF` before casting to `u8`.
Checked Jai casts can fail on high-byte tokens, so test those.
Unpack multi-return calls before forwarding return values.
`:=` declares every result; use `=` when assigning existing variables.
Use `#if` for differing concrete `Handle(K)` arms.
Inspect declared enum tags rather than inventing success sentinels.
`assert` needs an actual `bool`; use `!!value` as needed.
- Style: tabs for indentation/alignment, braced control flow, final newline, spaces around standalone `=`, preserve `:=`, and no space in array type spellings (`[]u8`, `[..]Entry`).
Use one field per line for multi-member structs and enums, named fields when omitting intentional defaults, direct `#import`, and uppercase hex digits with lowercase `0x`.
Two blank lines after early-outs at the scope exited, one after consecutive defers; chop multiline expressions and enclosing calls with one argument/member per line.
Prefer positive `ifx`, `if value == { case ... }` for constant alternatives, and `#through` for grouped cases.
Name non-obvious multiple return values without changing body semantics.
- In Jai docs use backticks for code identifiers, `Handle(T)` notation, `[]u8` for raw content, `string` for text, `s64` with `-1` for unset numeric fields, nullable pointers for other optional backing, and explicit returned error indications rather than exceptions.
Call node/helper creation routines **builder functions**.
Use two spaces between prose sentences.
Keep TODOs actionable: unchecked parents need concrete unchecked descendants, checked evidence remains checked.

## Related Parser Work, Only If Resumed

- Use the bounded Jai differential runner in the [parser README](modules/Jai_Parser/README.md), not an unbounded direct compile of the entire differential harness or the old PowerShell wrappers.
Defaults are up to four workers, 16 fixtures per batch, 2 GiB commit cap, and 30 seconds per phase.
Preserve raw logs and retained failure fixtures.
Interactive output is one row per configured worker plus one coloured summary; at exit leave only the final summary.
Verify real Cygwin/MSYS PTY handling when touching output, including the PTY pipe fallback when `GetConsoleMode` fails.
For Windows log tailing use a separate noninherited reader with `FILE_SHARE_READ | FILE_SHARE_WRITE`; close writers before whole-file assertions, and after job termination await the primary process handle explicitly.
- The compiler is closed source and symbols will not be provided.
Do not reopen requests for symbols, compiler source, maintainer contact, or external submission.
Native process commitment growth was observed in a compiler-only probe, not attributed to a specific owner or proven to be a leak.
A redirected `jai -version` may legitimately emit no stdout despite exit 0.
- Parser AST comparison uses independent concrete parser/compiler layouts; do not reinterpret concrete `Parser_*` nodes as `Code_*`.
Separate source syntax from compiler-only metadata and verify new fixtures actually compile when claiming compiler parity.
The AST reuse oracle uses queued, bidirectional pointer mapping to avoid recursive binding-graph stack overflow.
Benchmark observations are not an AST-copy keep/drop decision.
- The current lexer option is `USE_SIMD` (default `true`), with x64 AVX-512F/BW, AVX2, SSE2 and scalar selection subject to OS and input/scratch bounds.
Old forced-width flags are historical.
Lossless reconstruction uses `preceding_trivia` plus `original_text`, including EOF
The separate external adapter work remains deferred: token-only colon spans and line comments excluding the terminating newline are intentional conventions, not regressions to fix in Phase 5.

## Saved User Preferences - to be remembered in memories

This portable reference brings together the saved `jai_style.md` and `coding_style.md` preferences.
Carry these forward independently of whether Phase 5 resumes.

### Markdown, Prose and Checklists

- Use New Zealand English (`en-NZ`), not US English (`en-US`), in prose, documentation and responses.
Preserve code identifiers and quoted source text.
- Use tabs only for indentation in every file type, including Markdown.
Never indent or align with spaces; only tabs.
Ordinary spaces between words or around syntax are not indentation.
Always end newly created files with a final newline.
- Use two spaces after terminal punctuation when the next prose sentence follows on the same line, including in TODO notes.
Backtick all type names and other code identifiers in prose and responses, including operations, functions, fields and member paths, variables, constants and enum tags, even in tables and checklists.
Preserve existing code spans and fences; leave ordinary words unquoted.
- Add concrete, actionable TODO checkboxes when broad work splits into distinct tasks.
Preserve completed statuses and keep parents open until implementation and verification are complete.
An unchecked parent must have a concrete unchecked descendant, not only checked descendants; otherwise close the parent or record what is actually left.
Keep individual leaves atomic.
- In Jai designs and docs use `Handle(T)`, `Call(T)` and `Borrowed(T)`, not angle-bracket generics.
Use `[]u8` for raw content and `string` for text, not a generic `bytes` type.
Use `#type,distinct` for identifiers and tokens that must not be confused.
Represent float bits as plain `u32` or `u64`; hex-float encoding is for on-disk text formats only.
- Do not invent `Optional(T)` or exceptions for Jai.
Use `s64` with `-1` for unset numeric fields, nullable `*T` for other unset-capable fields, and explicit returned indications the caller must check, such as `success: bool, result: T` (always put the bool first).
- Call Jai node/helper creation routines **builder functions** and use `builder_function_routes` for the parser architecture's draft capability label.
Preserve the genuine C/C++ term **constructor** when discussing those languages.

### Jai Layout and Syntax

- Use tabs for indentation and all column alignment, including struct fields and tagged-union arms.
Use single spaces for ordinary syntax.
Write each member on its own line in enum definitions and structs with more than one member.
- Close up array type indicators and element types, including in casts: `[]u8`, `[..]Entry`, `[8]u8`, `[][]u8`.
Do not apply this to indexing or literal source text.
Use uppercase hex digits with a lowercase `0x` prefix, and prefer direct `#import` statements over namespaced imports.
- Space standalone `=` in assignments, default values, named fields and named procedure/import arguments, for example `.{field = value}`.
Do not change compound operators, strings, here strings, comments, or shell assignments.
Preserve `:=`: token-equivalence checks alone will not catch a split into `: =`, because the lexer sees two tokens.
An equals-spacing formatter must explicitly keep or rejoin the pair without stripping intervening comments or newlines.
- Use braced bodies for new `if`, `for` and other control flow, even single-line bodies.
Leave existing control-flow style alone unless the change needs it.
Parenthesise multiline `if` conditions, put the closing `)` on its own line aligned with `if`, and put wrapped operators at the start of continuation lines.
- Chop multiline calls, print-like calls, initialisers and definitions: one argument or member per line, with the closing delimiter alone at the indentation of the line containing the opener.
This applies recursively: a multiline struct literal, `#code` block or other expression makes its enclosing expression multiline too.
- Leave two blank lines after any statement containing an early-out (return, break, continue), unless it's the last statement in a block.  Do this for any statement containing (even indirectly) an early-out - i.e. statements all the way out to the proc root scope for return, or all the way out to the containing loop if break or continue.
Use one blank line after a consecutive run of `defer` statements and normally after multiline calls, struct literals and control-flow blocks.
Do not add extra blank lines immediately before a closing `}`.
- The RHS determines whether a declaration or assignment needs a semicolon; `:`, `::`, `:=`, `: =`, `=` do not impose one by themselves.
Procedure bodies, structs, enums and here strings are self-terminating.
Ordinary expressions and bodyless procedure signatures still need semicolons.
Jai assignments are statements, not expressions: do not use chained assignments such as `a = b = c` in expression fixtures.

### Jai Idioms

- Prefer named struct literals to repeated initialisation assignments.
Preserve required deep copies, allocations and defaults, and keep subsequent mutations separate.
Positional initialisers require every field even when defaults are declared; named initialisers can omit fields to inherit defaults.
Keep full positional rows where compact and useful, not empty positional placeholders.
Track fixture cleanup and named/default versus positional semantics in TODOs.
- Prefer implicit `it` in numeric loops unless a name improves clarity, and implicit `it_index` for collection indices.
Prefer `if value == { case ... }` to repeated equality/return chains when labels are compile-time constants.
Runtime strings can match string-literal cases directly (see [the SDK case example](how_to/027_if_case.jai)); do not introduce enum/index dispatch just for strings.
Use explicit `#through` for grouped cases; empty cases do not fall through on their own.
- Prefer `return (ifx ... then ... else ...)` for simple conditional return pairs.
Prefer positive `ifx` conditions and swap branches to remove leading `!`; apply De Morgan's law as needed without changing short-circuit guards or evaluation order.
Prefer multiline `ifx` except for short expressions embedded in arguments.
Omit `then` or `else` only when Jai's omitted-branch semantics preserve the result (the default/zero value).
- Prefer truthiness in conditions: `value`, `flags & MASK`, `!value`, `!(flags & MASK)`, and `items.count` for nonemptiness.
Preserve meaningful numeric or sentinel comparisons and fixture source text.
Where an actual `bool` is needed, including inferred booleans, assignments, returns, `assert`, or book-formatted output, use `!!value`, `!!(flags & MASK)` or `!!items.count`; `&&` and `||` already produce `bool`.
Do not sum a raw collection count when the intended contribution is zero or one.
- Use explicit postfix casts (`value.(Type)`), not `cast(Type) value`.
Keep `xx` where appropriate and avoid redundant literal casts: representable literals adapt to the assignment context; otherwise they default to `s64`.
Assignment context does not always propagate through `ifx`; when needed, use `xx (ifx ...)` at the typed boundary.
To sum boolean flags, cast the first operand (`flag.(s64)`) and use `xx` for the rest, for example `flag.(s64) + xx another_flag + xx !!items.count`.
`xx` binds tighter than addition and comparison, and `xx + xx` has no concrete operand type even with a typed result.
Bounds checks include `xx`; mask shifted bytes with `& 0xFF` before narrowing to `u8`, or use existing encoding helpers.
Include high-byte tokens in identity tests.
- Name returns in signatures with more than two results, or with exactly two results neither of which is `bool`, unless a small procedure's result meanings are obvious.
This is annotation only; do not rewrite bodies to use named returns.
Explicitly unpack and forward each result (`ok, value, error := helper(); return ok, value, error;`), never `return helper();` for multiple results.
`:=` declares every name; use distinct names or predeclare the new result and use `=`.
- Prefer `operator ==` and derived `!=` for ordinary equality.
Keep named domain comparisons for intentionally different equivalences, such as ignoring fields.
Derive a pure enum member count with `COUNT :: #run enum_names(EnumName).count;`, not an artificial member.
That counts declared names, not the maximum numeric value plus one; preserve sparse index bounds and semantic markers, and count explicit arrays when measuring their selected/ordered entries.
- Inspect declared enum tags before assuming a success sentinel or mapping a nested status; use a separate `bool` winner when appropriate.
Use `#if` for baked handle/type alternatives with different concrete fields: runtime `if` typechecks both branches, and `xx` cannot convert between distinct `Handle(K)` struct types.
- Refer to the `how_to`s and modules src if more info about a jai topic is needed.

### Jai Ownership and Fixture Details

- Use named local byte arrays for nested slice fixtures, not inline `u8.[...]` inside aggregate literals.
Use owned `NewArray` backing for returned slices, including slices inside returned structs; nonconstant local literals may fail under optimised LLVM.
Construct pointer/count slices explicitly as `string.{data = ..., count = ...}` or `([]Element).{data = ..., count = ...}`.
Spreading a `string` into `array_add` does not append its bytes; use existing byte helpers or iterate explicitly.
For backspace and BEL use `\x08` and `\x07`, not `\b` or `\a`.
- In beta `0.2.030`, detach `[..]Entry` storage by assigning an exact-type default-initialised variable, not `.{} ` or `.[]`.
Populate dynamic-array descriptor fields directly, not with a unary `.{data = ..., count = ..., allocated = ...}` literal.
`array_free` takes the value without resetting it; `array_reset` clears storage, count and capacity but retains the remembered allocator.
For shared backing freed off-gate, detach the entire descriptor including the allocator.
Reserved capacity does not allow indexing at `.count`; append with `array_add` or resize first.
- Use `#expand` with caller-scope `` `defer `` for paired call pins such as `enter_call`/`leave_call`.
Mutex wrappers must take a `body: Code` block, as in `lock(mutex, #code { ... })` and matching `unlock`, with macro-local `defer` and `#insert body`; do not require a caller-created scope and a separate scope macro.
Beta `0.2.030` requires the explicit `#code` at the call site.
Do not expand either wrapper within a `defer` body: call an ordinary cleanup helper and use the wrapper inside it.
Beta `0.3.x` deprecates using `` `defer `` over using the new Scope semantics - see the top of D:\jai\CHANGELOG.txt for more info.
- `free` can forward null storage.
Real-free probes must require non-null `old_memory`; guard the outer failure ordinal with the cleanup probe's `running` flag when they share an allocator callback.
`Registration_Probe.guard` is the provider clone-array example.
Keep reentrant allocations in the owner ledger.
Await competing analyses before checking retry-relative charges; a retained terminal ticket does not keep its `IN_FLIGHT_OPERATIONS` charge.
- Compute parser fixture offsets and other simple values in Jai (for example, from the source prefix's `.count`) and run the Jai suite; do not invoke Node just to calculate constants.
Anchor patches in large test files at the function with `@@` when release/cleanup blocks repeat.
In resolver edits, replace a unique target line with the full new block when a function anchor is insufficient, then check the exact function and run a focused compile.
Never parallelise patches to the same file.

### Shell, Audit and Test Output

- prefer bash over powershell
- Use `pwsh`, not `powershell`.
PowerShell audits should set `$ErrorActionPreference = "Stop"`, never use the automatic `$Error` as a loop variable, and construct Markdown fence patterns with `[string]::new([char]96, 3)` rather than double-quoted literal backticks.
- Run commands directly in the user's persistent VS Code Bash via `run_in_terminal`, with `jai` on `PATH`; use `mode = "sync"` for one-shot builds/tests and `mode = "async"` only for persistent servers/watchers.
Do not substitute execution subagents or VS Code tasks.
For missing/incomplete captures, a bare prompt or `^C`, load `terminal_last_command` via `tool_search` if needed, then confirm its command and exit status before retrying.
The tool reports the active terminal, which may be another session.
In the user's Bash, `grep` is aliased to `grep -E`; use `Grep` for fixed-string selection/counting with `-F`/`-c`.
- Prefer a single `./run_all_tests.sh ...` invocation for parser checks.
Extend the runner with options when needed rather than constructing a large inline command; keep `pipefail`, filtering, raw logs and exit-status handling inside it.
Filter or summarise tool output for the agent, but give the user unfiltered compiler/test output for manual runs.
Compile an unchanged test driver once, reuse that build across runtime modes (such as `--self-test` and `--all`), and rebuild after source or build-option changes.
Never run after an unchecked or failed compile.
Preserve worker-index `START` and resource/admission lines while debugging workers.
- Differential runner interactive output is one row per configured worker plus one coloured summary (five rows for four workers).
Show last-launched category completed/selected fixtures, overall completed/total fixtures, completed/total jobs and launched jobs.
Remove the worker rows at exit, leaving only the final coloured summary; keep full diagnostics in raw logs, not appended scrollback.
Detect Cygwin/MSYS PTY pipes when `GetConsoleMode` fails, and validate real PTY output including completion/status messages.
- Tail Windows child logs with a separate non-inherited `CreateFileW` reader using `FILE_SHARE_READ | FILE_SHARE_WRITE`.
The SDK's `read_entire_file` can fail while a `GENERIC_WRITE` handle remains open; close writers before whole-file assertions.
After killing a job, await the primary process handle within the drain deadline: zero active processes in job accounting can precede the handle being signalled.
