# TreeCC

TreeCC is a language and tool for describing build workflows as extensible,
high-level recipes. It reads a recipe (and optionally a definitions file),
loads the requested modules, and dispatches namespaced commands to handlers
that drive compilers and other tools.

TreeCC is designed to work around shortcomings in individual compilers and
assemblers by providing one consistent way to express and orchestrate their
workflows. It can also use compiler outputs to decide what a build actually
needs: compile code, scan emitted symbols/listings, and include only referenced
resources. This makes it useful both for multi-stage toolchain coordination and
for trimming unused code.

## Example workflow

One workflow TreeCC is intended to orchestrate is combining assembly code with
a C program when each build step depends on information produced by another:

1. Assemble the source file once to determine the size of its machine code.
2. Generate or update the C source with an array sized to hold that code.
3. Compile the C program and inspect its output to determine the array's memory
   address.
4. Reassemble the assembly source using that address, so it knows where its
   code will reside.
5. Convert the final assembled code into a byte array, place it in the C
   source, and compile the C program again.

This example illustrates the kind of multi-stage compiler and assembler
coordination TreeCC is designed to describe. The SDCC module currently handles
the source generation, compilation, linking, and generated usage-header steps;
later stages such as ROM conversion and emulator launch remain placeholders.

## How TreeCC trims unused code

TreeCC uses the compiler itself to discover what a program actually needs.
Instead of guessing dependencies up front, it compiles a module or function,
reads the symbols referenced by the resulting object/listing output, and then
decides which other declared resources must be linked in.

This compile-and-scan strategy automatically trims binaries by leaving out
functions (and, later, variables) that are never used. The mechanism is
currently implemented for optional functions; applying the same approach to
variables is planned next.

TreeCC is an early-stage implementation. The current app parses its input,
loads Lua handlers and dynamic modules, and executes selected action rules.
Full language evaluation and variable semantics are still evolving, and
commands such as `sdcc::clean`, `sdcc::ihx2rom`, `sdcc::openmsx`, and
`sdcc::optional` only print a recognition message.

## Build and run

The application requires CMake, a C/C++ toolchain, and Lua 5.4 development
files. CMake fetches the Tree-sitter 0.25.10 runtime. Node.js and the project
npm dependencies are needed to generate and test the grammar.

```sh
npm install
npm run generate
npm test

cmake -S . -B build
cmake --build build
ctest --test-dir build --output-on-failure
```

Run TreeCC with a recipe (`.rec`) and, optionally, a definitions file (`.def`):

```sh
build/treecc [--def functions.def] sample.rec [rule]
```

Definitions are only read when `--def` is supplied. A trailing positional
definitions file is still accepted for compatibility.

The optional `rule` selects an action rule from the recipe's `actions` block;
it defaults to `default`. Rules are executed after the recipe is parsed.
`include <rule>` inside a rule runs that other rule completely before
continuing. Commands such as `sdcc::compile` must belong to a loaded ruleset
(for example, `sdcc-4.2.0`); otherwise running the rule fails.

Recipe and definitions files may use a global `include "<path>"` statement to
process another file at that point, like a C `#include`. Paths are resolved
relative to the file containing the `include`, and syntax or command errors are
reported with the included file's path and line. Recursive include cycles fail.

### Installing a relocatable bundle

```sh
cmake --install build --prefix /path/to/treecc
```

This installs the executable, Lua scripts, dynamic modules and Tree-sitter
runtime into `<prefix>/bin`. The installed `RUNPATH` is `$ORIGIN`, so the whole
`bin` directory can be moved or symlinked elsewhere. SDCC itself remains an
external tool.

The SDCC module requires a working `sdcc` executable on `PATH`, a directory
containing it configured in `~/.config/treecc`, or the system installation at
`/usr/libexec/sdcc/sdcc`:

```ini
[sdcc]
path = /path/to/sdcc/bin
```

### Generating MSXGL function files

`./generate-msxgl.py [--src DIR] [--out DIR]` rebuilds the
`lib/msxgl/functions/` directory. It scans the headers included by `msxgl.h`,
plus `msx-music.h`, and pairs each header with the same-named `.c` file when one
exists. One file per function is written to
`lib/msxgl/functions/<header-stem>/<function-name>.c`, containing
the header declaration and documentation followed by the implementation.
Headers without a matching source (`core.h`, `system_port.h`, `color.h`) still
produce files for any inline functions they declare.

`lib/msxgl.rec` declares every generated function with `sdcc::function`. Each
declaration uses `attributes [ .OPTIONAL ]`, a `signature` parsed from the
function file, and `contents: .INCLUDE("msxgl/functions/<group>/<name>.c")`.
Include it from a recipe that has already loaded the SDCC ruleset.

## Extensions

Modules listed in a recipe's `ruleset` provide handlers for namespaced
commands. A plain string loads a dynamic module named
`libtreecc-module-<name>.so`, loaded from beside the app or from directories in
the colon-separated `TREECC_MODULE_PATH`. They implement the ABI declared in
[include/treecc/module.h](./include/treecc/module.h). A mapping such as
`"sdcc-4.2.0": sdcc` loads a module and aliases it to the `sdcc` namespace, so
`sdcc::*` commands become available.

Lua is embedded in the application. The built-in `actions.lua` module is always
loaded and implements rule selection. Lua command handlers are loaded from
`lua.lua`, and the `sdcc-4.2.0` alias (or the legacy `sdcc-bundle-4.2.0`) loads
SDCC handlers from `sdcc.lua`. Each script returns a table of handler functions,
which receive the parsed command as a Lua node table.

## Actions module

An `actions` block defines rules such as `clean`, `default`, and `run`. The
third CLI argument selects which rule to run (default: `default`). Only the
selected rule's commands are executed; `include <rule>` runs that rule fully
before continuing with the next command in the current rule. Commands with an
unloaded namespace cause the run to fail.

## SDCC module rules

The SDCC module is loaded when `ruleset` lists `sdcc-4.2.0` (aliased to `sdcc`)
or the legacy `sdcc-bundle-4.2.0`. The compiler executable is found first
through `~/.config/treecc` (`[sdcc]` section, `path` key), then through `PATH`,
and finally falls back to `/usr/libexec/sdcc/sdcc`.

### Target

`sdcc::target <name>` sets the active compiler target. All subsequent SDCC
compilations use `-m<name>` (for example, `sdcc::target z80` produces `-mz80`).

### Compile and link options

`sdcc::compileopt <option> ...` (or `sdcc::compile-opt`) registers extra SDCC
compile options. They are passed to source compilations and to generated
function `.c` compilations during linking.

`sdcc::link-opt [ <option> ... ]` registers additional SDCC link parameters.
For example, `sdcc::link-opt [ --no-std-crt0 ]` makes every later `sdcc::link`
pass `--no-std-crt0` to SDCC.

### Output prefix

`sdcc::output-prefix "<path>"` prepends a prefix to `output-to` and `append-to`
destinations in `sdcc::source` and `sdcc::function` (including included `.rec`
files). It also controls where generated artifacts (`translations.h/.asm`,
`defs.h/.asm`, `.rel/.lst/.ihx`) are written. Absolute destination paths are not
prefixed. `.INCLUDE(...)` content paths are input paths and are not prefixed.

### Function scope (`sdcc::function`)

* A function has an ID, optional `attributes`, optional `signature`,
  `delimiters`, required `contents`, and one or more destinations via
  `append-to` and/or `output-to`. Missing `contents` fails the run, and at
  least one destination is required.
* `contents` can be an inline delimited blob or `.INCLUDE("<file name>")`, for
  example `contents: .INCLUDE("print_from_c.c")`. The file is read relative to
  the recipe containing the command and is interpolated like inline contents.
* `attributes` accepts `.OPTIONAL`, `.SIZE`, and `.NOOVERWRITE`; values are
  stored in `current_attributes`. `.NOOVERWRITE` makes any `output-to`
  destination fail if the target file already exists. An empty list enables no
  flags.
* Within function contents, `$sdcc::function` and `${sdcc::function}` both
  interpolate to the function name.
* `signature` is a text subnode. Its interpolated text is prepended to every
  generated `sdcc::source` file (for example,
  `signature "void $sdcc::function(char* s);"`).
* `append-to` opens the path in append mode, creates missing parent directories,
  and writes the function's extracted contents. `output-to` creates/overwrites
  the target file with the function contents. The same destination path cannot
  be used by both `append-to` and `output-to` (or repeated in conflicting
  modes); such conflicts fail the run.
* Destination extension determines language: `.c` is C, anything else (such as
  `.asm`) is assembly. Language is inferred from all declared destinations.
* For each destination file, defs and translations are included once at the
  beginning the first time the file is written during a run (`#include
  "out/defs.h"` / `#include "out/translations.h"` for C, `.include
  "out/defs.asm"` / `.include "out/translations.asm"` for assembly). Subsequent
  `append-to` writes to the same file append only the function content.
* When an optional function is registered, `out/translations.asm` is generated
  with one `.define <name> /__FUNCTION_<name>/` line per optional function. The
  double underscore matches SDCC's C-to-assembly mangling of `_FUNCTION_<name>`.
* Assembly functions emit `.globl <name>` before their label so the symbol is
  exported to the linker; keyword substitution renames it to `__FUNCTION_<name>`.
* When `.OPTIONAL` is enabled, the contents are enclosed in a usage guard:
  * C functions: `#ifdef _USED_FUNCTION_<name>` / `#endif`
  * Assembly functions: `.ifdef _USED_FUNCTION_<name>` / `.endif`
  The function name keeps its declared case; only the `_FUNCTION_` / `_USED_FUNCTION_` prefixes are
  uppercase.
* Each function also contributes the line
  `#define <name> _FUNCTION_<name>` to `out/translations.h`.
* `out/defs.h` and `out/translations.h` always begin with `#pragma once`.
  `out/defs.asm` and `out/translations.asm` use equivalent ASxxxx include
  guards (`.ifndef` / `.define` / `.endif`).

### Source scope (`sdcc::source`)

* A source has an ID and must declare a destination with `output-to` or
  `append-to` (`filename` is accepted as a legacy alias for `output-to`).
  `output-to` creates/overwrites the file; `append-to` appends to it.
* `include-dirs`, `library-dirs`, `includes`, `delimiters`, `contents`,
  `trim-contents`, and `contents-interpolation` are stored in the source scope.
* `includes` is a string list. Each item is emitted as an `#include ...` line
  before everything else in the generated source, including
  `out/translations.h`. Bare names are quoted; `"..."` and `<...>` values are
  kept as written.
* `trim-contents` accepts `left`, `right`, or `both` and removes whitespace from
  the selected ends of contents in source and function scopes.
* `contents-interpolation` accepts `true` or `false`; it defaults to `true`.
  Setting it to `false` preserves variable references in source and function
  contents.
* Every generated source begins with configured `includes` (if any), then
  `#include "out/translations.h"`, followed by any function signatures and then
  the source contents.
* Compilation is triggered by the `sdcc::compile <source-id>` action, not by
  closing the source scope. The generated file is compiled with SDCC into
  `out/<basename>.rel` (no linking); include directories are passed with `-I`.
* The generated `out/<basename>.lst` is scanned for `_FUNCTION_<name>` symbols. A
  function's language is remembered from its `append-to`/`output-to` path: a
  `.c` path means C, anything else means assembly. Each match produces
  `#define _USED_FUNCTION_<name> 1` in `out/defs.h` only for C functions and
  `.define _USED_FUNCTION_<name> /1/` in `out/defs.asm` only for assembly
  functions.

### Commands

* `sdcc::compile <source-id>` finds the `sdcc::source` with that ID and calls
  `sdcc -m<target>` with the source's output file, producing
  `out/<basename>.rel` and updating `out/defs.h` and `out/defs.asm` from the
  `.lst`.
* `sdcc::link <source-id-or-.rel>` invokes `sdcc -m<target>` with the source's
  `out/<basename>.rel` (or the given `.rel` path) and the inputs from every
  `append-to` path declared by `sdcc::function` nodes. `.c` files are compiled
  separately to `out/<basename>_c.rel`; `.asm` files are assembled first to
  `out/<basename>.rel` with the matching SDCC assembler (`sdasz80` for Z80
  targets). Only `.rel` files reach the linker, avoiding SDCC overwriting the
  main object. It writes `out/<basename>.ihx`; source include directories are
  passed with `-I`.
* Compilation, assembly, and linking commands are echoed to stderr before they
  run.
* `sdcc::clean`, `sdcc::ihx2rom`, `sdcc::openmsx`, and `sdcc::optional` are
  placeholders that print a recognition message.

## Tree-sitter

Tree-sitter provides the syntax parser used by TreeCC. The grammar is defined
in [grammar.js](./grammar.js), with [src/parser.c](./src/parser.c) generated
from it and [src/scanner.c](./src/scanner.c) implementing custom-delimited
blobs.
