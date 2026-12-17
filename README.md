<p align="center">
  <img src="QR86V6_INTRO_POSTER.png" alt="QR-86 — QR Code Generator in Pure 8086 Assembly" width="100%">
</p>

<h1 align="center">QR-86</h1>

<p align="center">
  <strong>A real QR Code generator written entirely in pure 8086 Assembly.</strong><br>
  No libraries. No high-level language. Just TASM, DOS interrupts, VGA Mode 13h, and 9,074 lines of assembly.
</p>

## Project Video

Watch the project explanation on YouTube: https://youtu.be/GZ2rnhstILw


<p align="center">
  <img alt="Language: 8086 Assembly" src="https://img.shields.io/badge/Language-8086%20Assembly-6E4C13?style=for-the-badge">
  <img alt="Assembler: TASM" src="https://img.shields.io/badge/Assembler-TASM-00599C?style=for-the-badge">
  <img alt="Graphics: VGA Mode 13h" src="https://img.shields.io/badge/Graphics-VGA%20Mode%2013h-7B2CBF?style=for-the-badge">
  <img alt="QR Versions 1-5 Level L" src="https://img.shields.io/badge/QR-V1--V5%20Level%20L-0A7E42?style=for-the-badge">
  <img alt="Lines: 9074" src="https://img.shields.io/badge/Lines-9%2C074-F5A623?style=for-the-badge">
</p>

---

## About the Project

**QR-86** is a complete QR Code generator built from scratch for the **CS214P Assembly Language** course at the **Faculty of Computers and Information, Mansoura University**.

Everything happens inside one pure 8086 Assembly program: text analysis, bitstream packing, Reed–Solomon error correction over GF(256), matrix construction, mask application, format information, VGA rendering, and real **BMP** and **SVG** file export.

The program automatically selects the smallest QR version that fits the input, from **Version 1-L (21×21)** up to **Version 5-L (37×37)**, and automatically chooses the most efficient encoding mode.

| Encoding mode | Maximum capacity (V5-L) |
|---|---:|
| Numeric | 255 digits |
| Alphanumeric | 154 characters |
| Byte | 106 bytes |

## Team

| # | Team member |
|---:|---|
| 1 | **Ibrahim Rawda Arafa** |
| 2 | **Ibrahim Sedeeq Sedeeq** |
| 3 | **Ibrahim mohammed Elhassanen** |

**Mansoura University — Faculty of Computers and Information**  
**Course:** CS214P Assembly Language

## Highlights

- **Pure 8086 Assembly** — one `.ASM` file, assembled with TASM and linked with TLINK.
- **Real QR generation** — Numeric, Alphanumeric, and Byte modes with automatic version selection (V1-L to V5-L).
- **Reed–Solomon error correction** — GF(256) arithmetic, generator polynomial, syndromes, damage simulation, and one-codeword self-healing.
- **All 8 QR masks** — switch masks live and see the dark-module percentage.
- **VGA Mode 13h interface** — 320×200 graphics with a live information panel.
- **Real file export** — numbered BMP files (`QR001.BMP`, `QR002.BMP`, …) and SVG files with a proper quiet zone.
- **Live Morphing QR** — the QR rebuilds on every keystroke while typing, synchronised to VGA vertical retrace.
- **Optical Air-Gap Stream** — files up to 4,096 bytes are split into a sequence of QR frames.
- **3-in-1 RGB QR** — three messages multiplexed into one matrix, revealed channel by channel through the VGA DAC palette.
- **Smart Logo 86** — an “86” stamp that counts the actually affected codewords and only applies when the Reed–Solomon safety budget allows it.
- **Batch factory** — one QR per line from a text file, with an `INDEX.TXT` catalogue.
- **Command-line mode** — display, headless BMP save, and batch generation with DOS `ERRORLEVEL` reporting.
- **History, auto-detect, and demo keys** — last five codes, smart payload detection, and F1/F2/F3 demo fills.
- **Effects** — animate-build, X-Ray cell classification, text-mode QR, magnetic particles, liquid neon, laser etching, matrix rotation, chiptune, live clock, and self-destruct with memory wiping.

## Modes

| Key | Mode | What it does |
|---|---|---|
| `1` | Text | Free text with smart auto-detect (WhatsApp / URL / email) |
| `2` | URL | Adds `https://` when no scheme is present |
| `3` | Wi-Fi | Builds an escaped `WIFI:` payload; empty password = open network |
| `4` | TXT file / Stream | Reads a file; larger files open the Optical Stream |
| `5` | WhatsApp | Egyptian number → `https://wa.me/20...` |
| `6` | Contact | MECARD contact card with escaping |
| `7` | PC Snapshot | DOS version, RAM, date/time, equipment, FPU |
| `8` | Batch BMPs | One numbered BMP per line, plus `INDEX.TXT` |
| `9` | Live Morphing | QR rebuilds live while typing |
| `0` | RGB 3-in-1 | Three messages in one colour-multiplexed matrix |
| `C` | Live Clock | A QR clock that regenerates every second |
| `G` | GPS Pin | `geo:<lat>,<lng>` with range validation |
| `S` | SMS | `SMSTO:<phone>:<message>` |

## QR Screen Keys

| Key | Action | Key | Action |
|---|---|---|---|
| `S` | Save numbered BMP | `V` | Export SVG |
| `C` | Cycle dark colour | `M` | Cycle masks 0–7 |
| `A` | Animate build | `I` | Inspect data/ECC hex |
| `X` | X-Ray cell classes | `D` / `H` | Damage / heal a codeword |
| `T` | Text-mode QR | `L` | Smart Logo 86 |
| `R` | Rotate 90° | `E` | CNC laser etching |
| `P` | Particle assembly | `G` | Liquid neon |
| `U` | Reed–Solomon chiptune | `K` | Self-destruct countdown |
| `←` / `→` | History older / newer | `ESC` | Exit |

Mouse support is included when an INT 33h driver is present: click panel actions, or scratch QR modules to test damage tolerance. The keyboard works fully without a mouse.

## Build and Run

Use an English-only folder path and the DOS 8.3 file name `QR86V6.ASM`.

```text
TASM QR86V6.ASM
TLINK QR86V6.OBJ
QR86V6.EXE
```

In GUI Turbo Assembler, open `QR86V6.ASM` and press the green **Run** triangle. If an **Unbuilt Code** prompt appears, choose **Yes**.

### Command line

```text
QR86V6.EXE "Hello"          display the QR
QR86V6.EXE /B "Hello"       headless numbered BMP save, then exit
QR86V6.EXE /S "Hello"       alias for /B
QR86V6.EXE /L NAMES.TXT     batch: one BMP per non-empty line
```

`ERRORLEVEL`: `0` success, `1` empty/too-long/invalid, `2` file error.

> **TASM note:** far conditional jumps are written explicitly as inverse short jump + near `JMP` trampolines, because TASM 4.1 defaults to `NOJUMPS`. The source uses 8086 instructions only.

## How It Works

1. **Analyse** — the input is classified as Numeric, Alphanumeric, or Byte, and the smallest fitting version V1–V5 is selected.
2. **Pack** — mode bits, character count, data groups, terminator, byte alignment, and pad codewords form the data bitstream.
3. **Protect** — Reed–Solomon error-correction codewords are computed over GF(256) with primitive polynomial `0x11D`.
4. **Build** — finder, timing, alignment, dark module, and format information are placed; data is written in the standard zigzag.
5. **Mask** — one of the eight QR masks is applied and the matching format bits are written.
6. **Render & export** — the matrix is drawn in VGA Mode 13h and can be saved as a real BMP or SVG file.

## Repository Contents

| File | Description |
|---|---|
| `QR86V6.ASM` | The complete program — 9,074 lines of pure 8086 Assembly |
| `QR86V6_INTRO_POSTER.png` | Project poster |
| `NAMES.TXT` | Sample batch input for `/L` mode |
| `TEST_LOG.md` | Verification log and test results |

## Verification

The QR matrices were mirror-tested against a reference QR implementation across versions, masks, boundaries, and encoding modes, and generated BMPs were decoded back to the original payloads. See [`TEST_LOG.md`](TEST_LOG.md) for the full verification record.

---

<p align="center">
  <strong>QR-86</strong> — a complete QR Code generator in pure 8086 Assembly.<br>
  Mansoura University · Faculty of Computers and Information · CS214P Assembly Language
</p>

## Repository Files — Direct Links

| File | What it is |
|---|---|
| [QR86V6.ASM](QR86V6.ASM) | The complete QR Code generator source code in pure 8086 Assembly (9,074 lines). Click the file name to read the code. |
| [README.md](README.md) | This page: project explanation, team, and how to build and run it. |
| [TEST_LOG.md](TEST_LOG.md) | Test results showing which inputs were tested and verified. |
| [NAMES.TXT](NAMES.TXT) | Example input file for batch mode (one name per line). |
| [QR86V6_INTRO_POSTER.png](QR86V6_INTRO_POSTER.png) | Project poster image shown at the top of this page. |

> **Note:** If GitHub says "The contents of the file couldn't be loaded" on a commit page, that is only because the Assembly file is very large (9,074 lines) for the commit comparison view. The file itself is fine — open [QR86V6.ASM](QR86V6.ASM) directly from the file list to view all the code.
## Project 
