import CoreGraphics
import Foundation

class DisplayController {
    // Create a singleton for easy global access
    static let shared = DisplayController()
    
    // Core color tuning method: input color temperature (e.g., 6500 is normal, 3500 is extremely warm)
    func setScreenTemperature(to temperature: Double) {
        // Limit color temperature range between 3000K (extremely warm) and 6500K (normal white light)
        let safeTemp = max(3000, min(6500, temperature))
        
        // Calculate warmth strength (0.0 to 1.0)
        let warmthStrength = 1.0 - ((safeTemp - 3000) / (6500 - 3000))
        
        // Core mathematical conversion: keep red constant, proportionally reduce green, and significantly reduce blue
        let redWeight: Float = 1.0
        let greenWeight: Float = Float(1.0 - (0.15 * warmthStrength))
        let blueWeight: Float = Float(1.0 - (0.40 * warmthStrength))
        
        // Prepare Gamma lookup table arrays for the graphics card
        var redTable = [CGGammaValue](repeating: 0, count: 256)
        var greenTable = [CGGammaValue](repeating: 0, count: 256)
        var blueTable = [CGGammaValue](repeating: 0, count: 256)
        
        // Fill the Gamma tables
        for i in 0..<256 {
            let val = CGGammaValue(i) / 255.0
            redTable[i] = val * CGGammaValue(redWeight)
            greenTable[i] = val * CGGammaValue(greenWeight)
            blueTable[i] = val * CGGammaValue(blueWeight)
        }
        
        // Call the underlying macOS CoreGraphics API to forcibly override screen colors
        CGSetDisplayTransferByTable(CGMainDisplayID(), 256, &redTable, &greenTable, &blueTable)
    }
    
    // Panic button: reset screen colors
    func reset() {
        CGDisplayRestoreColorSyncSettings()
    }
}
