import SwiftUI
import WidgetKit

/// Every widget Arlis offers.
@main
struct ArlisWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        StreakWidget()
        WeekWidget()
        RecordWidget()
        VolumeWidget()
        RestActivityWidget()
    }
}
