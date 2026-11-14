# Sagitta for Windows: notes for Claude Code

You are helping build and maintain the Windows version of **Sagitta**, a calm writing app. The original is a macOS AppKit app
(Swift, `../Sources/Yazi`). This folder is a faithful port: **Tauri 2 (thin Rust shell) + TypeScript + CodeMirror 6**.
The person running you is probably compiling it on Windows 11 for the first time; start with `WINDOWS_DERLEME.md`.

Code comments and identifiers are Turkish (the author's language). Keep that style when you add code. Talk to the user in
the language they write to you in.

## Philosophy (do not break it)

"Yalnızca ileri" (only forward): the writer never looks back. Sagitta opens in **İleri mod** (Forward mode): only appending at
the end, no deleting, no cursor movement, no paste. Backspace opens/closes a note ⟦…⟧. Mistakes are fixed later, quietly, by
Claude Code running headless (`claude -p`) through the user's own subscription. Claude only fixes spelling; it never writes
for the user. Changes fade out/in softly. Any feature you add must respect this.

## Build and run

```
npm install
npm run tauri dev      # development window (hot reload of the TS side)
npm run tauri build    # installer: src-tauri/target/release/bundle/nsis/*.exe (and msi/)
npm run denetle        # tsc + unit tests + translation coverage; run before every commit
npm run dev            # browser-only mode on http://localhost:1420 (mock filesystem + fake Claude, see src/yerel.ts)
```

`npm run kaynaklar` (run automatically by dev/build) copies shared assets from `../Resources` (translations, docs, fonts) into
`public/kaynak`. **This folder must stay inside the Sagitta repository**; it depends on `../Resources`.

Rust side: `cd src-tauri && cargo test` (the real Claude test is `#[ignore]`d: `cargo test -- --ignored`).

## Map

| Windows (TS/Rust)            | mac original (Swift)                  | What                                                   |
|------------------------------|---------------------------------------|--------------------------------------------------------|
| `src-tauri/src/lib.rs`       | parts of Store/Claude/main            | file I/O (atomic write, encodings), git, finding and running `claude`, settings JSON |
| `src/yerel.ts`               | —                                     | invoke wrappers + browser mock; window helpers         |
| `src/claude.ts`              | `Claude.swift`                        | builds the `claude -p` call, parses JSON               |
| `src/istemler.ts`            | `Claude.swift`                        | prompts, copied verbatim; keep in sync                 |
| `src/diff.ts`                | `Diff.swift`                          | word diff, paragraph ranges (UTF-16 indices = NSString) |
| `src/notes.ts`               | `Notes.swift`, `QuickNotes.swift`     | ⟦notes⟧, ⟦x⟧ ⟦xx⟧ ⟦p⟧ ⟦?⟧                                |
| `src/rules.ts`, `touch.ts`, `phrases.ts` | `Rules`, `Touch`, `Phrases`.swift | rules, hands-off list + baselines, religious phrases |
| `src/depo.ts`                | `Store.swift`                         | ~/Yazilar, new piece, list, git commits                |
| `src/denetci.ts`             | `Editor.swift` (EditorController)     | correction rounds, notes, inspire, undo-Claude, save   |
| `src/editor.ts`              | `Editor.swift` (text view)            | CodeMirror: Forward mode filter, Backspace=note, decorations, fade animation |
| `src/klavye.ts`              | `main.swift` menus                    | shortcuts (Alt+letter instead of fn)                   |
| `src/tema.ts`, `ayarlar.ts`, `ozellikler.ts`, `dil.ts` | `Theme`, `Settings`, `Features`, `Paketler`, `Dil`.swift | palettes, fonts, settings keys, translations |
| `src/ui/*`                   | `Pastel`, `Settings`, `Onboarding`, `Tutorial`, `Help`, `About` | windows, wizard, tour, docs |
| `src/okuma.ts`, `src/okur.ts` | `ReadingLogic.swift`, `Reading*.swift` | skeleton, Reader's Eye, editor's question, echo map, read aloud (Windows voices), cuttings |
| `src/rituel.ts`, `takvim.ts` | `Ritual.swift`, `Takvim.swift`, `Murekkep.swift` | threshold, tomorrow line, temmet (Hijri date), leaf, hour light, ink trace |
| `src/ses.ts`                 | `KeySound.swift`, `Zil.swift`         | key sounds (Web Audio), line-end bell and carriage     |
| `src/zemin-cizim.ts`, `zemin.ts` | `Zemin*.swift`, `Otostereogram.swift`, `MolaKarti.swift` | backdrops (canvas), Depth gaze moment, Break: Depth card |
| `src/muzik/*`                | `Muzik*.swift`                        | Tidal interpreter, generator, mood, synth (Web Audio), own-code file |
| `src/derin-mantik.ts`, `derin.ts` | `DerinOkumaMantik.swift`, `DerinOkuma.swift` | Deep reading (fn 3): text as a cross-eyed pair, depth by meaning |
| `src/ui/disaaktar.ts`        | `Export.swift`                        | export .txt/.md/PDF (print dialog), print              |
| `belgeler/`                  | `../Resources/Docs`                   | Windows-specific guide/privacy/license (tr, en/, az/)  |

Not ported on purpose: the on-device Apple model (local corrections, melody suggestions) and the macOS Focus shortcut.
Windows 11 silences notifications for full-screen apps by itself; the guide says so.

## Rules

1. **Logic parity with the mac app.** The files with the Swift counterpart listed above must behave identically. Strings are
   indexed in UTF-16 code units in both (JS strings = NSString), so ports can be line-by-line. On a Mac,
   `tests/esdeger/calistir.sh` compares Swift and TS on ~600 generated cases; it must report `0 fark`.
   `tests/esdeger/muzik/calistir.sh` does the same for the music generator and Tidal interpreter (same seed → same
   program and events). On Windows you can't run them; then be conservative in `diff.ts`, `notes.ts` and `muzik/`, and
   say so in the commit.
2. **Same data format as the mac app.** `~/Yazilar/*.txt` (UTF-8, LF), helper files in `~/Yazilar/.yazi/`. Settings keys are
   the mac UserDefaults keys (see `src/ayarlar.ts`). A folder must work on both machines.
3. **Don't edit `../Resources` or `../Sources`** from here (they belong to the mac app). Windows-only translations go to
   `src/lang/{en,az}.json` (overlay on `../Resources/Lang`); Windows-only docs go to `belgeler/`.
4. **Every user-visible string** goes through `L("Turkish text")` and needs en + az entries; `npm run diller` checks it.
   Write "fn X" in strings; `kisayolYazisi()` turns it into the active shortcut (Alt+X or Ctrl+Shift+X).
5. **Shortcuts:** left Alt + letter, matched by physical `e.code`. Never Ctrl+Alt (= AltGr on Turkish/AZ keyboards; it types
   @, ₺, €). AltGr is excluded via `getModifierState("AltGraph")`.
6. **Claude call:** headless `claude -p` with tools off, `--strict-mcp-config`, `--setting-sources ""`,
   `--no-session-persistence`, JSON output, `CREATE_NO_WINDOW`. Never send more than the documented amounts
   (`belgeler/GIZLILIK.md`). Never add network calls of Sagitta's own, telemetry or analytics.
7. **Pinned versions** in `package.json` and `Cargo.toml`; don't upgrade casually.
8. Licensor and author: Özden Onur Dalgıç. `belgeler/LISANS.md` is a legal text; don't change it without the author.

## If something fails on Windows

- `link.exe` / `msvc` errors: Visual Studio Build Tools with the "Desktop development with C++" workload is missing.
- WebView2 missing (Windows 10 only): install the Evergreen runtime from Microsoft.
- Status says "claude bulunamadı": see `claude_bul` in `src-tauri/src/lib.rs` for the search order.
- Path bugs: Windows paths use `\`; build paths in Rust with `PathBuf`, not string concatenation.
