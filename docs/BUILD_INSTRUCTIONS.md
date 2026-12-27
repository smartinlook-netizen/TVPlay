# Build and install

## What you need on Windows
1. **Godot 4.7.1** (standard, not .NET) from godotengine.org.
2. In Godot: *Editor → Manage Export Templates → Download and Install* (4.7.1).
3. **JDK 17 or newer** (Eclipse Temurin is fine).
4. **Android SDK** (installing Android Studio is the easiest way). In *SDK Manager* make sure
   *Platform-Tools*, *Build-Tools* and an *SDK Platform* are installed.
5. **Git for Windows** (provides Git Bash). The build script also needs `unzip`, which Git Bash includes.

## Run on the PC
Open the project folder in Godot and press F5. Keyboard: arrows/WASD move, Enter/Space jump,
X spin, Esc pause. A gamepad works too.

## Build the APK
In Git Bash, from the project folder (adjust the two paths):

```bash
export GODOT="/c/Tools/Godot/Godot_v4.7.1-stable_win64_console.exe"
export ANDROID_HOME="$LOCALAPPDATA/Android/Sdk"
./tools/build_android.sh
```

The result is `build/android/TVPLAY-WILD-RUN-0.1.apk`. The first build downloads Gradle and takes
several minutes.

The script installs Godot's Android build template and adds the TV banner, the leanback features and
the remote-control key fix from `android_custom/`. **Exporting from the editor's Export button without
running the script first leaves those out.**

### Signing key
The first build creates `~/.tvplay/tvplay.keystore`. **Back it up.** Android only installs an update
over an existing app if both are signed with the same key. With a different key you must uninstall
first, which erases the save.

## Install on a Thomson Android TV
1. On the TV: *Settings → Device Preferences → About* (on some models *Settings → System → About*),
   select **Build** seven times to enable Developer options.
2. In *Developer options* turn on **USB debugging** (and **Network debugging** if listed).
3. Note the TV's IP address (*Settings → Network*). PC and TV must be on the same network.
4. On the PC:

```bash
"$ANDROID_HOME/platform-tools/adb" connect 192.168.1.50:5555
```

```bash
"$ANDROID_HOME/platform-tools/adb" install -r build/android/TVPLAY-WILD-RUN-0.1.apk
```

Accept the debugging prompt on the TV the first time.

**Without a PC connection:** copy the APK to a USB stick, open it with a file manager on the TV and
allow installs from that app.

## First run on the TV — please check
1. *Settings → Input test*: press every remote button and every gamepad button and note anything
   that does not show up. Remotes differ between models.
2. *Settings → Show FPS*: play a level on each graphics profile and note the frame rate.
3. Play for 30 minutes to see whether the TV slows down as it warms up.

If something crashes, this captures the log:

```bash
"$ANDROID_HOME/platform-tools/adb" logcat -s godot:V AndroidRuntime:E
```
