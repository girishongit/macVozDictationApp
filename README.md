# VozType — Local Voice Dictation for Mac

VozType is a free, fully offline dictation app for macOS. Hold a hotkey, speak, release — your words appear wherever your cursor is. No internet required, no cloud, no subscription. Everything runs locally on your Mac using Apple's Neural Engine.

---

## What it does

- Hold **Cmd + Option** to start recording
- Speak naturally
- Release **Cmd + Option** — your speech is transcribed and typed at your cursor
- Works in any app: browsers, terminals, code editors, email, notes, chat

The mic icon in the floating pill turns **green** when your voice is being picked up, so you always know it's listening.

---

## Requirements

Before you begin, make sure your Mac meets these requirements:

| Requirement | Details |
|---|---|
| **macOS** | Sonoma 14.0 or later |
| **Mac chip** | Apple Silicon (M1, M2, M3, M4 …) — needed for the Neural Engine |
| **Xcode Command Line Tools** | Free, from Apple — instructions below |
| **Internet** | Only needed once on first launch to download the AI model (~337 MB) |

---

## Step 1 — Install Xcode Command Line Tools

These are free developer tools from Apple. You do not need the full Xcode app.

1. Open the **Terminal** app (press **Cmd + Space**, type `Terminal`, press Enter)
2. Paste this command and press Enter:

```
xcode-select --install
```

3. A dialog will pop up asking you to install — click **Install** and wait for it to finish (a few minutes)

If it says `"command line tools are already installed"` you're good to skip this step.

---

## Step 2 — Clone the repository

"Cloning" means downloading the source code to your Mac.

1. Open **Terminal**
2. Choose a folder where you want to keep the project. For example, your Documents folder:

```
cd ~/Documents
```

3. Download the code:

```
git clone git@github.com:girishongit/macVozDictationApp.git
```

4. Move into the project folder:

```
cd macVozDictationApp
```

---

## Step 3 — Build the app

This compiles the source code into a runnable Mac app. It takes about 1–2 minutes the first time because it downloads Swift packages automatically.

```
swift build -c release
```

When it finishes you'll see `Build complete!`

---

## Step 4 — Create the app bundle

macOS apps need to be packaged as a `.app` bundle. Run these commands one by one:

```bash
# Create the folder structure
mkdir -p VozTypeDictation.app/Contents/MacOS

# Copy the compiled binary
cp .build/release/VozTypeDictation VozTypeDictation.app/Contents/MacOS/

# Copy the app metadata
cp Sources/VozTypeDictation/Info.plist VozTypeDictation.app/Contents/

# Sign the app (required on modern macOS)
codesign --force --deep --sign - VozTypeDictation.app
```

---

## Step 5 — Launch the app

```
open VozTypeDictation.app
```

### First launch — model download

The first time you open VozType, a window will appear showing a download progress bar. It downloads the Voz AI model (~337 MB) to your Mac. **This only happens once.** After that the app works fully offline.

> Depending on your internet speed this can take anywhere from 30 seconds to a few minutes.

---

## Step 6 — Grant permissions

macOS will ask for two permissions. Both are required:

### Accessibility
VozType needs this to detect when you're typing in a text field and to insert text at your cursor.

1. Go to **System Settings → Privacy & Security → Accessibility**
2. Click the **+** button and add `VozTypeDictation.app`
3. Make sure the toggle next to it is **on**

After granting Accessibility, **quit and relaunch** the app.

### Microphone
VozType needs this to hear your voice.

1. Go to **System Settings → Privacy & Security → Microphone**
2. Make sure `VozTypeDictation` is toggled **on**

If you don't see it listed, simply use the app once (hold Cmd + Option) and macOS will prompt you automatically.

---

## How to use it

1. Open any app — a browser, a text editor, a chat window, an email
2. Click into a text field so the cursor is active
3. Hold **Cmd + Option** — a small pill appears at the top of your screen
4. Speak clearly
5. The mic icon turns green when your voice is detected
6. Release **Cmd + Option** — a spinner appears briefly while your speech is processed
7. Your words are typed at the cursor

---

## Input device (headsets)

VozType records from whichever microphone is selected as your **System Input** in macOS.

To control which mic is used:

1. Go to **System Settings → Sound → Input**
2. Select the microphone you want VozType to use (e.g. "Built-in Microphone" or your headset)

If you use a Bluetooth headset (like Jabra), make sure it is set as the input device here, or switch to the built-in mic if you're having trouble.

---

## Quitting the app

VozType lives in the menu bar (top-right of your screen) — there is no Dock icon by design. To quit:

1. Click the microphone icon in the menu bar
2. Click **Quit VozType**

---

## Troubleshooting

**The pill doesn't appear when I press Cmd + Option**
- Make sure Accessibility permission is granted (Step 6)
- Make sure you clicked into a text field first — VozType only activates when a text area is focused

**The mic icon stays gray / no green**
- Check Microphone permission in System Settings → Privacy & Security → Microphone
- Check that the correct input device is selected in System Settings → Sound → Input

**Text doesn't appear after speaking**
- Try speaking a bit louder and waiting until you see the green mic icon before releasing the hotkey
- Make sure Accessibility permission is granted so text can be inserted

**The app crashes or won't open**
- Make sure you're on macOS 14 (Sonoma) or later
- Make sure you ran the `codesign` command in Step 4
