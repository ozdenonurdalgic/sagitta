# Sagitta Guide (Windows)

Sagitta is a calm writing desk. Its name is Latin for “arrow”: the name physicists give to the arrow of entropy. An arrow only goes forward, and in Sagitta so does your writing.

## Philosophy: only forward

- **No looking back.** Writing, like life, flows forward. Sagitta opens in Forward mode: the cursor is always at the end, and there is no deleting.
- **Mistakes are fixed later, not in the moment.** You don't stop for a wrong letter, so the flow isn't broken. If you want to change something, you don't go back; you leave a note and keep going.
- **Someone tidies up behind you.** While you walk forward, Claude quietly tidies up behind you: it fixes typos and missing letters and works your notes into the text. Each change fades out and in softly; it doesn't steal your attention.
- **It doesn't write for you.** It won't finish your sentence or suggest text. If you ask, it poses a question, then steps aside.
- **If you really need to go back,** fn D switches to free mode; when you're done, fn D takes you back to the flow.

> Sagitta's shortcuts use the Alt key: hold the left Alt and press the letter. The right Alt (AltGr) doesn't count, so @, € and other characters still type. You can switch to Ctrl+Shift in Settings → Shortcuts.

## Getting started

**What you need:** Windows 10 or 11. For correction and inspiration, Claude Code installed and signed in on this computer, and your own Claude subscription. You can write without Claude Code too; correction and inspiration just won't work, and you'll see a short status line in the corner.

**First launch:** Sagitta opens with a setup assistant: language, license agreement, Claude Code connection, privacy, appearance, packs and keyboard. You can return to it any time from the menu (☰, top left) or Settings → General.

**Installing Claude Code:** open PowerShell from the Start menu and run:

```
irm https://claude.ai/install.ps1 | iex
```

On Windows, Claude Code also needs Git (Sagitta keeps the history of your writing with git too). If you don't have it:

```
winget install --id Git.Git -e
```

Then type `claude` in PowerShell and sign in with your Claude account. Sagitta looks for Claude Code in `%USERPROFILE%\.local\bin`, in npm's folder (`%APPDATA%\npm`) and on the PATH. If you installed it while Sagitta was open, use Settings → Writing & Claude → Test connection to look again.

**Guided tour:** Menu → Guided Tour walks you step by step through a practice piece. It doesn't touch your real writing; at the end the practice piece can be deleted.

## Writing

- All your writing lives in a single folder: **Yazilar** in your user folder (`C:\Users\<you>\Yazilar`). Each piece is a plain `.txt` file; you can open it in Notepad too.
- **Ctrl+N** opens a new piece. If the Faith pack is on, every new piece begins with the bismillah; Claude never touches that line.
- The sidebar on the left lists your pieces, most recently changed first; the title is the piece's first line. **Ctrl+\\** shows and hides the sidebar.
- Everything saves itself as you write. The folder is also a git repository: every correction round and important moment is quietly recorded, so you can always return to earlier versions.
- When Sagitta changes something, the old text slowly fades and the new one appears.
- **Ctrl+F** searches within the piece.
- **Ctrl +** and **Ctrl -** make the text larger and smaller; **Ctrl 0** resets it.

## Correction with Claude

Sagitta works like git: each piece has a “last reviewed version”. When it's time to correct, only what you've written since then goes to Claude.

- **On its own:** every five minutes, if enough new text has built up (with Smart round on: about 400 characters, a paragraph break, or 20 minutes of waiting).
- **fn S:** correct and save right now. Pieces are also corrected when you switch to another piece and when you quit.
- An unfinished last sentence waits for the next round; on fn S and on quit it is corrected too.
- Corrections are visible but quiet: the wrong word fades, the right one appears in sage green and slowly turns back to ink. If you changed that word in the meantime, Sagitta leaves it alone.
- Claude fixes only spelling mistakes, obvious typos and capitals at the start of sentences, following the rules of your writing language. It doesn't touch your word choice, your style or your punctuation. If it tries to rewrite, Sagitta doesn't apply that answer.
- **fn Z:** undoes Claude's last group of corrections. It doesn't touch the normal **Ctrl+Z**. With the Hands-off list on, Sagitta learns the correction you undid and won't make it again.
- The writing language (Settings → General) can be English, Turkish or Azerbaijani; Claude corrects by that language's rules.

## Inspiration

- **fn I:** Claude reads around the cursor and offers a short inspiration: an observation about where the text is going, a few questions, sometimes an image. It never finishes your sentence.
- The card rises softly from the bottom and fades when you keep writing. **Esc** or a click closes it.
- If the page is empty, you get a small spark to get you started.
- With the inspiration cache on, if the text has barely changed since the last inspiration, the same one is shown again and no tokens are spent.

## Forward mode and notes

Sagitta opens in **Forward mode**: you only write forward; the cursor is hidden and always at the end; there's no clicking, arrow keys, deleting, Ctrl+Z, pasting or drag and drop. **fn D** switches to free mode (the cursor, deleting and Ctrl+Z come back); **fn D** again takes you back to Forward mode.

Instead of going back to fix something, you leave a note:

- **⌫** (Backspace) opens a note (⟦, lavender italic). Write your note and close it with **⌫** again (⟧).
- A note is about the text before it: “navy instead of blue”, “delete the last sentence”, “add Maybe at the start”, or simply the right version.
- Notes are processed on fn S (or in a correction round): Claude finds the change you asked for, applies it and removes the note. fn Z undoes the edit.

**Quick notes** don't go to Claude; they're handled locally, right away:

- ⟦x⟧ deletes the last word before the note.
- ⟦xx⟧ deletes the last sentence.
- ⟦p⟧ starts a new paragraph where the note is.
- ⟦?⟧ is a “come back here” mark: small, lavender, it stays in the text, never goes to Claude and doesn't hold up correction.

## Rules and phrases

**Rules** are defined with a note and they stay:

- Abbreviation: ⟦rule: when I type /yt write Yours truly⟧. From then on, when you type **/yt**, Sagitta replaces it locally, without going to Claude.
- General rule: ⟦rule: from now on always write “okay”, not “OK”⟧. This sentence goes to Claude as an extra instruction in every correction round.
- Rules are listed in Settings → Writing & Claude; you can delete them there.

**Hands-off list:** corrections you undo with fn Z (such as “teh → the”) are written to the list and never applied again. It is listed in Settings → Writing & Claude.

## Packs

Packs are groups of items that depend on personal preference; none of them is required. They're offered during setup with nothing pre-selected; later you turn them on and off in Settings → Features.

- **Faith pack:** new pieces open with the bismillah (set in Amiri, never sent to Claude); Turkish religious phrases such as selamün aleyküm, inşallah, maşallah are always spelled correctly (only when the writing language is Turkish); the **/sav**, **/ra**, **/cc**, **/as** abbreviations expand. If you turn the pack off, the bismillah line stays in your older pieces.

## Features

In Settings → Features every extra feature can be turned off one by one: Hands-off list, quick notes, Smart round, inspiration cache. Reader's Eye, music, backdrops and rituals will come to Windows in later versions.

**Full screen (fn T or F11):** Sagitta goes full screen and the sidebar steps aside. If you want Windows' “Do not disturb”, you can turn it on yourself from the notification area.

## Keyboard shortcuts

**While writing**

- **fn S** · correct now
- **fn I** · inspire me
- **fn Z** · undo Claude's last correction
- **fn T** or **F11** · full screen
- **Esc** · close the card

**Forward mode and notes**

- **fn D** · Forward mode / free mode
- **⌫** · open a note, ⌫ again to close it
- ⟦x⟧ · ⟦xx⟧ · ⟦p⟧ · ⟦?⟧ · quick notes

**Window**

- **Ctrl+N** new piece · **Ctrl+,** settings · **Ctrl+\\** sidebar · **Ctrl+F** find · **F1** this guide · **Ctrl+/** shortcut card

## Privacy

- Your writing stays on this computer, in the Yazilar folder, as plain text; the history is in a local git repository.
- For correction, only what's been written since the last check and a short context go to Anthropic through your own Claude Code. Inspiration goes only when you ask for it.
- Sagitta collects no telemetry, analytics or advertising data, asks for no account, and never connects to the network on its own.

## Troubleshooting

- **The corner says “claude not found”:** Claude Code isn't installed or isn't where Sagitta looks. Install it with the command in Getting started, then Settings → Writing & Claude → Test connection.
- **“Couldn't reach Claude, I'll try later”:** check your internet connection, that you're signed in (run `claude` in PowerShell), and your usage limit. The uncorrected part isn't lost; it's tried again in the next round.
- **A correction never comes:** with Smart round on, Sagitta waits for enough new text to build up; fn S doesn't wait. While a note is open, the automatic round waits.
- **Alt shortcuts don't work:** make sure you use the left Alt. If they still don't, switch to Ctrl+Shift in Settings → Shortcuts.
- **I can't delete:** that's the point of Forward mode; ⌫ opens a note and mistakes are fixed behind you. If you really need to go back, fn D switches to free mode.
- **I need an older version of a piece:** the Yazilar folder is a git repository; look at the history with `git log` in PowerShell or open it in a git app.

## FAQ

**Does Sagitta write for me?**
No. Sagitta only fixes letters and obvious spelling mistakes. Even inspiration comes as questions and observations; it never offers ready-made sentences.

**Can I use it without a Claude subscription?**
Yes; writing, Forward mode, quick notes, phrases and rules work without Claude. Correction, notes that go to Claude and inspiration don't.

**Is my writing compatible with Sagitta on the Mac?**
Yes. The files have the same format (plain UTF-8 text, helper files in the `.yazi` folder); you can open the folder on both computers.

**Is Sagitta connected to Anthropic?**
No. Sagitta uses the Claude Code you installed; it isn't endorsed or supported by Anthropic.
