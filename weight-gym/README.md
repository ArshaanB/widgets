# Weight and gym

A full-page iPhone widget. The top half shows your current weight with its trend over the last 90 days. The bottom half shows a barbell with one plate for each gym visit this month, colored by week.

The line above the barbell changes every 4 hours: your week streak, the visits left this week, and your average visits a week.

## Put it on your iPhone

1. Update the iPhone to iOS 27. Older versions only offer the smaller, large size.
2. Install a build of Fitness Tracker that includes the widget, and open it once so it can share your data.
3. Go to an empty Home Screen page, touch and hold it, then tap **Edit** and **Add Widget**.
4. Search for **Fitness Tracker**, swipe to the full-page size and tap **Add Widget**.

The widget has nothing to tap or fill in. Log weights and workouts in Fitness Tracker as usual, and it updates by itself. Tapping it opens the app.

## Add it to Fitness Tracker

The app side is described in [fitness-tracker-instructions.md](fitness-tracker-instructions.md). Once that works with its placeholder, replace the placeholder with this package. In `App/project.yml`:

```yaml
packages:
  Widgets:
    url: https://github.com/ArshaanB/widgets
    revision: <commit on main>
```

Add `package: Widgets`, `product: WeightGymWidget` to the `FitnessTrackerWidgets` target's dependencies, and use the widget from the package:

```swift
import SwiftUI
import WeightGymWidget
import WidgetKit

@main
struct FitnessTrackerWidgets: WidgetBundle {
    var body: some Widget {
        WeightGymWidget()
    }
}
```

The full-page size only exists when the app is built with Xcode 27. An older Xcode builds just the large size.

## Work on it

Every push runs the tests and saves pictures of the widget under **Actions**. All sample numbers are made up.
