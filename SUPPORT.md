# Learn Anywhere support

Learn Anywhere is a free, open-source vocabulary trainer. This page explains where to find help and how to report a problem.

## Getting started

On Windows, the easiest way to install Learn Anywhere is the free [Microsoft Store](https://apps.microsoft.com/detail/9pljljzxzhk6?hl=en-US&gl=CH) version.

If you're new to Learn Anywhere, start with the step-by-step guide:

- [Quick start for Windows (English)](QUICKSTART.md)
- [Schnellstart für Windows (Deutsch)](QUICKSTART.de.md)

The program also includes a user guide. Open **Help > User guide** or press **F1**. You can read the [English user guide](packages/ui_kit/assets/help/en/00-index.md) and [German user guide](packages/ui_kit/assets/help/de/00-index.md) on GitHub too.

On first launch, Learn Anywhere can create a learning folder in Documents and copy an example English vocabulary deck into it. If you skipped that step, choose **Help > Copy examples...** to copy the examples later.

## Common questions

### Where are my vocabulary lists and statistics stored?

Your decks (`.vok`) and masks (`.inf`) are stored in the folders you choose. Statistics (`.sta`) are stored in a `statistics` subfolder beside each deck. The program's settings are stored separately in your Windows user profile, or the app's private settings location when installed from Microsoft Store.

For details, see the [privacy policy](PRIVACY.md).

### Can I use the program without an internet connection?

Yes. Learning, editing decks, statistics and the built-in help work offline. Text-to-speech uses voices available through your operating system; the behaviour of separately installed speech engines depends on those engines.

### How can I create my own vocabulary lists?

The [Windows quick start](QUICKSTART.md#part-2-learn-your-own-words) explains how to reuse the example mask and enter your own vocabulary. The built-in user guide explains how to create different card types.

### What if Windows blocks the downloaded ZIP version?

Only the ZIP version is affected. It is not signed, so Windows may show **Windows protected your PC** (choose **More info**, then **Run anyway**), and on some Windows 11 computers Smart App Control blocks it outright.

The [Microsoft Store version](https://apps.microsoft.com/detail/9pljljzxzhk6?hl=en-US&gl=CH) is signed by Microsoft. It starts without these warnings, and you never need to turn off Smart App Control or any other security feature for it. That makes it the recommended way to install Learn Anywhere on Windows.

If you use the ZIP version and Smart App Control blocks it, the only way to run it is to turn Smart App Control off for the whole computer. Step 5 of the [quick start](QUICKSTART.md#5-start-learn-anywhere) explains how, and what that means for your computer.

### Can I move my vocabulary files to another computer?

Yes. Copy the deck and any related mask files. To keep your learning history, also copy the deck's `statistics` subfolder. Keep backups before replacing or moving files.

## Report a bug or request a feature

Use [GitHub Issues](https://github.com/PescheHelfer/LearnAnywhere/issues) to report bugs, ask a question or suggest an improvement. A free GitHub account is needed to create an issue.

Before posting, please check whether someone has already reported the same problem. When reporting a bug, include:

1. Your operating system and version, for example Windows 11, Ubuntu or Android.
2. Your Learn Anywhere version, found under **Help > About** (or the app's About screen).
3. What you were trying to do, what happened and what you expected instead.
4. Steps that reproduce the problem, if you know them.
5. An error message or screenshot, if useful.

Please **do not share personal information or private vocabulary and statistics files publicly**. If a problem depends on a deck, try to reproduce it with the bundled example deck or a small anonymised file.

For privacy questions, you can also open an issue. The [privacy policy](PRIVACY.md) explains what Learn Anywhere stores and whether any data is transmitted.

## Updates and downloads

On Windows, the [Microsoft Store version](https://apps.microsoft.com/detail/9pljljzxzhk6?hl=en-US&gl=CH) updates automatically.

The portable Windows ZIP, the Linux AppImage and the Android APK are listed under [GitHub Releases](https://github.com/PescheHelfer/LearnAnywhere/releases). Desktop and Android companion versions are numbered separately; not every release contains a build for every platform.

## About support

Learn Anywhere is maintained as a free, open-source project. Reports and suggestions are welcome, but response times and fixes cannot be guaranteed.

Source code and project information: [Learn Anywhere on GitHub](https://github.com/PescheHelfer/LearnAnywhere).
