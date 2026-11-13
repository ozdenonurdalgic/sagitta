# Privacy

In short: your writing stays on your computer. Sagitta collects nothing and never connects to any server by itself. For correction and inspiration, only the piece that's needed goes to Anthropic, through your own Claude Code.

## Where your writing lives

- Each piece is a plain `.txt` file in your writings folder (by default **Yazilar** in your home folder).
- The folder is also a local **git** repository: saves are quietly committed to it. The history is kept only on this Mac; Sagitta never sends it anywhere (adding a remote is up to you).
- Sagitta's own small files are in the hidden `.yazi` folder inside it and aren't committed to git: the usage log (`kullanim.jsonl`: only model names and token counts), inspirations (`ilhamlar.jsonl`), your rules (`kurallar.json`), the Hands-off list (`dokunma.json`), the “last reviewed versions” (`baselines/`), the cuttings notebook (`kesikler/`), tomorrow lines and finished pieces.

## What goes to Anthropic, and when

Sagitta runs the Claude Code you installed on this Mac (`claude -p`) invisibly. The request goes to Anthropic through Claude Code, with your account. Sagitta has no server in between. Claude Code is run with tools, plugins and session history turned off.

- **Correction** (every five minutes when enough new text has built up, on fn S, when you switch pieces and when you quit): only the part **newly written or changed** since the last check (at most 12,000 characters at a time), plus up to 400 characters of context just before it to work out the meaning. Your general rules are added to the instruction too.
- **Notes** (⟦ … ⟧, with ⌫ in Forward mode): the notes and at most 6,000 characters before them. ⟦x⟧ ⟦xx⟧ ⟦p⟧ ⟦?⟧ are never sent; they're handled locally.
- **Inspiration** (only when you press fn I): at most 3,000 characters before the cursor and 500 after it.
- **The editor's question** (only when you press fn I in Reader's Eye): the whole piece, at most 16,000 characters, with notes removed.
- **Connection test** (during setup, if you choose): a three-word sentence.

Never sent: the bismillah line, the Temmet line, “come back here” marks, your other pieces, file names, your settings other than the list of rules, your git history.

The text that is sent is subject to Anthropic's own [terms of use](https://www.anthropic.com/legal) and privacy policy. Sagitta and its developer are not affiliated with Anthropic. If you never install or connect Claude Code, no text leaves your Mac.

## What Sagitta doesn't collect

- No telemetry, usage analytics, crash reports or advertising IDs.
- No account, sign-up or email.
- Sagitta never connects to the network by itself; the only outside connection is the Claude Code calls above.

(macOS's own crash reports may go to Apple depending on your choice in System Settings; that is outside Sagitta's control.)

## Other features that run locally

- **Read aloud**: with macOS's built-in voices, on this Mac.
- **Hour light**: sun times are calculated on the device; location services aren't used (the default location is Istanbul).
- **Focus**: runs the two shortcuts you created.
- **Ink trace**: counted from the local git log.

## Deleting

To delete a piece, just delete its file from the writings folder; earlier versions remain in the git history. To delete everything, delete the Yazilar folder (together with the hidden `.git` and `.yazi` inside it).

## Contact

Özden Onur Dalgıç · [E-posta]
