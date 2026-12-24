import SwiftUI

/// Padding and stack spacing on a 4-point grid.
public enum Spacing {
    /// Between a value and its unit.
    public static let xxSmall: CGFloat = 2
    /// Between lines of one item.
    public static let xSmall: CGFloat = 4
    /// Between controls in a row.
    public static let small: CGFloat = 8
    /// Inside rows and cards.
    public static let medium: CGFloat = 12
    /// Screen margins and between cards.
    public static let large: CGFloat = 16
    /// Inside a panel, and between a ring and the text beside it.
    public static let xLarge: CGFloat = 20
}

/// Corner radii, always drawn continuous.
public enum Radius {
    /// Inputs and chips.
    public static let small: CGFloat = 8
    /// Rows and buttons.
    public static let medium: CGFloat = 12
    /// Cards and sheets.
    public static let large: CGFloat = 24
}

/// Weights are shown with at most two decimals, enough for 2.5 lb or 1.25 kg plates.
public enum WeightText {
    private static let maximumDecimals = 2
    /// The format for any weight on screen or in a field.
    public static let format = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0...maximumDecimals))
}

/// Fixed sizes that aren't spacing.
public enum Size {
    /// Apple's minimum hit target; every tappable control is at least this big.
    public static let minimumTapTarget: CGFloat = 44
    /// Width of a reps or weight field, enough for "1000" or "999.5" at large type.
    public static let valueField: CGFloat = 70
    /// Stroke of a ``ProgressRing`` and of the border around a chosen option.
    public static let ringStroke: CGFloat = 4
    /// Thickness of a ``WeekRing``'s segments, before Dynamic Type scaling.
    public static let weekRingStroke: CGFloat = 13
    /// The outline of a ``WeekRing`` segment whose workout is due.
    static let weekRingOutline: CGFloat = 2.5
    /// The space between two segments of a ``WeekRing``.
    static let weekRingGap: CGFloat = 4
    /// Room for the letters around a ``WeekRing``, before Dynamic Type scaling.
    static let weekRingInitial: CGFloat = 14
    /// The line of a ``TrendChart``.
    static let trendStroke: CGFloat = 3
    /// Thickness of a bar that compares amounts or shows how much is done.
    public static let bar: CGFloat = 8
    /// A day marker in a week row, before Dynamic Type scaling.
    public static let dayMarker: CGFloat = 28
    /// A day marker on a Lock Screen widget, where space is tight.
    public static let compactDayMarker: CGFloat = 12
    /// The day number and weekday beside a past workout, before Dynamic Type scaling.
    public static let dateTile: CGFloat = 40
    /// The weekday beside a routine in My Week, before Dynamic Type scaling.
    public static let weekdayColumn: CGFloat = 48
    /// The countdown beside the Dynamic Island's camera, wide enough for "0:00".
    public static let compactTimer: CGFloat = 44
    /// The week ring on the summary screen, before Dynamic Type scaling.
    public static let summaryRing: CGFloat = 152
    /// The widest the week ring grows at large text sizes, to stay inside a card on small iPhones.
    public static let largestRing: CGFloat = 240
    /// The week ring on the welcome screen.
    public static let welcomeRing: CGFloat = 96
    /// The plot area of an exercise's progress chart, tall enough to read a trend at a glance.
    public static let progressChart: CGFloat = 240
}

/// Type styles. Numbers use SF Pro Rounded with fixed-width digits, so values don't jitter
/// as they change and read as Arlis's own.
extension Font {
    /// A logged weight or rep count.
    public static let setValue = Font.system(.title3, design: .rounded, weight: .semibold).monospacedDigit()
    /// Small numbers such as last session's values.
    public static let setHint = Font.system(.footnote, design: .rounded).monospacedDigit()
    /// The name of today's workout.
    public static let panelTitle = Font.title.bold()
    /// The figure a finished workout is summed up by.
    public static let recapValue = Font.system(.largeTitle, design: .rounded, weight: .heavy).monospacedDigit()
    /// A headline number such as the streak.
    public static let statValue = Font.system(.title, design: .rounded, weight: .bold).monospacedDigit()
    /// The day of the month beside a past workout.
    public static let dateValue = Font.system(.title2, design: .rounded, weight: .bold).monospacedDigit()
    /// The rest timer countdown.
    public static let timer = Font.system(.largeTitle, design: .rounded, weight: .bold).monospacedDigit()
}

/// Animations. Springs so motion can be interrupted mid-flight, as Apple's own UI does.
public enum Motion {
    /// State changes the person caused, such as checking off a set.
    public static let snappy = Animation.snappy
    /// Larger layout changes, such as a set appearing.
    public static let smooth = Animation.smooth
}
