# Sagitta Guide

Sagitta is a calm writing desk. Its name is Latin for “arrow”: the name physicists give to the arrow of entropy. An arrow only goes forward, and in Sagitta so does your writing.

## Philosophy: only forward

- **No looking back.** Writing, like life, flows forward. Sagitta opens in Forward mode: the cursor is always at the end, and there is no deleting.
- **Mistakes are fixed later, not in the moment.** You don't stop for a wrong letter, so the flow isn't broken. If you want to change something, you don't go back; you leave a note and keep going.
- **Someone tidies up behind you.** While you walk forward, Claude quietly tidies up behind you: it fixes typos and missing letters and works your notes into the text. Each change fades out and in softly; it doesn't steal your attention.
- **It doesn't write for you.** It won't finish your sentence or suggest text. If you ask, it poses a question, then steps aside.
- **If you really need to go back,** fn D switches to free mode; when you're done, fn D takes you back to the flow.

> Every shortcut works with the fn key: hold fn, press the letter.

## Getting started

**What you need:** macOS 14 or later. For correction and inspiration, [Claude Code](https://claude.com/claude-code) installed and signed in on this Mac, and your own Claude subscription. You can write without Claude Code too; correction and inspiration just won't work, and you'll see a short status line in the corner.

**First launch:** Sagitta opens with a setup assistant: license agreement, Claude Code connection, privacy, focus, appearance, packs and keyboard. You can return to it any time from Help → [Setup Assistant](yazi:KURULUM).

**Installing Claude Code:** open Terminal and run:

```
curl -fsSL https://claude.ai/install.sh | bash
```

Then type `claude` in Terminal and sign in with your Claude account. Sagitta looks for Claude Code in `~/.local/bin`, `/opt/homebrew/bin`, `/usr/local/bin` or `~/.claude/local`. If you installed it while Sagitta was open, quit Sagitta and open it again.

**Guided tour:** Help → [Guided Tour](yazi:TUR) walks you step by step through a practice piece. It doesn't touch your real writing; at the end, the practice piece can be deleted if you like.

## Languages

Sagitta has two separate language settings, both in Settings → General → Language:

- **Interface language:** menus, settings, cards and this guide. Sagitta restarts when you change it.
- **Writing language:** the language you write in. Claude corrects, reads and answers in this language. It takes effect right away.

They don't have to match: you can use the interface in English and write in Turkish or Azerbaijani, or the other way round.

## Writing

- All your writing lives in a single folder: **Yazilar** in your home folder. Each piece is a plain `.txt` file; you can open it in any other app too.
- **⌘N** opens a new piece. If the Faith pack is on, every new piece begins with the bismillah; Claude never touches that line.
- The sidebar on the left lists your pieces, most recently changed first; the title is the piece's first line. **⌃⌘S** shows and hides the sidebar.
- Everything saves itself as you write. The folder is also a git repository: every correction round and important moment is quietly recorded, so you can always return to earlier versions.
- When Sagitta changes something, the old text slowly fades and the new one appears; the cursor waits where you left it.
- Pasted text always becomes plain text, so your writing always looks the same.
- **⌘F** searches within the piece.

## Correction with Claude

Sagitta works like git: each piece has a “last reviewed version”. When it's time to correct, only what you've written since then goes to Claude.

- **On its own:** every five minutes, if enough new text has built up (with Smart round on: about 400 characters, a paragraph break, or 20 minutes of waiting).
- **fn S:** correct and save right now. Pieces are also corrected when you switch to another piece and when you quit.
- An unfinished last sentence waits for the next round; on fn S and on quit it is corrected too.
- Corrections are visible but quiet: the wrong word fades, the right one appears in sage green and slowly turns back to ink. If you changed that word in the meantime, Sagitta leaves it alone.
- Claude fixes only spelling mistakes, obvious typos and capitals at the start of sentences, following the rules of your writing language (in Turkish this includes missing Turkish letters and the spelling of de/da, ki, mi; in Azerbaijani, letters such as ə, ğ, ı, ö, ş, ü, ç). It doesn't touch your word choice, your style or your punctuation. If it tries to rewrite, Sagitta doesn't apply that answer.
- **fn Z:** undoes Claude's last group of corrections. It doesn't touch the normal **⌘Z**. With the Hands-off list on, Sagitta learns the correction you undid and won't make it again.
- Correction uses the Sonnet model with the lightest settings; token use can be seen in the `kullanim.jsonl` file.

## Inspiration

- **fn I:** Claude reads around the cursor and offers a short inspiration: an observation about where the text is going, a few questions, sometimes an image. It never finishes your sentence.
- The card rises softly from the bottom and fades when you keep writing. **Esc** or a click closes it.
- If the page is empty, you get a small spark to get you started.
- With the inspiration cache on, if the text has barely changed since the last inspiration, the same one is shown again and no tokens are spent.
- Inspirations are kept in the `ilhamlar.jsonl` file.

## Forward mode and notes

Sagitta opens in **Forward mode**: you only write forward; the cursor is hidden and always at the end; there's no clicking, arrow keys, deleting, ⌘Z, pasting or drag and drop. **fn D** switches to free mode (the cursor, deleting and ⌘Z come back); **fn D** again takes you back to Forward mode.

Instead of going back to fix something, you leave a note:

- **⌫** opens a note (⟦, lavender italic). Write your note and close it with **⌫** again (⟧).
- A note is about the text before it: “navy instead of blue”, “delete the last sentence”, “add Maybe at the start”, or simply the right version.
- Notes are processed on fn S (or in a correction round): Claude finds the change you asked for, applies it and removes the note. fn Z undoes the edit.

**Quick notes** don't go to Claude; they're handled locally, right away:

- ⟦x⟧ deletes the last word before the note.
- ⟦xx⟧ deletes the last sentence.
- ⟦p⟧ starts a new paragraph where the note is.
- ⟦?⟧ is a “come back here” mark: small, lavender, it stays in the text, never goes to Claude and doesn't hold up correction.

While a note is open, the automatic round waits; fn S, switching pieces or quitting closes the note and processes it. Switching to free mode closes an open note on its own.

## Rules and phrases

**Rules** are defined with a note and they stay:

- Abbreviation: ⟦rule: when I type /yt write Yours truly⟧. From then on, when you type **/yt**, Sagitta replaces it locally, without going to Claude (unless it's attached to a letter or digit).
- General rule: ⟦rule: from now on always write “okay”, not “OK”⟧. This sentence goes to Claude as an extra instruction in every correction round.
- Rules apply only to newly written text. They are listed in the Sagitta → Rules menu; click one to delete it.

**Faith pack phrases (Turkish only):** with the Faith pack on (Settings → Features → Packs) and the writing language set to Turkish, Turkish religious phrases are always spelled correctly, without going to Claude: selamün aleyküm, aleyküm selam, inşallah, maşallah, elhamdülillah, sübhanallah, estağfurullah, bismillah. The capital of the first letter is kept (Insallah → İnşallah). In English or Azerbaijani writing this phrase list isn't applied.

**Ready-made abbreviations** (they expand to their Turkish forms):

- **/sav** → sallallahu aleyhi ve sellem
- **/ra** → radıyallahu anh
- **/cc** → celle celâlühû
- **/as** → aleyhisselam

Phrases and abbreviations come with the Faith pack and turn off with it.

**Hands-off list:** corrections you undo with fn Z (such as “teh → the”) are written to the list and never applied again. They are listed in the Sagitta → Hands-off List menu; click one to delete it.

## Reader's Eye and review

- **fn O · Skeleton:** the first sentence of each paragraph, with a thin bar showing its length; a reverse outline of your piece. Click a line to glide there, and that sentence lights up for a moment. fn O or Esc closes it.
- **fn R · Reader's Eye:** the text becomes read-only and is shown in a contrasting typeface (serif becomes sans, sans becomes serif), in a slightly narrower column. Click anywhere and leave a note with **⌫**; ⌫ again closes it. Notes are processed on fn S. Forward mode pauses while you're in Reader's Eye, and you return to the flow when you leave.
- **The editor's question:** in Reader's Eye, **fn I** brings three lines from a calm editor instead of inspiration: the sentence where the piece really begins, the place where interest drops, and “What is this piece's one-sentence claim?”. It quotes only your own sentences and never suggests new ones.
- **Echo map:** in Reader's Eye, word roots repeated close to each other are underlined with a faint lavender line.
- **fn B · Read aloud:** reads your piece in the best macOS voice available; the sentence being read softly lights up and fades. It starts from the cursor's paragraph (from the beginning in Forward mode or if you're at the end). **Space** pauses, fn B or Esc stops. For a nicer voice, download an enhanced voice from System Settings → Accessibility → Spoken Content.
- **fn 3 · Deep reading:** the last paragraphs of your piece appear as two copies side by side. Cross your eyes gently until the two dots above become three, and the text gains depth: the current sentence (the last one in Forward mode, the cursor's sentence in free mode) is in front, its paragraph a little behind, older paragraphs further and further back; ⟦notes⟧ float in their own layer in front of the text. If Claude corrects a word meanwhile, that word steps forward for a moment and settles back. It starts flat and deepens slowly once your eyes have settled. ↑ ↓ and the scroll wheel scroll; any other key takes you back to writing, and the key you pressed is typed. While you write the text always stays flat; this is a separate reading moment. With “Deep reading on its own” on in Features, it opens by itself after half a minute untouched (instead of the Depth backdrop's gaze moment). Staring long tires the eyes, and not everyone can see it.
- **Cuttings notebook:** in free mode, passages longer than 80 characters that you delete or replace are quietly saved. In Sagitta → Cuttings Notebook, click one to copy it to the clipboard.

## Music
- **fn M · Music:** music generated on your computer, playing softly behind you as you write. It's off by default; fn M turns it on, fn M again turns it off. Nothing is downloaded and no internet is needed.
- **Written in Tidal code:** the music is a few lines in TidalCycles, the language used in live coding (`d2 $ every 4 rev $ n "<[0 ~ 2 4] [4 ~ 2 0]>" # s "piyano"`). Every 8 or 16 bars, Sagitta rewrites the program the way a live coder would: a new motif, a different chord progression, other transformations, now and then a key change. The mood stays recognisable, but the same music never plays twice; the seed is renewed each time it starts.
- **Local model:** if Apple Intelligence is on on your Mac, the on-device language model suggests new melodies now and then (free, no internet). Each suggestion is tested before it plays and dropped if it doesn't fit. You can turn it off in Sagitta → Music → “Let the local model suggest melodies”.
- **Automatic:** your writing speed decides which lines play. When you write slowly, only a pad and a sparse melody; as you speed up, arpeggio, bass and a light rhythm come in. The feeling of what you wrote in the last minute also picks the mood: calm, melancholy, hopeful, joyful or deep. A change happens only at the start of a bar, and only after the same feeling is sensed twice in a row.
- **Show Playing Code:** shows the Tidal program playing right now, live; silent lines are marked.
- **Play My Own Code:** write the music yourself. Open Code File… opens `.yazi/muzik.tidal` (the first time it comes filled with the program that's playing); when you save, it plays from the next bar. `n` is the scale degree from the chord root (scales and chords come from the mood), `"k7"` is a chord; sounds: piyano, epiyano, pad, kalimba, bas, cin, bd, br, hh. If you add `-- enerji 0.5` at the end of a line, that line plays only at that writing speed.
- **Sagitta → Music:** you can fix the mood by hand, choose the volume (Whisper, Low, Medium, High) and turn off the rain texture. With “Let Claude pick the feeling” on, every few minutes the last minute's text goes to Claude haiku; when it's off (the default), the feeling is sensed only with a word list on your computer.

## Rituals

All of them are optional, and none of them spends tokens. The Hijri date in the Temmet line is written only when the Faith pack is on; otherwise the line begins with “End · …”. They come turned off; turn them on one by one in Features.

- **Threshold:** at launch the text is hidden; the bismillah (if the Faith pack is on and the piece begins with it) slowly appears, and below it the “tomorrow” line you left in recent days, or your last unfinished sentence. It steps aside on the first key, a click, or after a few seconds; your keystroke isn't swallowed.
- **Tomorrow line:** when you quit, if you wrote in that session, it asks “Where will you pick up tomorrow?”. Enter saves it (an empty Enter skips), Esc skips; if you do nothing, it skips on its own.
- **Temmet:** Sagitta → Finish Piece places a faint, centred closing line at the end of the piece: “Temmet · 12 November 2026 · 2 Jumada al-Akhirah 1448 · 1,234 words”. Claude doesn't touch this line; a small mark appears next to the piece in the sidebar.
- **Line-end bell and carriage:** in Forward mode, a small bell as you near the end of a line, and a carriage sound on Enter. It follows your key sound volume and stays silent if key sound is off.
- **Leaf:** in Forward mode, every 250 words the paper slides, the old writing gently fades and “Leaf 3” appears in the corner.
- **Hour light:** the paper's colour shifts very gently through the day: lavender at dawn, peach in the morning, straw in the afternoon, rose in the evening, violet at night. Not in dark themes.
- **Ink trace:** watercolour spots for the last three weeks at the bottom of the sidebar; the day you write grows darker. No numbers, no streaks; today's spot breathes slowly while you write.

## Look and sound

- **Theme:** View → Theme, or Settings. Soft pastel themes and dark themes; Automatic follows macOS light/dark appearance. Changes happen with a soft fade.
- **Font:** View → Font. Each font is shown in its own style in the menu.
- **Backdrop:** View → Backdrop. An optional, very slow living backdrop behind the text (clouds, snow, night sky…). The **Depth** backdrop is lights drifting in two windows side by side. While you write it stays faint; after half a minute without touching anything, the text slowly steps back and the windows and the two dots above them come forward. Then cross your eyes gently until the two dots above become three, and depth appears in the middle. Press any key and your writing returns at once; the text always stays flat.
- **Break: Depth Card:** in the View menu. An autostereogram (single-image stereogram) out of which Sagitta's arrow rises; choose parallel or cross-eyed viewing, and “New pattern” makes another one. Meant for a one- or two-minute eye break; staring long tires the eyes, and not everyone can see it.
- **Size:** **⌘+** enlarges, **⌘−** shrinks, **⌘0** returns to actual size.
- **Key sound:** real mechanical keyboard recordings; different packs, four volumes (Whisper, Low, Medium, High) or Off. Picking a pack plays a short sample.
- All your choices are saved; you can also choose them with a live preview in the Appearance step of the setup assistant.

## Packs

Packs are groups of items that depend on personal preference; none of them is required. They're offered during setup with nothing pre-selected; later you turn them on and off in Settings → Features or the Sagitta → Features menu.

- **Faith pack:** new pieces open with the bismillah (the line is set in Mishafi/Amiri and never goes to Claude); the Turkish religious phrase list (applied only when the writing language is Turkish) and the /sav, /ra, /cc, /as abbreviations; the Hijri date in the Temmet line; a choice of bismillah typeface. If you turn the pack off, the bismillah line stays in your older pieces; only new pieces open plain.

## Features

In Sagitta → Features (and in Settings) every extra feature can be turned off one by one; when it's off, Sagitta behaves as before. Correction tools and Reader's Eye come turned on; rituals, visual touches (hour light, ink trace, leaf) and the other reading tools (skeleton, read aloud, echo, cuttings) come turned off, and you can turn them on here.

- **Correction:** Hands-off list, quick notes, Smart round, inspiration cache.
- **Reading:** skeleton, Reader's Eye, read aloud, echo map, cuttings notebook.
- **Ritual and atmosphere:** tomorrow line, threshold, Temmet, line-end bell and carriage, leaf, hour light, ink trace.

**Focus (fn T):** Sagitta goes full screen, the sidebar steps aside and Do Not Disturb turns on; it turns off when you leave full screen. Because macOS doesn't let apps turn it on directly, you need two shortcuts in the Shortcuts app:

1. **Sagitta Odak Aç** (focus on): Set Focus → Do Not Disturb → Turn On.
2. **Sagitta Odak Kapat** (focus off): Set Focus → Do Not Disturb → Turn Off.

Name them exactly like this; Sagitta finds them by name.

Without the shortcuts, full screen still works; a short reminder appears in the corner.

## Keyboard shortcuts

For the full list: Help → [Keyboard Shortcuts](yazi:KISAYOLLAR).

**While writing**

- **fn S** · correct now
- **fn I** · inspire me (in Reader's Eye: the editor's question)
- **fn Z** · undo Claude's last correction
- **fn T** · full screen and Do Not Disturb
- **fn D** · Forward mode / free mode
- **Esc** · close the inspiration card or any open card

**While reading**

- **fn O** · skeleton
- **fn R** · Reader's Eye
- **fn B** · read aloud, stop
- **fn 3** · deep reading (cross-eyed)
- **fn M** · play music, stop
- **Space** · pause and resume reading aloud

**Notes**

- **⌫** (in Forward mode or Reader's Eye) · open, close a note
- **⟦x⟧ ⟦xx⟧ ⟦p⟧ ⟦?⟧** · last word, last sentence, paragraph, come back here

**App**

- **⌘N** new piece · **⌘,** Settings · **⌘F** find · **⌘?** this guide
- **⌘+ ⌘− ⌘0** text size · **⌃⌘S** sidebar
- **⌘Z / ⇧⌘Z** undo, redo (in free mode, outside Reader's Eye)

**About the fn key:** pressing fn on its own may open the emoji or dictation window in macOS. We suggest System Settings → Keyboard → “Press 🌐 key to” → **Do Nothing**. Sagitta's fn shortcuts work only while Sagitta is in front, and they don't clash with system shortcuts.

## Privacy

- Your writing stays on this Mac, as plain text in the Yazilar folder; its history is in a local git repository.
- For correction, only the part written since the last check and a short context go to Anthropic, through your own Claude Code. Inspiration and the editor's question go only when you ask.
- Sagitta collects no telemetry, analytics or advertising data, asks for no account and never connects to the network on its own.

Details: [Full privacy notice](yazi:GIZLILIK) · [License Agreement](yazi:LISANS) · [Third-Party Components](yazi:UCUNCU_TARAF) · [Release Notes](yazi:SURUM_NOTLARI)

## Troubleshooting

- **The corner says “claude not found”:** Claude Code isn't installed, or isn't in the places Sagitta looks. Install it with the command in Getting started, then quit and reopen Sagitta. The Claude Code step of the Setup Assistant shows its status.
- **“Couldn't reach Claude, I'll try later”:** check your internet connection, that you're signed in with `claude` in Terminal, and your usage limit. “Test connection” in the Setup Assistant checks it with one small request. The uncorrected part isn't lost; it's tried again in the next round.
- **A correction never comes:** with Smart round on, Sagitta waits for enough new text to build up; fn S doesn't wait. While a note is open, the automatic round waits.
- **The same wrong correction keeps coming back:** undo it with fn Z; the Hands-off list won't make it again. If it's a general tendency, define a rule.
- **Corrections are in the wrong language:** check the writing language in Settings → General → Language. It's separate from the interface language.
- **fn shortcuts don't work, or the emoji window opens:** in Keyboard settings set “Press 🌐 key to” → Do Nothing. Some external keyboards don't pass the fn key to macOS; you can use the commands in the Sagitta menu.
- **Do Not Disturb doesn't turn on:** check the exact names of the two shortcuts (Sagitta Odak Aç, Sagitta Odak Kapat). The “Try” button in the Focus step of the Setup Assistant tests them.
- **Read aloud is silent:** a voice for your language may not be installed: System Settings → Accessibility → Spoken Content.
- **I can't delete:** that's what Forward mode is for; ⌫ opens a note, and mistakes are fixed behind you. If you really need to go back, fn D switches to free mode.
- **I need an older version of a piece:** the Yazilar folder is a git repository; you can look through its history with `git log` in Terminal or open it in a git app.

## FAQ

**Does Sagitta write for me?**
No. Sagitta only fixes letters and obvious spelling mistakes. Even inspiration comes as questions and observations; it never offers ready-made sentences.

**Can I use it without a Claude subscription?**
Yes; writing, Forward mode, quick notes, phrases, rules, skeleton, Reader's Eye, read aloud and the rituals work without Claude. Correction, notes that go to Claude, inspiration and the editor's question don't.

**How many tokens does it use?**
Few: only the newly written part goes, with a short instruction and the lightest settings; inspiration only when you ask. Usage is listed line by line in `Yazilar/.yazi/kullanim.jsonl`.

**Can I write in a language other than the interface?**
Yes. Choose the writing language separately in Settings → General → Language; Claude corrects and answers in that language.

**Where is my writing, and how do I back it up?**
In the Yazilar folder in your home folder, as plain text. You can leave the folder to Time Machine, copy it, or sync it with your own remote git repository.

**Is Sagitta connected to Anthropic?**
No. Sagitta uses the Claude Code you installed; it isn't endorsed or supported by Anthropic.

**How many computers can I install it on?**
The license is for one person; you can install it on your own Macs. For details see the [License Agreement](yazi:LISANS).

**I don't like a feature.**
Turn it off in Sagitta → Features; Sagitta behaves as before.
