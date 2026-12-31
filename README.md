# MMIX — TAOCP 64-bit RISC Virtual Machine, MMIXAL Assembler & Visual Debugger IDE

A zero-dependency C++20 implementation of Donald E. Knuth's **MMIX 64-bit RISC architecture** from *The Art of Computer Programming (TAOCP)* Vol. 1 Fasc. 1, featuring:

- **Complete 256-Opcode MMIX ISA (`#00..#FF`)**: signed/unsigned/128-bit arithmetic (`MUL`, `MULU`, `DIV` floored division, `DIVU` with `rH`/`rD`/`rR`), conditional moves (`CS*`/`ZS*`), branches & probable branches (`B*`/`PB*` with `mems`/`oops` cycle accounting), bitwise/bytewise/8×8 bit-matrix operations (`MOR`, `MXOR`, `SADD`, `BDIF`/`WDIF`/`TDIF`/`ODIF`, `MUX`), big-endian loads/stores, and `CSWAP`.
- **Bit-Exact Pure-Integer IEEE-754 Floating-Point Engine (`MMArith`)**: zero host FPU / `<fenv.h>` dependency; supports all 4 rounding modes (`ROUND_NEAR`, `ROUND_OFF`, `ROUND_UP`, `ROUND_DOWN`), subnormals, exact `DVWIOUZX` exception flags, NaN propagation, `FSQRT`, `FREM`, `FINT`, `FIX`/`FIXU`, `FLOT`/`SFLOT`, `LDSF`/`STSF`, and `rE`-epsilon comparisons (`FCMPE`, `FEQLE`, `FUNE`).
- **True Hardware Register Stack & Context Switching**: 256 general registers (local `$0..rL-1`, marginal auto-zero/promotion, global `$rG..$255`), 32 special registers (`rB..rZZ`), 256-slot circular register stack spill/reload (`rO`/`rS`/`rJ`, `PUSHJ`/`PUSHGO`/`POP`), `SAVE`/`UNSAVE`, `TRIP`/`RESUME`, and sandboxed OS `TRAP` (`Halt`, `Fopen`, `Fclose`, `Fread`, `Fgets`, `Fgetws`, `Fwrite`, `Fputs`, `Fputws`, `Fseek`, `Ftell`, `StdIn`/`StdOut`/`StdErr`) + `Pool_Segment` `argc`/`argv`.
- **Two-Pass MMIXAL Assembler & Knuth `.mmo` Binary Codec**: supports `LOC`, forward/chained `IS`, `GREG` auto-base resolution, `LOCAL`, `BYTE`/`WYDE`/`TETRA`/`OCTA` (with IEEE-754 float literals), `PREFIX`, `BSPEC`/`ESPEC`, `;` multi-statement lines, local labels (`0H..9H`/`0F..9F`/`0B..9B`), and full Knuth `mmix-mmo.w` `.mmo` reading/writing **including complete `lop_stab` ternary search trie symbol tables**.
- **High-Speed Execution & Time-Travel Debugging**: 2-slot MRU page TLB, lazy disassembly trace, compact delta-undo (256-step reverse `StepBack`), live Call Stack, Memory Write Watchpoints, and Per-PC Hotspot Profiler (`mmix --profile` + IDE gutter heatmap). All 256 verified TAOCP programs complete in **~0.56s** (~16M MMIX instructions/sec).
- **256 ($2^8$) Verified TAOCP MMIX Programs**:
  - **64 Textbook Examples** ([`examples/taocp/`](examples/taocp/README.md)) spanning TAOCP Vol. 1 – Vol. 4B.
  - **192 Knuth-Difficulty-Rated Exercises** ([`examples/taocp_exercises/`](examples/taocp_exercises/README.md)) rated `[15]`–`[40]` (including all 52 core & advanced Vol. 1 Fasc. 1 MMIX exercises, Schorr-Waite stackless GC, Cantor-Zassenhaus, radix-2 FFT, AVL delete, Splay trees, polyphase merge, ZDD algebra, DLX 9×9 Sudoku, DLX 3×10 Pentominoes, XCC/MCC, 1-UIP CDCL proving `PHP(4,3)` UNSAT, and an extended MMIX-in-MMIX self-hosting simulator).
- **Visual Debugger IDE (`MMIX Studio`)**: dark IDE with independent titlebar, 5-menu IDE menubar, icon+tooltip toolbar, 4 independently toggleable sub-panes (Editor / Disassembly / Console / Registers), `Ctrl+K` 256-program command palette, syntax highlighting, live hover inspection, and double-click register/memory editing. Runs natively as a single-file desktop app (Windows WebView2 / macOS WKWebView) or directly in any browser via WebAssembly.

---

## Quick Start

### 1. Build Core Library, CLI & Full Test Suite (Linux / macOS / Windows)

Zero external dependencies — requires only CMake 3.16+ and a C++20 compiler:

```bash
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
ctest --test-dir build --output-on-failure
```

Run the `mmix` CLI:

```bash
# List all 256 built-in TAOCP examples & exercises
./build/mmix --list-presets
./build/mmix --list-exercises

# Run any built-in preset or .mms / .mmo file
./build/mmix --preset 0
./build/mmix examples/taocp/01_taocp_max.mms --disasm --regs

# Profile hotspot instructions (e.g., Ex 7.2.2.1-38 DLX Pentominoes, 1.24M steps)
./build/mmix --preset 249 --no-undo --profile

# Assemble to standard Knuth .mmo binary (with lop_stab symbol table)
./build/mmix examples/taocp/01_taocp_max.mms --emit-mmo max.mmo --assemble-only
./build/mmix max.mmo

# Verify all 256 TAOCP programs
./build/mmix --selftest
```

### 2. Build Single-File Native Desktop IDE (`MMIX Studio`)

- **Windows** (embeds `web/index.html` into a single `mmix-studio.exe` using Microsoft Edge WebView2):
  ```powershell
  cmake -B build -DCMAKE_BUILD_TYPE=Release -DMMIX_BUILD_DESKTOP=ON
  cmake --build build --config Release --parallel
  .\build\Release\mmix-studio.exe
  ```
- **macOS** (builds native `MMIX Studio.app` using Apple Cocoa + WKWebView, zero third-party deps):
  ```bash
  cmake -B build -DCMAKE_BUILD_TYPE=Release -DMMIX_BUILD_DESKTOP=ON
  cmake --build build --parallel
  open "build/MMIX Studio.app"
  ```

### 3. Build Browser WebAssembly IDE (GitHub Pages Ready)

```bash
emcmake cmake -B build-wasm -DCMAKE_BUILD_TYPE=Release -DMMIX_BUILD_WASM=ON
cmake --build build-wasm --parallel
python3 -m http.server -d web 8080
```

---

## Repository Layout

```text
├── src/
│   ├── core/          # Zero-dependency C++20 MMIX VM, IEEE-754 FPU, MMIXAL assembler, .mmo codec & 256 TAOCP programs
│   ├── cli/           # `mmix` headless CLI runner, disassembler, tracer, profiler & .mmo emitter
│   ├── desktop/       # Thin native desktop IDE shells (Win32 WebView2 + macOS WKWebView) & shared RPC dispatcher
│   └── wasm/          # Emscripten WebAssembly bindings for browser IDE
├── web/               # Single-file MMIX Studio dark IDE (`index.html` + `mmix-wasm-bridge.js`)
├── examples/          # All 256 standalone `.mms` source files (64 textbook examples + 192 Knuth-rated exercises)
├── tests/             # Full 3,614-assertion regression suite (`mmix_test`)
├── cmake/             # Build-time HTML embedding script
└── .github/workflows/ # Multi-platform CI (GCC/Clang/MSVC + ASan/UBSan) & GitHub Pages WASM deployment
```

---

## License

[MIT License](LICENSE)
