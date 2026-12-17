# QR-86 V6 Test Log

Candidate: `QR86V6.ASM`, 8796 lines, MD5 `6b88a0105f7abe75d06f0ad641bdcaa7`
(after the explicit TASM far-jump fix described at the end of this log).
Original `QR86V5.ASM` untouched, MD5 `fbd3af599324006e366c51253d3ed8ce`
(matches baseline backup).

## Build and static audit (proxy, not TASM 4.1)

- UASM 2.60 `-0 -mz`: 0 warnings, 0 errors.
- CRLF 7520/7520, tabs 0, non-ASCII 0, `@DATA` 0.
- Listing: 5972 code instructions, 0 with 0F prefix, 0 with 66/67 prefix,
  no 386 mnemonics found.
- 721 short conditional/loop instructions; maximum absolute displacement
  125 bytes (limit 127), largest `JE CliNoText`. A 127-byte SVG jump was
  trampolined down before this audit.
- DOS 8.3 name: QR86V6.ASM. Real TASM 4.1 + TLINK build still unproven.

## Python mirror / mathematics

- V1-V5 x masks 0-7 (40) + boundary lengths (20): 60 cases, 0 diffs vs
  `qrcode` library.
- Self-healing mirror: 2992 cases, 0 failures; independent exhaustive child
  test: 476850 cases, 0 failures. One-codeword correction only.
- Triple-Mode: 65/65 matrices matched (Numeric/Alphanumeric/Byte, V1-V5,
  length 1 and full capacity, masks 0/7, templates).
- Logo: 48/48 OpenCV decodes (V4/V5, masks 0-7); worst affected codewords
  V4 8/8 limit, V5 9/11 limit in sampled cases.
- Stream logic: 107/160/161/250/4096 bytes -> 2/2/3/4/52 frames, max frame
  91 bytes. Chiptune sequence deterministic, differs by text.

## DOSBox-Staging sessions (BMP header/grid/OpenCV unless noted)

- Masks: HIMA masks 0-7, 8/8 BMP pass, grid diffs 0.
- Boundaries and modes: 10/10 + 10/10 BMP pass (URL, Wi-Fi escaped/open,
  TXT, WhatsApp, MECARD, Snapshot pattern, Batch).
- Features: V5 106-char after animate/inspect/X-Ray/text/damage/heal, BMP pass.
- Live Morphing boundaries/backspace screenshots; 105-char BMP pass.
- Stream 250-byte file; saved frame 3/4 BMP payload verified.
- Logo V4/V5 BMP pass. Colour/X-Ray-on BMP pass as normal QR.
- RGB channels 1/2/3 BMP pass; Spy decoy/real BMP pass; 3 wrong PINs wiped.
- Effects/Neon BMP pass; Clock screenshots; Wipe then new QR BMP pass.
- Triple: 7/8 BMP OpenCV pass; Numeric 255 grid diffs 0 but OpenCV did not
  decode the dense V5 BMP (decoder limitation, matrix exact).
- Rotate 0/90/180/270/360: 5/5 BMP pass. Etch final BMP pass.
- Practical: WhatsApp formatted, GPS, SMS: 3/3 BMP pass. Invalid GPS shown.
- CLI: /B quoted BMP pass ERRORLEVEL 0; /L batch 2 BMP pass ERRORLEVEL 0;
  too-long ERRORLEVEL 1; missing batch file ERRORLEVEL 2.
- SVG: QR001.SVG viewBox 0 0 29 29, 120 rects incl. background, rendered
  rects decode `SVGTEST` with OpenCV.
- Smart input: counter [18/106 Byte V2-L], phone/GPS masking rejected
  letters, Wi-Fi stars, ESC to menu. Long 100-char wrapped input kept status
  bar on row 24: `[100 / 106 bytes | Auto: V5-L | ESC: Cancel]`, cursor
  restored to writing position (screenshots in hidden test runs).

## Limitations / unproven

- Real TASM 4.1 build and live phone-camera scan: NOT proven; Himaa must test
  on his Windows machine. UASM/DOSBox are proxies only.
- Mouse: panel click exited to DOS prompt in DOSBox after init fix, but
  scratch-toggle was not conclusively screenshot-proven. Keyboard path works
  without a mouse driver.
- Sound: PIT/speaker code paths run; audible output not verified here.
- Particle/etch timing depends on DOSBox cycles.
- Logo/RGB composite/Text/Neon phone scan not claimed. Logo consumes ECC
  margin. Spy PIN is a demo, not cryptography. Self-destruct wipes program
  buffers only; saved BMP/SVG/screenshots are not erased.
- Dark-module percentage is shown without claiming mask optimality.


## Round 2 upgrades (INDEX/history/SVG colour/fade/auto-detect/F-keys)

- UASM 2.60 `-0 -mz`: 0 warnings, 0 errors. Proxy EXE measured 62,446 bytes;
  real TASM 4.1 EXE size/build still unproven.
- Audit after round 2: CRLF 8500/8500, tabs/non-ASCII/`@DATA` = 0, 6703 listing
  code instructions, 0F/66/67 prefixes = 0, 853 short conditional/loop
  instructions, maximum absolute displacement 125 bytes (limit 127).
- Batch INDEX menu: 3 BMPs PASS; `INDEX.TXT` contained ALPHA V1-L
  Alphanumeric 5 chars, https://example.com V2-L Byte 19 bytes, and
  12345678901234567890 V1-L Numeric 20 chars.
- Batch INDEX CLI `/L`: 2 BMPs PASS, INDEX.TXT written, ERRORLEVEL 0.
- INDEX failure: with a directory named `INDEX.TXT`, 2 BMPs still PASS and
  `IF ERRORLEVEL 2` printed `TWO`; index failure returns ERRORLEVEL 2 without
  losing BMPs.
- History: ALPHA/BETA/GAMMA generated, Left/Left returned to ALPHA and saved,
  Right returned toward newer entry; 4/4 BMPs PASS with OpenCV/grid diffs 0.
- Smart Auto-Detect: 7/7 BMPs PASS - Egyptian mobile to WhatsApp, example.com
  and www.mans.edu.eg to https, email to mailto, plain HELLO WORLD unchanged,
  WIFI template unchanged, existing https URL unchanged.
- F1/F2/F3: 5/5 BMPs PASS - F1 URL, F2 100-byte V5-L text after
  Backspace/retype, F3 MECARD, Wi-Fi SSID/password demo with stars, phone demo.
- SVG colours: QR001.SVG fill #000040, QR002.SVG fill #004000, QR003.SVG fill
  #000000; each XML parsed, 120 rects incl. background, rendered decode
  `SVGTEST`; accompanying BMP PASS.
- Fade/RGB regression: RGB channel BMP PASS after fade transitions; RGB
  regression session 3/3 BMPs PASS; wipe regression 1/1 BMP PASS after
  self-destruct fade/gravity/wipe and new QR generation. Screenshot mean
  brightness dipped during RGB fade (114.81 before, 112.06 immediate, 106.59
  settled channel view) and final BMP decoded correctly.
- Video setup file added: `DOSBOX_VIDEO.txt` with 960x600/normal3x and honest
  UASM-vs-TASM EXE size wording.

## Real TASM 4.1 jump failure and fix (2026-12-17)

- Himaa built the 8500-line candidate on real TASM 4.1 with
  `TASM /ml /z /zi QR86V6.ASM`. TASM reported 101 visible
  `Relative jump out of range` errors before `Too many errors or warnings`;
  the first was line 406 `JE InputReady` (00A8h too far) and the last visible
  was line 6638 `JE ClockReturn`. No other error class was shown.
- Correction to the earlier audit: it was wrong/misleading. UASM silently
  expands far conditional jumps into inverse short jump + near `JMP`
  (five bytes on one listing row). The old audit read the inverse jump's
  +3 displacement and reported a maximum of 125 bytes, hiding 147 far
  conditional jumps that TASM rejects in its default `NOJUMPS` mode.
- Fix: all 147 far conditional jumps are now explicit in the source as
  inverse short jump over a near `JMP`, with unique `FarJumpSkipNNN` labels.
  No feature was removed. `LOOP`/`JCXZ` rows were already short and were not
  expanded. The TASM `JUMPS` directive was evaluated from Borland help (it
  performs this same expansion, including LOOP/JCXZ), but UASM 2.60 rejects
  `JUMPS` with syntax error A2210, so explicit trampolines were chosen to keep
  one source buildable by both assemblers. No 0Fh near conditional jumps and
  no 386 instructions were introduced.
- Source is now 8796 lines, MD5 `6b88a0105f7abe75d06f0ad641bdcaa7`.
- Corrected audit from actual code-segment listing bytes
  (`hidden_files/qr86-upgrade/audit_tasm_jumps.py`): CRLF 8796/8796, tabs 0,
  non-ASCII 0, `@DATA` 0, 147 unique trampolines, 6850 listing code
  instructions, 0F-prefix 0, 66/67-prefix 0, 853 short conditional/loop
  instructions (every row exactly two bytes), maximum absolute displacement
  125 bytes (`JE SelectDemoSsid`), 221 near `JMP` and 148 short `JMP`
  instructions, no 386-only mnemonics.
- UASM 2.60 `-0 -mz`: 0 warnings, 0 errors. Proxy EXE is 62,446 bytes, MD5
  `4c7c40e84277cb41b3a87b8d7c756ed4`, byte-for-byte identical to the pre-fix
  UASM EXE, so the source fix preserves the tested program bytes.
- Mirror rerun: 60 QR cases 0 diffs, self-healing 2992 cases 0 failures,
  Triple-Mode 65/65.
- DOSBox regression rerun: menu/masks, modes, features, triple, rotate,
  batch+INDEX, history, auto-detect, F1/F2/F3, SVG colours, CLI `/B`, `/L`
  and bad-input ERRORLEVEL, smart/long input, and practical GPS/SMS/WhatsApp.
  BMP content/grid verification was 58/58; OpenCV decoded 57/58 (the dense
  Numeric-255 V5 BMP has grid diffs 0 but OpenCV does not decode it, as
  before). CLI ERRORLEVEL files read 0, 0, 1 for `/B`, `/L`, and too-long.
- Still NOT proven: the fixed source has not yet been rebuilt on Himaa's real
  TASM 4.1/TLINK, and live phone-camera scan remains unproven. The next real
  TASM build is the final confirmation for this fix.

- Real TASM 4.1 then found one duplicate label, `WaitVSyncDone`, defined in two procedures. The second label and its jump were renamed `WaitVSyncFadeDone`; a global duplicate-label audit now finds none. UASM rebuild remains 0 warnings/errors and the proxy EXE is byte-identical.


## UI polish and full visual review (2026-12-17)

- Source: 9074 lines, MD5 `df58e6a07f608c7e33c5c10094b5b729`.
  UASM 2.60: 0 warnings, 0 errors. Proxy EXE 63,347 bytes, MD5
  `5973df175709ea04e0fb2a6f0450b7b9` (not a TASM size claim).
- Listing audit: CRLF 9074/9074, tabs/non-ASCII/`@DATA`/`JUMPS` = 0,
  147 unique far-jump trampolines, 7065 listing code instructions,
  0F/66/67 prefixes = 0, 862 short conditional/loop instructions each
  exactly two bytes, maximum absolute displacement 125 bytes,
  223 near `JMP`, 152 short `JMP`, no 386-only mnemonics.
  Duplicate-label audit: 1031 labels, no duplicates.
- Screens visually inspected in DOSBox screenshots: menu, text/URL/Wi-Fi/
  TXT/WhatsApp/contact/batch/GPS/SMS/RGB prompts, row-24 status bar,
  long wrapped input, V1/V2/V5 QR panels, long text with ellipsis, saved/
  SVG-saved/invalid/too-long/file-error messages, Inspect, X-Ray, Text QR,
  Live Morphing (empty and typed), Stream paused, RGB composite/channel,
  PIN setup/lock/decoy/real, Clock, Batch done + INDEX, History `Hist 2/5`,
  Auto-Detect, F1/F2/F3 fills, SVG colours, fade, wipe countdown/cancel/
  wiped. No clipping, overlap, duplicate SVG, or previous-screen residue
  was found in the final captures.
- Logical bugs found and fixed during the tour: History panel showed
  `Ready` instead of `Hist n/5`; SMS payload contained padding spaces
  (phone length was clobbered by the status-bar counter, now preserved);
  F1/F2/F3 demo fill broke because INT 10h AH=03h destroyed CX in the
  backspace-visual loop (CX now preserved) and the redraw overwrote the
  prompt (demo echo now starts at the input position); Stream hints lacked
  `ESC Menu`; wipe showed `ESC Cancel` twice; Live input box border cut
  the `Text:` row.
- Clean-drive DOSBox regression: all 35 sessions in `dosrun_v6.py` rerun
  from clean drives, plus the UI session. Manifest BMP verification:
  modes 11/11, practical 3/3 (SMS now decodes
  `SMSTO:201012345678:Hello SMS`), F-keys 5/5, history 4/4, UI V1/V2 PASS
  and V5 100-byte grid diffs 0 (OpenCV decodes it at 2x upscale, not 1x).
  Across the clean run every manifest BMP had grid diffs 0 except the
  stale-manifest cases that were corrected and rerun; the dense
  Numeric-255 V5 BMP remains grid-exact but not OpenCV-decoded at 1x.
- CLI ERRORLEVEL files: `/B` 0, `/L` 0, too-long 1, missing file 2,
  CLI INDEX 0. SVG: viewBox 0 0 29 29, 120 rects incl. background,
  rendered decode `SVGTEST`; colour fills #000040/#004000/#000000.
  Batch INDEX contents verified for menu batch and CLI `/L`.
- Mirror rerun: 60 QR cases 0 diffs, self-healing 2992 cases 0 failures,
  Triple-Mode 65/65, stream logic OK to 4096 bytes/52 frames.
- Still NOT proven: this UI-polished source has not yet been rebuilt on
  Himaa's real TASM 4.1 (the pre-polish 8796-line source ran on his
  machine), live phone-camera scan, audible speaker output, and conclusive
  mouse scratch-toggle. No absolute zero-error claim is made.
