import SwiftUI
import WidgetKit

/// Every widget SteadySet offers.
@main
struct SteadySetWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        StreakWidget()
        WeekWidget()
        RecordWidget()
        VolumeWidget()
        RestActivityWidget()
    }
}
