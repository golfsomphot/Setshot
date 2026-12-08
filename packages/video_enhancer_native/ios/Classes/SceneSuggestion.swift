import Foundation

/// Brightness summary of one preview frame (all values 0...1).
struct FrameLuma {
    var mean: Double
    var brightFraction: Double   // share of sampled pixels above 0.9
    var maximum: Double
}

/// Offline guess of which scene the user is pointing at, from the live frame and how steeply the
/// phone points up. Rules are deliberately conservative (a wrong suggestion costs a tap to dismiss);
/// the thresholds are tuned guesses, not published numbers, and should be tuned on a device.
enum SceneSuggestion {
    static let darkMean = 0.05
    static let upwardDegrees = 30.0

    /// Scene id ("nightSky", "moon") or nil.
    static func suggest(_ frame: FrameLuma, elevationDegrees: Double) -> String? {
        guard elevationDegrees >= upwardDegrees, frame.mean < 0.14 else { return nil }
        // A large bright disc on a dark sky: the moon.
        if frame.brightFraction >= 0.004, frame.brightFraction <= 0.12, frame.maximum > 0.9 { return "moon" }
        // Very dark, only a few pin-points of light: stars.
        if frame.mean < darkMean, frame.brightFraction < 0.004 { return "nightSky" }
        return nil
    }

    /// Camera elevation above the horizon from the gravity z component (device frame): 0 = level, 90 = pointing at the sky.
    static func elevationDegrees(gravityZ: Double) -> Double {
        asin(max(-1, min(1, gravityZ))) * 180 / .pi
    }
}
