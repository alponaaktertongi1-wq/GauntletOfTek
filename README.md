# Gauntlet of Ten — Stage 1 (Movement & Character)

Original 3D survival-challenge game for Android, built with Godot 4.3 (Mobile renderer).
Stage 1 contains: procedurally modelled human contestant, joystick, run toggle, jump,
drag-to-look camera, sandbox arena. Stages 2-7 (the challenges) come next.

## Controls
- Left thumb: virtual joystick (appears where you touch on the left side)
- Right side drag: rotate camera
- RUN button: toggles run
- JUMP button: jump (coyote time + input buffering)
- Desktop testing: WASD, Space, Shift, right-mouse-drag

## Get it onto your Android phone (no PC needed)
Option A - cloud build (recommended):
1. Create a free GitHub account, make a new repository, upload all files in this zip
   (the web page lets you drag-and-drop; keep the `.github` folder).
2. Open the repo's "Actions" tab -> "Build Android APK" -> "Run workflow".
3. When finished, open the run, download the artifact, unzip it, tap the .apk to install
   (allow "install unknown apps" for your browser/file manager).

Option B - Godot's Android editor: install the Godot 4.3 editor for Android, open this
project folder, press Play.

## Tests
    godot --headless --path . -s tests/stage1_test.gd
