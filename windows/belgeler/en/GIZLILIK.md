# Privacy

In short: your writing stays on your computer. Sagitta collects nothing and never connects to a server on its own. For correction and inspiration, only the part that's needed goes to Anthropic through your own Claude Code.

## Where your writing lives

- Each piece is a plain `.txt` file in the writing folder (by default **Yazilar** in your user folder).
- The folder is also a local **git** repository: saves are quietly committed to it. The history is kept only on this computer; Sagitta never sends it anywhere (adding a remote is up to you).
- Sagitta's own small files are in the hidden `.yazi` folder inside it and aren't committed to git: your rules (`kurallar.json`), the Hands-off list (`dokunma.json`), the “last reviewed versions” (`baselines/`) and the inspiration cache.
- Your settings are in `%APPDATA%\com.kemal.sagitta\ayarlar.json`.

## What goes to Anthropic, and when

Sagitta runs the Claude Code you installed on this computer (`claude -p`) without opening a window. The request goes to Anthropic with your account, through Claude Code. Sagitta has no server in between. Claude Code runs with tools, plugins and session history turned off.

- **Correction** (every five minutes once enough new text has built up, on fn S, when switching pieces and on quit): only the part **newly written or changed** since the last check (at most 12,000 characters at a time) and at most 400 characters of context just before it, to make sense of it. Your general rules are added to the instruction.
- **Notes** (⟦ … ⟧, with ⌫ in Forward mode): the notes and at most 6,000 characters before them. ⟦x⟧ ⟦xx⟧ ⟦p⟧ ⟦?⟧ are never sent; they're handled locally.
- **Inspiration** (only when you press fn I): at most 3,000 characters before the cursor and 500 after it.
- **The editor's question** (only when you press fn I in Reader's Eye): the whole piece, at most 16,000 characters, with notes removed.
- **Music feeling** (only if “Let Claude pick the feeling” is on in Settings → Sounds → Music; off by default): while music plays, at most once every three minutes, the text you typed in the last minute (to Claude haiku).
- **Connection test** (if you ask for it in setup or settings): a three-word sentence.

Never sent: the bismillah line, “come back here” marks, your other pieces, file names, settings other than your rules, your git history.

The text sent is subject to Anthropic's own [terms](https://www.anthropic.com/legal) and privacy policy. Sagitta and its developer have no connection to Anthropic. If you never install or connect Claude Code, no text leaves your computer.

## What Sagitta doesn't collect

- No telemetry, usage analytics, crash reports or advertising IDs.
- No account, sign-up or email.
- Sagitta doesn't connect to the network on its own; the only outside connection is the Claude Code calls above.

(Windows' own diagnostic data may go to Microsoft depending on your choice in Settings → Privacy & security; WebView2, which draws Sagitta's window, is part of Microsoft Edge. These aren't under Sagitta's control.)

## Deleting

To delete a piece, just delete its file from the writing folder; earlier versions remain in the git history. To delete everything, delete the Yazilar folder (with the hidden `.git` and `.yazi` inside it) and the `%APPDATA%\com.kemal.sagitta` folder.

## Contact

Özden Onur Dalgıç · [Email]
