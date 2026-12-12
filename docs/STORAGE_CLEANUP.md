# APK size and storage cleanup

## Measured results

The existing universal debug APK was 175792213 bytes (167.6 MiB). Compressed
archive contents included approximately 120 MiB of native code across ARM64,
ARM32 and x86_64, and 40 MiB of Flutter debug assets. Debug/hot-reload overhead
is not representative of a release build. No large local expense database exists.

C: free space measured 43.26 GiB before cleanup and 58.03 GiB afterward: an
observed increase of 14.77 GiB. Other system activity can affect free-space
measurements; directory logical sizes are not the same as allocated space.

The audit measured these logical sizes before cleanup:

| Location | Approximate size | Handling |
| --- | ---: | --- |
| Outflow build | 2.30 GiB | Removed generated output, including large debug APK |
| Outflow .dart_tool | 0.44 GiB | Removed regenerable project tooling cache |
| Outflow android/.gradle | 0.02 GiB | Removed project Gradle cache |
| Global Gradle | 7.76 GiB | Removed 3.82 GiB regenerable version 9.5 transforms; preserved downloads/wrapper |
| Emulator AVDs | 18.11 GiB | Removed only inactive Pixel 7 default_boot automatic snapshot (4.02 GiB logical) |
| Android SDK | 15.04 GiB | Preserved entirely; system images account for 10.53 GiB |
| User temporary files | 0.50 GiB | Preserved; unrelated to project cleanup |

The active Medium Phone emulator was retained. Pixel 7 userdata, installed apps,
accounts, virtual SD card and configuration were preserved; its next launch will
cold boot and recreate a Quick Boot cache. Only its automatic boot snapshot was
removed, not manually named snapshots. Gradle daemons were stopped before cache
cleanup. About 0.09 MiB of IDE-locked transform files remains; the IDE was not
terminated. Next builds regenerate transforms and project outputs and take longer.
Required NDK, Flutter, SDKs, system images, downloaded Gradle/Pub dependencies,
source, local/public configuration and any signing files were not deleted.

These totals do not establish that all space was consumed today or by Outflow.
No before-session disk inventory exists. The remaining SDK and emulator images
are development infrastructure and can consume tens of gigabytes. A physical
phone avoids the need for additional emulator images. Remove unused AVDs and SDK
images through Android Studio only after reviewing which devices/data you need.

## Compact build preparation

scripts/build_compact_apk.ps1 builds one architecture in optimized release mode,
with separate debug information. ARM64 is the default; ARM32/x86_64 are selectable.
Flutter already enables release R8 code/resource shrinking in the installed SDK.
No dependencies or toolchain versions were changed for this work.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build_compact_apk.ps1
```

See RELEASE_GUIDE.md for private release signing and Android OAuth fingerprints.
The current script fails safely before building because android/key.properties
is absent. No compact release APK or exact release size is claimed. The previous
large debug artifact was deliberately deleted. artifacts/symbols is ignored and
must be archived with each distributed release for crash diagnosis.

## Verification

PowerShell script syntax parsed successfully. Preflight executed and produced
'Private release signing is not configured ... No build was started.' Source,
configuration and migration existence checks passed after cleanup. No Dart code
changed, so the previous 85-test/clean-analysis results remain historical evidence;
tests/builds were not rerun merely to refill the caches just removed. Future
Flutter commands will regenerate .dart_tool (run flutter pub get when needed).
