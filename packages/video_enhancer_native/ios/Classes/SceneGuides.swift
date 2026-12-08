import Foundation

/// How many short frames are added to reach one long exposure (the phone cannot hold a long shutter).
struct StackPlan {
    var maxTotalSeconds: Double
    var maxFrames: Int
    var minFrames: Int
    var blend = "sum"             // "sum": frames add up to one long exposure; "lighten": keep the brightest pixels (star trails)
}

/// Everything the camera can be told in one go. The built-in scenes (from scene_guides.json) and
/// answers from an advisor (rules or an AI model) both end up here; values are clamped to the device.
struct SceneSettings {
    var shutter: Double?          // seconds; nil = automatic exposure
    var iso: Float?               // nil = keep the picture as bright as automatic exposure
    var isoExtreme: String?       // "min" or "max": the device's lowest / highest ISO
    var bias: Float = 0           // exposure compensation in stops
    var kelvin: Double?           // lock white balance at this colour temperature
    var lockWhiteBalance = false  // lock at the current colour
    var focusInfinity = false
    var zoom: Double?             // 1 = main camera
    var fps: Int32?               // video only
    var reference: ExposureReference?  // solves whichever of shutter / ISO is left out
    var stack: StackPlan?         // photo: add several frames instead of one long exposure
}

struct SceneSource {
    var title: String
    var url: String
    var quote: String
}

struct SceneGuide {
    var enabled: Bool
    var sources: [SceneSource]
    var appChoices: [String]
    var why: [String: String]     // short reason in "en" / "th"
    fileprivate var common: [String: Any]
    fileprivate var photo: [String: Any]
    fileprivate var video: [String: Any]

    func settings(video isVideo: Bool) -> SceneSettings {
        var merged = common
        for (key, value) in isVideo ? video : photo { merged[key] = value }
        return SceneGuides.settings(from: merged)
    }
}

/// Scene presets read from `scene_guides.json`: numbers live in data, each with its source.
enum SceneGuides {
    static func parse(_ data: Data) -> [String: SceneGuide] {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let scenes = root["scenes"] as? [String: Any] else { return [:] }
        var guides: [String: SceneGuide] = [:]
        for (name, value) in scenes {
            guard let entry = value as? [String: Any] else { continue }
            let sources = (entry["sources"] as? [[String: Any]] ?? []).compactMap { item -> SceneSource? in
                guard let title = item["title"] as? String, let url = item["url"] as? String,
                      let quote = item["quote"] as? String else { return nil }
                return SceneSource(title: title, url: url, quote: quote)
            }
            guides[name] = SceneGuide(
                enabled: entry["enabled"] as? Bool ?? false,
                sources: sources,
                appChoices: entry["appChoices"] as? [String] ?? [],
                why: entry["why"] as? [String: String] ?? [:],
                common: entry["common"] as? [String: Any] ?? [:],
                photo: entry["photo"] as? [String: Any] ?? [:],
                video: entry["video"] as? [String: Any] ?? [:])
        }
        return guides
    }

    static func settings(from dictionary: [String: Any]) -> SceneSettings {
        func number(_ key: String) -> Double? { (dictionary[key] as? NSNumber)?.doubleValue }
        var settings = SceneSettings()
        settings.shutter = number("shutter")
        if let text = dictionary["iso"] as? String {
            settings.isoExtreme = text
        } else {
            settings.iso = number("iso").map { Float($0) }
        }
        settings.bias = Float(number("bias") ?? 0)
        settings.kelvin = number("kelvin")
        settings.lockWhiteBalance = dictionary["lockWhiteBalance"] as? Bool ?? false
        settings.focusInfinity = (dictionary["focus"] as? String) == "infinity"
        settings.zoom = number("zoom")
        settings.fps = number("fps").map { Int32($0) }
        if let reference = dictionary["reference"] as? [String: Any],
           let aperture = (reference["aperture"] as? NSNumber)?.doubleValue,
           let seconds = (reference["seconds"] as? NSNumber)?.doubleValue,
           let iso = (reference["iso"] as? NSNumber)?.doubleValue {
            settings.reference = ExposureReference(aperture: aperture, seconds: seconds, iso: iso)
        }
        if let stack = dictionary["stack"] as? [String: Any],
           let total = (stack["maxTotalSeconds"] as? NSNumber)?.doubleValue,
           let maxFrames = (stack["maxFrames"] as? NSNumber)?.intValue {
            settings.stack = StackPlan(maxTotalSeconds: total, maxFrames: maxFrames,
                                       minFrames: (stack["minFrames"] as? NSNumber)?.intValue ?? 1,
                                       blend: stack["blend"] as? String ?? "sum")
        }
        return settings
    }
}
