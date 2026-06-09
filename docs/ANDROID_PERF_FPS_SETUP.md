# Android perf — FPS on a scrollable screen

CI **`android-perf`** runs `scripts/perf/run_perf.py`, which drives vertical swipes for several seconds and reads frame timing. For meaningful FPS (a list or feed, not a static splash), open a **scrollable screen** before measurement.

## 1. App requirements

1. **Scrollable UI** — e.g. `FlatList` / `ScrollView` with enough content to scroll for `scroll_seconds` (default 6s in the workflow, configurable).
2. **Deep link (recommended)** — React Navigation (or similar) `linking` config with a URL that lands on that screen, e.g. `myapp://posts`.
3. **Android intent filter** — In `AndroidManifest.xml`, on `MainActivity`:

```xml
<intent-filter>
  <action android:name="android.intent.action.VIEW" />
  <category android:name="android.intent.category.DEFAULT" />
  <category android:name="android.intent.category.BROWSABLE" />
  <data android:scheme="myapp" android:host="posts" />
</intent-filter>
```

Use the same scheme/host as your JS linking config.

4. **API / env (if the list loads remotely)** — If the screen needs `API_BASE_URL` (e.g. `react-native-config`):
   - Add `.github/env.dev.ci` with committed-safe dev values (see this template).
   - `android-dev` runs `ensure_react_native_config_env.sh` so CI builds embed env vars.

## 2. CI configuration (`rn.yml`)

After applying the DevOps kit and bootstrap, set the perf deep link:

```bash
python3 .github/scripts/configure_android_perf_fps.py \
  --deep-link "myapp://posts" \
  --settle-seconds 12
```

- **`deep_link`** — passed to `run_perf.py` as `--deep-link` before FPS measurement.
- **`perf_settle_seconds`** — wait after the deep link so network + list layout can finish (default 12).

To measure on the launcher/home screen only (no dedicated list):

```bash
python3 .github/scripts/configure_android_perf_fps.py --clear
```

## 3. Local verification

With an emulator running and a dev APK installed:

```bash
python3 scripts/perf/run_perf.py \
  --package com.example.app.dev \
  --activity com.example.app.dev/com.example.MainActivity \
  --apk path/to/app-dev-release.apk \
  --deep-link "myapp://posts" \
  --perf-settle-seconds 12 \
  --out build/reports/perf
```

Check `build/reports/perf/perf-report.json` — `fps` should be > 0 on hardware GPU emulators; cloud `swiftshader` may skip FPS (see `analyze_perf.py` footnote).

## 4. Kit apply flow

When using **`.cursor/skills/rn-devops-apply-kit`**, the agent **must** ask how you want FPS measured and run `configure_android_perf_fps.py` (or `--clear`) before finishing Phase 8 handoff.
