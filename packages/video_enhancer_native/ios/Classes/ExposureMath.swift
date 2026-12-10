import Foundation

/// A trusted exposure written for another aperture (for example the moon at f/11, 1/100 s, ISO 100).
/// Light gathered scales with 1 / (f-number)², so it converts to the phone's lens by that ratio.
struct ExposureReference {
    var aperture: Double
    var seconds: Double
    var iso: Double

    /// Shutter (seconds) giving the same exposure at [iso] on a lens with f-number [lensAperture].
    func shutterSeconds(forISO iso: Double, lensAperture: Double) -> Double {
        seconds * pow(lensAperture / aperture, 2) * (self.iso / iso)
    }

    /// ISO giving the same exposure at [shutter] seconds on a lens with f-number [lensAperture].
    func isoValue(forShutter shutter: Double, lensAperture: Double) -> Double {
        iso * (seconds / shutter) * pow(lensAperture / aperture, 2)
    }
}
