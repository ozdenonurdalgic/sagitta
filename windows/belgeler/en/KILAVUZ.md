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

## Reader's Eye and review

- **fn O · Skeleton:** the first sentence of each paragraph, with a thin bar showing its length; a reverse outline of your piece. Click a line to glide there, and that sentence lights up for a moment. fn O or Esc closes it.
- **fn R · Reader's Eye:** the text becomes read-only and is shown in a contrasting typeface (serif becomes sans, sans becomes serif), in a slightly narrower column. Click anywhere and leave a note with **⌫**; ⌫ again closes it. Notes are processed on fn S. Forward mode pauses while you're in Reader's Eye, and you return to the flow when you leave.
- **The editor's question:** in Reader's Eye, **fn I** brings three lines from a calm editor instead of inspiration: the sentence where the piece really begins, the place where interest drops, and “What is this piece's one-sentence claim?”. It quotes only your own sentences and never suggests new ones.
- **Echo map:** in Reader's Eye, word roots repeated close to each other are underlined with a faint lavender line.
- **fn B · Read aloud:** reads your piece with a Windows voice installed on this computer; the sentence being read softly lights up and fades. Only on-device voices are used; the text goes nowhere. It starts from the cursor's paragraph (from the beginning in Forward mode or if you're at the end). **Space** pauses, fn B or Esc stops. If there's no voice for your writing language: Windows Settings → Time & language → Speech → Add voices.
- **fn 3 · Deep reading:** the last paragraphs of your piece appear as two copies side by side. Cross your eyes gently until the two dots above become three, and the text gains depth: the current sentence (the last one in Forward mode, the cursor's sentence in free mode) is in front, its paragraph a little behind, older paragraphs further and further back; ⟦notes⟧ float in their own layer in front of the text. If Claude corrects a word meanwhile, that word steps forward for a moment and settles back. It starts flat and deepens slowly once your eyes have settled. ↑ ↓ and the scroll wheel scroll; any other key takes you back to writing, and the key you pressed is typed. While you write the text always stays flat; this is a separate reading moment. With “Deep reading on its own” on in Features, it opens by itself after half a minute untouched (instead of the Depth backdrop's gaze moment). Staring long tires the eyes, and not everyone can see it.
- **Cuttings notebook:** in free mode, passages longer than 80 characters that you delete or replace are quietly saved. In the menu → Cuttings Notebook, click one to copy it to the clipboard.

Of the reading tools, Reader's Eye comes turned on; the skeleton, read aloud, echo map and cuttings notebook are turned on in Settings → Features.

## Music

- **fn M · Music:** music generated on your computer, playing softly behind you as you write. It's off by default; fn M turns it on, fn M again turns it off. Nothing is downloaded and no internet is needed.
- **Written in Tidal code:** the music is a few lines in TidalCycles, the language used in live coding (`d2 $ every 4 rev $ n "<[0 ~ 2 4] [4 ~ 2 0]>" # s "piyano"`). Every 8 or 16 bars, Sagitta rewrites the program the way a live coder would: a new motif, a different chord progression, other transformations, now and then a key change. The mood stays recognisable, but the same music never plays twice; the seed is renewed each time it starts.
- **Automatic:** your writing speed decides which lines play. When you write slowly, only a pad and a sparse melody; as you speed up, arpeggio, bass and a light rhythm come in. The feeling of what you wrote in the last minute also picks the mood: calm, melancholy, hopeful, joyful or deep. A change happens only at the start of a bar, and only after the same feeling is sensed twice in a row.
- **Show Playing Code** (in the menu): shows the Tidal program playing right now, live; silent lines are marked.
- **Play My Own Code** (Settings → Sounds → Music): write the music yourself. Open Code File… opens `.yazi\muzik.tidal` in Notepad (the first time it comes filled with the program that's playing); when you save, it plays from the next bar. `n` is the scale degree from the chord root (scales and chords come from the mood), `"k7"` is a chord; sounds: piyano, epiyano, pad, kalimba, bas, cin, bd, br, hh. If you add `-- enerji 0.5` at the end of a line, that line plays only at that writing speed.
- **Settings → Sounds → Music:** you can fix the mood by hand, choose the volume (Whisper, Low, Medium, High) and turn off the rain texture. With “Let Claude pick the feeling” on, every few minutes the last minute's text goes to Claude haiku; when it's off (the default), the feeling is sensed only with a word list on your computer.
- The Mac version's “let the local model suggest melodies” (Apple's on-device model) isn't available on Windows; the music plays from the generator.

## Rituals

All of them are optional, and none of them spends tokens. The Hijri date in the Temmet line is written only when the Faith pack is on; otherwise the line begins with “End · …”. They come turned off; turn them on one by one in Settings → Features.

- **Threshold:** at launch the text is hidden; the bismillah (if the Faith pack is on and the piece begins with it) slowly appears, and below it the “tomorrow” line you left in recent days, or your last unfinished sentence. It steps aside on the first key, a click, or after a few seconds; your keystroke isn't swallowed.
- **Tomorrow line:** when you quit, if you wrote in that session, it asks “Where will you pick up tomorrow?”. Enter saves it (an empty Enter skips), Esc skips; if you do nothing, it skips on its own.
- **Temmet:** menu → Finish Piece (Temmet) places a faint, centred closing line at the end of the piece: “Temmet · 12 November 2026 · 2 Jumada al-Akhirah 1448 · 1,234 words”. Claude doesn't touch this line; a small mark appears next to the piece in the sidebar.
- **Line-end bell and carriage:** in Forward mode, a small bell as you near the end of a line, and a carriage sound on Enter. It follows your key sound volume and stays silent if key sound is off.
- **Leaf:** in Forward mode, every 250 words the paper slides, the old writing gently fades and “Leaf 3” appears in the corner.
- **Hour light:** the paper's colour shifts very gently through the day: lavender at dawn, peach in the morning, straw in the afternoon, rose in the evening, violet at night. Not in dark themes.
- **Ink trace:** watercolour spots for the last three weeks at the bottom of the sidebar; the day you write grows darker. No numbers, no streaks; today's spot breathes slowly while you write.

## Look and sound

- **Theme:** Settings → Appearance. Soft pastel themes and dark themes; Automatic follows Windows' light/dark setting. Changes happen with a soft fade.
- **Font:** Settings → Appearance. Sagitta's own fonts (Literata, Lora…) and your Windows fonts.
- **Backdrop:** Settings → Appearance → Backdrop (or Backdrop Settings… in the menu). An optional, very slow living backdrop behind the text (clouds, snow, night sky…); each has a small preview, and you can adjust its density and speed. The **Depth** backdrop is lights drifting in two windows side by side. While you write it stays faint; after half a minute without touching anything, the text slowly steps back and the windows and the two dots above them come forward. Then cross your eyes gently until the two dots above become three, and depth appears in the middle. Press any key and your writing returns at once; the text always stays flat. The backdrop stops while Sagitta is in the background, is nearly still if Windows' “Animation effects” is off, and fades in Reader's Eye.
- **Break: Depth Card** (in the menu): an autostereogram (single-image stereogram) out of which Sagitta's arrow rises; choose parallel or cross-eyed viewing, and “New pattern” makes another one. Meant for a one- or two-minute eye break; staring long tires the eyes, and not everyone can see it.
- **Size:** **Ctrl +** enlarges, **Ctrl -** shrinks, **Ctrl 0** returns to the default.
- **Key sound** (Settings → Sounds): real mechanical keyboard recordings; different packs, four volumes (Whisper, Low, Medium, High) or Off. Picking a pack plays a short sample.

## Export and print

- **Ctrl+Shift+E · Export:** saves the open piece as plain text (.txt), Markdown (.md) or PDF. “Remove notes and ⟦?⟧ marks” is on by default. The piece itself stays as it is in the Yazilar folder; this is only a copy.
- **PDF:** the Windows print dialog opens; choose **Save as PDF** (or **Microsoft Print to PDF**) as the printer.
- **Ctrl+P · Print:** white paper, dark ink; the bismillah and the temmet stay centred.

## Packs

Packs are groups of items that depend on personal preference; none of them is required. They're offered during setup with nothing pre-selected; later you turn them on and off in Settings → Features.

- **Faith pack:** new pieces open with the bismillah (set in Amiri, never sent to Claude); Turkish religious phrases such as selamün aleyküm, inşallah, maşallah are always spelled correctly (only when the writing language is Turkish); the **/sav**, **/ra**, **/cc**, **/as** abbreviations expand. If you turn the pack off, the bismillah line stays in your older pieces.

## Features

In Settings → Features every extra feature can be turned on and off one by one: Hands-off list, quick notes, Smart round, inspiration cache, the reading tools and the rituals. Music is turned on with fn M, the backdrop in Settings → Appearance.

The Mac version's on-device Apple model isn't available on Windows; correction and inspiration work only with Claude Code.

**Full screen (fn T or F11):** Sagitta goes full screen and the sidebar steps aside. Windows 11 silences notifications on its own for full-screen apps (Settings → System → Notifications → “Turn on do not disturb automatically”, on by default). You can also turn on “Do not disturb” yourself from the notification area.

## Keyboard shortcuts

**While writing**

- **fn S** · correct now
- **fn I** · inspire me
- **fn Z** · undo Claude's last correction
- **fn T** or **F11** · full screen
- **Esc** · close the card

**Reading and music**

- **fn O** · skeleton
- **fn R** · Reader's Eye
- **fn B** · read aloud (**Space** pauses)
- **fn 3** · deep reading (cross-eyed)
- **fn M** · music

**Forward mode and notes**

- **fn D** · Forward mode / free mode
- **⌫** · open a note, ⌫ again to close it
- ⟦x⟧ · ⟦xx⟧ · ⟦p⟧ · ⟦?⟧ · quick notes

**Window**

- **Ctrl+N** new piece · **Ctrl+,** settings · **Ctrl+\\** sidebar · **Ctrl+F** find · **F1** this guide · **Ctrl+/** shortcut card
- **Ctrl+Shift+E** export · **Ctrl+P** print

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
