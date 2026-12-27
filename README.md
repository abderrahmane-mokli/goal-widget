# Goal Widget

A distraction-free Android home screen widget for your yearly goals and today's tasks. Check off tasks directly on the launcher. The Flutter companion app edits goals, tasks and categories.

Add multiple yearly goals, then choose a goal when creating a task. Tasks can run once, daily, or at a selected day interval. Each occurrence has its own completion state. Edit or delete recurring tasks in the app, including those listed under **Other tasks** when they are not due today.

[![📥 One-Click Download APK](https://img.shields.io/badge/📥_One--Click_Download_APK-08776E?style=for-the-badge)](https://github.com/abderrahmane-mokli/goal-widget/releases/latest/download/GoalWidget-App-latest.apk)

[Download GoalWidget-App-latest.apk](https://github.com/abderrahmane-mokli/goal-widget/releases/latest/download/GoalWidget-App-latest.apk)

## Install on Android

1. Download the APK from the link above and open it.
2. If Android asks, allow the browser or file manager to install unknown apps, then install.
3. Open Goal Widget, set your yearly goal and add today's tasks.
4. Tap **Pin Widget to Home Screen**. If your launcher does not support pinning, touch and hold an empty area of the home screen, choose **Widgets**, then drag **Goal Widget** onto the screen.
5. Tap a task row to toggle it. Use **+ Add** to open the quick-add sheet.

The goal widget can be resized and its task list scrolls. A second **Perfect Days** widget shows the cumulative number of days when every due task was completed, the current streak, best streak, and recent status. Both widgets refresh when tasks change. Data stays on the device.

## Templates and rooms

Use **Share template** to create a compressed `goalwidget://template` link containing goal titles, optional reasons, progress targets, categories, and recurring task definitions. **Import link** previews the bundle and lets you merge it or replace the active setup. Imported task completions start unchecked. The bundle contains no account IDs or completion history.

The first launch includes a short interactive tour. Reopen it from **Settings & feature guide** to review goals, tasks, both widgets, templates, rooms, and reminders. The optional daily notification only fires when due tasks remain; Android notification permission is required.

Rooms work offline as shareable progress snapshots. Create a room, share its snapshot link, and import friends' latest snapshots to compare goal progress and streaks. Snapshot updates are manual; live multi-device sync and private server-managed invite codes require a backend and are not included.

## Development

Install Flutter stable and the Android SDK with JDK 17, then run

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

The native widget reads the same JSON string as Flutter from Android's `FlutterSharedPreferences` file under `flutter.goal_data`. A method channel refreshes the widget and requests launcher pinning. Flutter reloads preferences when the app resumes.

## Releases

Every push to `main`, or a manual **Build and publish APK** workflow run, builds a release APK and updates the `latest` GitHub Release. The workflow requires repository Actions write permission for contents. The APK uses Android debug signing as requested. CI may generate a different debug key on each runner, so Android may require uninstalling an older build before installing a newer one. Uninstalling removes local data. For production distribution, configure a stable private release signing key and protect it with GitHub Actions secrets.

