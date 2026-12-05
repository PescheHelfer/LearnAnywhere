# Quick start for Windows

**About 10 minutes · a Windows PC · no account, no sign-up**

*Auf Deutsch: [Schnellstart für Windows](QUICKSTART.de.md)*

Here is what you are going to do:

1. Put Learn Anywhere on your PC.
2. Set up a ready-made list of English words.
3. Practise your first words.

> [!TIP]
> **Recommended: Microsoft Store.** Learn Anywhere is available for free from the
> [Microsoft Store](https://apps.microsoft.com/detail/9pljljzxzhk6?hl=en-US&gl=CH). This
> is the easiest way to install it: the Store version is signed, updates automatically,
> and starts without the security warnings in step 5.
>
> Install it from the Store page, then click **Open** and continue with
> [step 6](#6-set-up-your-learning-folder). From then on you find Learn Anywhere in the
> Start menu.
>
> Steps 1 to 5 are for the portable ZIP version, for a PC without the Store or to carry
> the program on a USB stick.

Follow the steps in order. You don't need to understand everything yet. Each step tells
you what you should see afterwards, so you always know you're on track.

*Most screenshots were taken on a German Windows, so their labels are in German.*

## Part 1: Your first practice session

### 1. Download the program

*Installed from the Microsoft Store? Skip to [step 6](#6-set-up-your-learning-folder).*

Click here: **[Download Learn Anywhere 1.5.0 for Windows](https://github.com/PescheHelfer/LearnAnywhere/releases/download/desktop-v1.5.0/Learn_Anywhere-1.5.0-x86_64.zip)**
(a ZIP file, about 13 MB).

*Your browser saves `Learn_Anywhere-1.5.0-x86_64.zip`, usually in your `Downloads`
folder.*

If the link doesn't work, open the
[Releases page](https://github.com/PescheHelfer/LearnAnywhere/releases), find the newest
release whose tag starts with `desktop-v`, and click the file marked **Windows**.

### 2. Unpack the ZIP file

Open your `Downloads` folder, right-click the ZIP file and choose **Extract All…**.

[<img src="screenshots/quickstart/01-extract-all.png" width="560" alt="Extract All">](screenshots/quickstart/01-extract-all.png)

In the window that opens, change the name of the destination folder to `LearnAnywhere`,
then click **Extract**:

[<img src="screenshots/quickstart/02-extract-all.png" width="560" alt="Rename the destination folder">](screenshots/quickstart/02-extract-all.png)

> [!IMPORTANT]
> Don't double-click the program while it is still *inside* the ZIP file. Windows then
> starts a temporary copy without the files the program needs, and it can't work
> properly. Always extract first.

### 3. Move the program to its place

Programs without an installer can go in your personal programs folder, for example.
That doesn't need administrator rights.

1. Select the folder from step 2 (`...\Downloads\LearnAnywhere`).
2. Press `Ctrl+X` to cut it.
3. Click into the address bar at the top of the window, type `%LOCALAPPDATA%\Programs`
   and press `Enter`.
4. Press `Ctrl+V` to paste the folder there.

*The program now lives in `%LOCALAPPDATA%\Programs\LearnAnywhere`.*

If Windows says it can't find the folder, type `%LOCALAPPDATA%` instead, make a new
folder called `Programs` (`Ctrl+Shift+N`), open it and paste there.

<details>
<summary>Other places that also work</summary>

- **Documents or Desktop**: easy to find, but not really meant for programs.
- **C:\Program Files**: the classic place, but you need administrator rights to put
  anything there.

</details>

### 4. Make a shortcut

Open the `LearnAnywhere` folder you just pasted. Right-click `LearnAnywhere.exe` and
choose **Send to ▸ Desktop (create shortcut)**. On Windows 11, **Send to** is hidden
under **Show more options**.

*A Learn Anywhere icon appears on your desktop. From now on, start the program from
there (see step 5).*

### 5. Start Learn Anywhere

Double-click the new icon on your desktop.

The first time, Windows may show a blue window: **Windows protected your PC**.

> [!IMPORTANT]
> Click **More info**, then **Run anyway**. Windows shows this warning for every program
> that was downloaded from the internet and isn't signed with a paid certificate.
> The ZIP version of Learn Anywhere has no certificate. You only see the warning once.
> The version from the Microsoft Store is signed by Microsoft and never shows it.

[<img src="screenshots/quickstart/03-windowsdefender.png" width="500" alt="Windows protected your PC">](screenshots/quickstart/03-windowsdefender.png)

[<img src="screenshots/quickstart/04-runanyway.png" width="500" alt="Run the program anyway">](screenshots/quickstart/04-runanyway.png)

On some Windows 11 computers you see a different message instead. It names **Smart App
Control**, and there is no **Run anyway**.

> [!IMPORTANT]
> Smart App Control is a Windows 11 feature that stops every program unless it is signed
> with a paid certificate or Microsoft already knows it. The message doesn't mean a virus
> was found. Smart App Control does not block the Microsoft Store version, so installing
> [that version](https://apps.microsoft.com/detail/9pljljzxzhk6?hl=en-US&gl=CH) is the
> better way out. For the ZIP version there are no
> exceptions, so you can't allow just Learn Anywhere. The only way to run the ZIP version
> is to turn the feature off for the whole computer:
>
> 1. Open **Windows Security** from the Start menu.
> 2. Click **App & browser control**, then **Smart App Control settings**.
> 3. Choose **Off** and confirm.
> 4. Double-click the icon on your desktop again. If the blue window appears, continue as
>    described above.
>
> **What this means for your computer:**
>
> - It stays protected. Microsoft Defender and the blue warning keep working. What's gone
>   is the extra check that stops unknown programs before they start, so be careful what
>   you download.
> - The setting applies to every program. If the computer isn't yours, ask its owner first.
> - Windows may warn that the feature can only be turned on again by resetting or
>   reinstalling Windows. If you see that warning, treat this as a decision for good.
>   Recent versions of Windows 11 no longer have this limit, but turning the feature back
>   on blocks the ZIP version again.

*The program opens and shows **Welcome to Learn Anywhere**.*

### 6. Set up your learning folder

The welcome window proposes a folder for your learning files: `LearnAnywhere` in your
`Documents` folder. Your files stay there, apart from the program, so an update of the
program never touches them.

Leave **Copy the example deck and open it** ticked and click **OK**.

[<img src="screenshots/quickstart/06-welcome.png" width="560" alt="The welcome window">](screenshots/quickstart/06-welcome.png)

*The program reports **Examples copied to …\LearnAnywhere\Examples\English.***
*The folder holds two files: `FamilyRelations.vok` and `English.inf`.*

A file like `FamilyRelations.vok` is called a **deck**, and each card in it is a
**unit**. This deck holds 68 English words about family, many with an example sentence.
It is already open.

Do you see a small cloud icon next to **Documents** in File Explorer? Then the folder is
part of OneDrive, and your learning files are backed up automatically.

Decks you got from classmates go into `Documents\LearnAnywhere` too.

No welcome window? Then Learn Anywhere was already used on this computer. Choose
**Help ▸ Copy examples...** and click **Copy** instead.

### 7. Set up the practice session

Choose **Learn ▸ Practice setup**. Under **Mode**, pick **Drill mode** or **Level
learning**. Leave everything else as it is and press **Start session**.

**Level learning** starts easy and gets harder as you improve: first you see the whole
answer, later only some of its letters, and in the end nothing at all.

**Drill mode** gives no help and asks for the whole answer straight away. That is the
same as the last level of Level learning.

Either way, a unit keeps being asked until you have answered it correctly in at least
40 % of your attempts (the **Mastery threshold**). In Level learning, this count only
starts at the last level.

[<img src="screenshots/quickstart/07-practice-setup.png" width="560" alt="The Practice setup screen">](screenshots/quickstart/07-practice-setup.png)

### 8. Answer your first card

In **Level learning**, the program shows a German word together with its English
translation.

1. Press **Hide & type** (`F10`). *The English word disappears.*
2. Type it from memory and press `Enter`. *The program tells you whether it was right.*
3. Press `Enter` again for the next card.

In **Drill mode**, you only see the German word. Type the English word straight away and
press `Enter`, then `Enter` again for the next card.

Press `Esc` whenever you want to stop. Your progress is saved automatically.

[<img src="screenshots/quickstart/08-practice.png" width="560" alt="Answering a card">](screenshots/quickstart/08-practice.png)

## You're done! 🎉

You have installed Learn Anywhere and practised your first words.

Next time, the first screen lists your deck under **Recent decks**. One click opens it,
and the program remembers how well you already know each word.

Everything below is optional. Come back to it whenever you like.

## Part 2: Learn your own words

Want to practise the words from your own schoolbook? Reuse the example's **mask**: the
`English.inf` file, which says what a card looks like (a German field, an English field
and room for notes). Then all you do is type in your words.

1. Choose **File ▸ Clear units from memory...** and confirm. *Nothing is deleted from
   your disk.*
2. Choose **Load existing mask...** and open `English.inf` in
   `Documents\LearnAnywhere\Examples\English`.
3. Choose **Edit ▸ Unit editor** and press **Insert unit**.
4. Under **Choose category**, pick **1 Zeile**: one German word, one English word.
5. Type the German word into **DEUTSCH**, press `Tab`, and type the English word into
   **ENGLISCH**. The **Bemerkungen** fields are for notes; you can leave them empty.
6. Press **Next** (`F3`) for the next word and repeat. When you're finished, press
   **Done**.
7. Choose **File ▸ Save deck as...**, go to `Documents\LearnAnywhere\Examples\English`
   and save it under a name of your own, for example `MyWords.vok`.

Then practise it just like in steps 7 and 8.

**Another subject?** Make a folder for it next to `Examples`, for example
`Documents\LearnAnywhere\French`. A new language needs a mask of its own, made in the
mask editor (see Part 3).

**Lots of words to type?** The file format is plain text and
[documented](docs/file-formats.md), so an AI chatbot can turn a photo of your word list
into a deck for you.

## Part 3: Going further

The complete user guide is built into the program: press `F1` or choose
**Help ▸ User guide**. The same chapters are here on GitHub:

- [The mask editor](packages/ui_kit/assets/help/en/05-mask-editor.md): make your own
  mask, for example for French, or for verbs with all their forms.
- [Concepts](packages/ui_kit/assets/help/en/02-concepts.md): deck, mask, unit and the
  other words the guide uses.
- [Learning sessions](packages/ui_kit/assets/help/en/06-learning-sessions.md): the four
  ways to practise.
- [Statistics](packages/ui_kit/assets/help/en/09-statistics.md): see what you already
  know and what you keep getting wrong.
- [Speech](packages/ui_kit/assets/help/en/15-speech.md): have your words read aloud.
- [The Android companion](packages/ui_kit/assets/help/en/14-android-companion.md):
  practise on your phone.
