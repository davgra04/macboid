<p align="center">
  <img src="Assets/AppIcon-1024x1024.png" width="128" height="128" alt="MacBoid app icon">
</p>

<h1 align="center">MacBoid</h1>

<p align="center">
  A cut-down personal fork of <a href="https://github.com/moona3k/macparakeet">MacParakeet</a>.
  Dictation only. The original app is meetings, file transcription, Ask, and a lot more.
  This one keeps the part I actually use.
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-blue.svg" alt="GPL-3.0 License"></a>
  <img src="https://img.shields.io/badge/macOS-14.2%2B-000000.svg" alt="macOS 14.2+">
  <img src="https://img.shields.io/badge/Apple%20Silicon-only-333333.svg" alt="Apple Silicon only">
</p>

## What it does

Press a hotkey, talk, and the text is pasted into whatever app is in front.
Recent takes stay on the Mac, with audio playback. Settings is the hotkey and
the speech engine: Parakeet, Whisper, Nemotron, or Cohere. Vocabulary is word
replacements plus a Raw or Clean pass.

Speech recognition stays on the machine. The first launch downloads a model
from Hugging Face.

Meetings, file and video transcription, Ask, Transforms, sharing, and Voice
Control are gone.

## Build

Xcode is required. The Command Line Tools are not enough.

```bash
git clone https://github.com/davgra04/macboid.git
cd macboid
scripts/dev/run_app.sh
```

That builds **MacBoid Dev** (`com.macparakeet.dev`). It does not replace an
installed MacParakeet. Quit MacParakeet first if both would listen for the
same hotkey.

## GitHub releases

A downloadable build can go on GitHub Releases. It will not be notarized.
Notarization needs a paid Apple Developer Program membership and a Developer
ID certificate. There is no free notarization path.

macOS will say it cannot check an unsigned download for malware. Right-click
the app, choose Open, and confirm. After that it launches normally.

## Tech stack

| Layer | Choice |
|-------|--------|
| STT | Parakeet via [FluidAudio](https://github.com/FluidInference/FluidAudio) CoreML, plus local Nemotron, Cohere Transcribe, and WhisperKit |
| Language | Swift 6 language mode (package tools-version 5.9) and SwiftUI |
| Database | SQLite via GRDB |
| Platform | macOS 14.2+, Apple Silicon |

## License

GPL-3.0, same as [MacParakeet](https://github.com/moona3k/macparakeet).
[Full license](LICENSE).
