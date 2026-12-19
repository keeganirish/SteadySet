import Foundation

/// Saves finished workouts to the system health store, such as Apple Health, once the person
/// turns it on. The choice belongs to this device, since health access is granted per device.
public protocol HealthRecorder: Sendable {
    /// Whether finished workouts are saved.
    func isEnabled() async -> Bool

    /// Turns saving on or off and returns the result. Turning it on asks for permission first
    /// and stays off if the person declines or the device has no health store.
    func setEnabled(_ enabled: Bool) async -> Bool

    /// Saves `workout` when saving is on, replacing the copy saved before it was edited. A
    /// workout that is still in progress or deleted is skipped. The health store holds only a
    /// copy of a workout already stored, so a failed save is logged rather than reported.
    func record(_ workout: Workout) async

    /// Deletes the copy of `workout` saved earlier when saving is on, as when the person deletes
    /// the workout. A failed delete is logged, like a failed save.
    func remove(_ workout: Workout) async
}
