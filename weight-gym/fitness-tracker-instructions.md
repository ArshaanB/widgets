# Fitness Tracker: share weight and gym data with a Home Screen widget

These are instructions for the Claude working on [ArshaanB/fitness-tracker](https://github.com/ArshaanB/fitness-tracker).

## Goal

Arshaan is getting a full-page iPhone widget that shows current body weight on the top half and gym visits on the bottom half. The widget's look is being designed separately and will live in [ArshaanB/widgets](https://github.com/ArshaanB/widgets). Your part is the app side: publish the data the widget needs, and add a widget extension that proves the data arrives.

This assumes the widget ships inside the Fitness Tracker app as a native WidgetKit extension.

## What to build

### 1. App Group

Add the App Group `group.com.arshaanbhimani.fitnesstracker` to the app target and to the new extension target. `App/project.yml` is the source of truth, so set the entitlements there and regenerate the project. Keep the existing time-sensitive notifications entitlement.

### 2. Snapshot file

Write one JSON file, `widget-snapshot.json`, to the root of the App Group container. Leave `fitness.sqlite` where it is. The widget must not open the database.

```json
{
  "version": 1,
  "generatedAt": "2026-01-15T18:30:00Z",
  "unit": "lbs",
  "weeklyGoal": 3,
  "bodyWeights": [
    { "measuredAt": "2026-01-14T07:10:00Z", "pounds": 150.5 }
  ],
  "workoutDates": ["2026-01-12T17:00:00Z"]
}
```

(The values above are made up.)

- `unit`: the display setting, `lbs` or `kg`. Weights are always sent in pounds, as they are stored.
- `bodyWeights`: ascending by date, the last 180 days. If there are none in that window, send the most recent one.
- `workoutDates`: `startedAt` of every finished workout, ascending. Leave out a workout in progress. Send the full history, because the widget works out weeks and streaks itself and must stay right when a new week starts while the app is closed.
- Dates are ISO 8601 in UTC, without fractional seconds.
- With no data, still write the file, with empty lists.

Put the snapshot type and the code that builds it in `FitnessKit`, with tests. Write the file atomically, off the main thread. Two writes in quick succession must not leave the older one on disk. A failed write must never break logging in the app.

### 3. When to write it

Write the snapshot, then call `WidgetCenter.shared.reloadTimelines(ofKind: "WeightGymWidget")`:

- after `AppModel.reload()` succeeds. This covers launch, finishing, editing or deleting a workout, CSV import and restore.
- after `logBodyWeight`, `deleteBodyWeight`, `setWeeklyGoal` and `setUnit`. These change data without always going through `reload()`.

Skip the reload call when nothing except `generatedAt` changed.

### 4. Widget extension

Add an app-extension target named `FitnessTrackerWidgets`, with bundle id `com.arshaanbhimani.fitnesstracker.widgets`, embedded in the app. Its version and build number must match the app's.

- Widget kind: `WeightGymWidget`.
- Family: `.systemExtraLargePortrait`, which is the full-page size. On iPhone it needs iOS 27 and the iOS 27 SDK, so check the installed Xcode first. The app still supports iOS 17, so guard it with `if #available(iOS 27.0, *)` and offer `.systemLarge` as well.
- For now, use a plain placeholder view: the latest weight in the chosen unit, this week's workout count and the weekly goal. Weeks start on Monday, as in `WeeklyStats`.
- Show a calm empty state when the file is missing or the lists are empty.
- Add a timeline entry at the next local midnight, so the week rolls over by itself.

Keep the placeholder in one file. The finished design will replace it.

## Out of scope

- The final design of the widget.
- Supabase sync. The widget doesn't need it.
- Moving or migrating the database.

## Privacy

Both repositories are public. Commit no real weights, dates or exports.

## Done when

- The repo's `/verify` skill passes.
- In a simulator, logging a weight and finishing a workout each change the snapshot file and the placeholder widget.
- On Arshaan's iPhone with iOS 27, the widget can be added at full-page size and shows the right numbers. A new App Group has to be registered with Apple through signing, so check this on a real device build.

## Report back

Give Arshaan a short summary to pass on: the pull request link, the App Group id, the snapshot filename, the widget kind and the extension's target name. Also list anything you did differently from this file.
