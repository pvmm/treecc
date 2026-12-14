# Agent rules for TreeCC

This file records the behavior rules implemented in this repository. Read it
before changing the parser, SDCC handlers, or the actions module.

## CLI

* `treecc [--def <definitions.def>] <recipe.rec> [rule]`
* Definitions are optional; without `--def`, no definitions file is read.
* A trailing positional definitions file is still accepted for compatibility.
* The optional rule argument selects an action rule and defaults to `default`.
* The recipe file must have a `.rec` extension; a definitions file, when given,
  must have a `.def` extension.

## Global includes

* A global `include "<path>"` statement processes another recipe file at that
  point, like a C `#include`.
* Include paths are resolved relative to the file containing the `include`.
* Included files are parsed and dispatched separately, so syntax and command
  errors are reported with the included file's path and line.
* Recursive include cycles fail.

## Ruleset and module loading

* `ruleset` lists modules. A plain string loads a dynamic module named
  `libtreecc-module-<name>.so` from beside the executable or from
  `TREECC_MODULE_PATH`.
* A mapping `"<module>": <namespace>` loads `<module>` and aliases it to the
  given namespace. `"sdcc-4.2.0": sdcc` (and the legacy
  `"sdcc-bundle-4.2.0": sdcc`) loads the built-in SDCC Lua handlers, making
  `sdcc::*` commands available.
* `lua` loads the built-in `lua.lua` handlers.
* Commands with a `::` prefix must have a loaded handler; otherwise the run
  fails. Actions are dispatched only when their rule is selected.

## SDCC module

The compiler executable is found through `~/.config/treecc` (`[sdcc]` section,
`path` key), then through `PATH`, and finally falls back to
`/usr/libexec/sdcc/sdcc`.

### Target

`sdcc::target <name>` sets the active compiler target. Subsequent SDCC
compilations use `-m<name>` (for example, `sdcc::target z80` → `-mz80`).

### Compile and link options

`sdcc::compileopt <option> ...` (or `sdcc::compile-opt`) registers additional
SDCC compile parameters. Each later source or generated-function C compilation
passes them to SDCC.

`sdcc::link-opt [ <option> ... ]` registers additional SDCC link parameters.
For example, `sdcc::link-opt [ --no-std-crt0 ]` makes every later
`sdcc::link` pass `--no-std-crt0` to SDCC.

### Output prefix

`sdcc::output-prefix "<path>"` sets a prefix prepended to `output-to` and
`append-to` destinations in `sdcc::source` and `sdcc::function` (including
commands in included `.rec` files). It also controls where generated `out`
artifacts (`translations.h/.asm`, `defs.h/.asm`, `.rel/.lst/.ihx`) are written.
Absolute destination paths are not prefixed. `.INCLUDE(...)` content paths are
input paths and are not prefixed. The prefix must not be `.` (or equivalent),
since that would write generated outputs into the source directory.

### Source scope (`sdcc::source`)

* A source has an ID and must declare a destination with `output-to` or
  `append-to` (`filename` is accepted as a legacy alias for `output-to`).
  `output-to` creates/overwrites the file; `append-to` appends to it.
* `include-dirs`, `library-dirs`, `includes`, `delimiters`, `contents`,
  `trim-contents`, and `contents-interpolation` are stored in the source scope.
* `includes` is a string list; each entry becomes an `#include ...` line before
  everything else in the generated source, including `out/translations.h`.
  Bare names are quoted; values already wrapped as `"..."` or `<...>` are kept.
* `trim-contents` accepts `left`, `right`, or `both`.
* `contents-interpolation` defaults to `true`; `false` preserves variable
  references in contents.
* If `contents` is omitted, TreeCC looks for a default source file named
  `<id>.c` (or `<id>.asm` if `.c` does not exist) relative to the recipe. If
  `language c` or `language asm` is specified, only that extension is
  considered. If such a file exists, it is used as the source contents.
* If `contents` is omitted and no such default file exists, the source is
  treated as a target. A target has no source contents of its own; it is built
  by `append-to` from other sources or `sdcc::function` nodes and exists so
  actions can compile/link it by ID. A target must declare a destination
  (`output-to`/`append-to`/`filename`). When a target is compiled or linked,
  TreeCC warns `target file not used: <path>` if no `sdcc::function` or
  `sdcc::source` appends to that destination; the `.TARGET` attribute suppresses
  this warning.
* Every generated source begins with configured `includes` (if any), then
  `#include "out/translations.h"`, followed by any function signatures and then
  the source contents.
* Compilation is triggered by the `sdcc::compile <source-id>` action, not by
  closing the source scope. The generated file is compiled with SDCC into
  `out/<basename>.rel` (no linking). Include directories are passed with `-I`.
* The generated `out/<basename>.lst` is scanned for `_FUNCTION_<name>` symbols.
  A function's language is remembered from its destination path (`append-to` or
  `output-to`): a `.c` path means C, anything else means assembly. Each match
  produces `#define _USED_FUNCTION_<name> 1` in `out/defs.h` only for C
  functions and `.define _USED_FUNCTION_<name> /1/` in `out/defs.asm` only for
  assembly functions, so both kinds of code can test the usage guard.

### Function scope (`sdcc::function`)

* A function has an ID, optional `attributes`, optional `signature`,
  `delimiters`, required `contents`, and one or more destinations via
  `append-to` and/or `output-to`. Missing `contents` fails the run, and at
  least one destination is required.
* `contents` may be an inline blob or `.INCLUDE("<file name>")`. The file is
  read relative to the recipe that contains the command and is interpolated
  with the same variables as inline contents. The included file path must not
  be the same as any `append-to` or `output-to` destination.
* `attributes` accepts `.OPTIONAL`, `.SIZE`, and `.NOOVERWRITE`.
  `.NOOVERWRITE` makes any `output-to` destination fail if the target file
  already exists.
* For functions marked with `.SIZE`, TreeCC compiles each marked function as a
  scan unit and writes `<output-prefix>out/sizes.txt` (or `out/sizes.txt` by
  default) with lines in the form `<function_name> <bytes>`. Size is computed
  from emitted `.lst` byte columns (SDCC/SDASZ80 listing format); ASM scan
  compilation uses `-l` so a listing is produced.
* `$sdcc::function` and `${sdcc::function}` interpolate to the function name.
* `signature` text is prepended to every generated `sdcc::source` file.
* `append-to` appends the function contents to the path (creating parents).
  `output-to` creates/overwrites the target file with the function contents.
  The same destination path cannot be used by both `append-to` and `output-to`
  (or repeated in conflicting modes); such conflicts fail the run.
* A `.c` destination means C, anything else (for example `.asm`) means assembly.
  Language is inferred from all declared destinations.
* For each destination file, TreeCC includes defs and translations once at the
  beginning the first time the file is written during a run: `#include
  "out/defs.h"` / `#include "out/translations.h"` for C and `.include
  "out/defs.asm"` / `.include "out/translations.asm"` for assembly. Subsequent
  `append-to` writes to the same file append only the function content.
* When an optional function is registered, `out/translations.asm` is generated
  with one `.define <name> /__FUNCTION_<name>/` line per optional function. The
  double underscore matches SDCC's C-to-assembly symbol mangling of
  `_FUNCTION_<name>`.
* Assembly functions emit `.globl <name>` before their label so the symbol is
  exported to the linker; keyword substitution renames it to `__FUNCTION_<name>`.
* With `.OPTIONAL`, contents are wrapped in a usage guard:
  * C: `#ifdef _USED_FUNCTION_<name>` / `#endif`
  * Assembly: `.ifdef _USED_FUNCTION_<name>` / `.endif`
  The function name keeps its declared case; only `_FUNCTION_` / `_USED_FUNCTION_` prefixes are uppercase.
* Each function contributes
  `#define <name> _FUNCTION_<name>` to `out/translations.h`.
* `out/defs.h` and `out/translations.h` always begin with `#pragma once`.
  `out/defs.asm` and `out/translations.asm` use equivalent ASxxxx include
  guards (`.ifndef` / `.define` / `.endif`).

### Commands

* `sdcc::compile <source-id>` finds the `sdcc::source` with that ID and calls
  `sdcc -m<target>` with its output file, producing `out/<basename>.rel` and
  updating `out/defs.h` and `out/defs.asm` from the `.lst`.
* `sdcc::link <source-id-or-.rel|all>` invokes `sdcc -m<target>` with the
  source's `out/<basename>.rel` (or the given `.rel` path) plus the inputs from
  every `append-to` path declared by `sdcc::function` nodes: `.c` files are
  compiled separately to `out/<basename>_c.rel`, and `.asm` files are first
  assembled to `out/<basename>.rel` with the matching SDCC assembler (`sdasz80`
  for Z80 targets). Only `.rel` files are passed to the linker, so SDCC cannot
  overwrite the main object while compiling function sources. It writes
  `out/<basename>.ihx` (or `out/all.ihx` for `all`). `all` links every
  registered source's `.rel`. Source include directories are passed with `-I`.
* Compilation, assembly, and linking commands are echoed to stderr before they
  run, to make build debugging easier.
* `sdcc::clean`, `sdcc::ihx2rom`, `sdcc::openmsx`, and `sdcc::optional` are
  command placeholders that print a recognition message.

## Actions module

* Implemented in `modules/actions.lua`, always loaded as a built-in module.
* `actions` contains rule subcontexts such as `clean`, `default`, and `run`.
* Only the selected rule (third CLI argument, default `default`) is executed;
  commands inside other rules are not run during parsing.
* Commands inside a rule run in order.
* `include <rule>` runs that rule completely before continuing with the next
  command in the current rule.
* If a command's namespace has no loaded handler (for example `sdcc::compile`
  without an SDCC ruleset), running the rule fails.

## Tests

* Use the fake SDCC in `test/fixtures/fake-bin` for tests that should not need
  a real compiler. It creates `.rel`/`.lst` outputs for `-c -o`.
* Fake `sdcc`/`sdasz80` scripts must work with restricted `PATH` (ctest may set
  only the fake-bin dir and `HOME`) and should emit a deterministic default
  `.lst` with byte lines so `.SIZE` parsing works.
* Run `ctest --test-dir build --output-on-failure` after changes.

## Lua style

* Prefer `string.format(...)` over `..` string concatenation in Lua code,
  especially when joining more than two values.
* Alternate quote characters to avoid escaping when practical (for example,
  use `'Hello, "world".'` instead of `"Hello, \"world\"."`).
