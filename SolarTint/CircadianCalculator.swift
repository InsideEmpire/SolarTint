import Foundation

class CircadianCalculator {
    struct CircadianData: Identifiable {
        var id = UUID()
        var hour: Double
        var temperature: Double
    }

    // Main entry point: Input time and coordinates, outputs a rhythm value from 0.0 (sleepiest/extremely warm light) to 1.0 (most awake/cool white light)
    static func circadianAlgorithm(date: Date, latitude: Double, longitude: Double) -> Double {
        // 1. Calculate the physical solar elevation angle (-90 to 90 degrees) based on astronomical formulas
        let elevation = calculateSolarElevation(date: date, latitude: latitude, longitude: longitude)
        
        // 2. Convert the physical angle into a human-perceivable "flat-top steep-slope" rhythm curve
        return mapElevationToCircadian(elevation: elevation)
    }
    
    // --- Internal Core Calculation Engine ---
    
    // Step 1: Astronomical Calculator
    private static func calculateSolarElevation(date: Date, latitude: Double, longitude: Double) -> Double {
        let calendar = Calendar.current
        let dayOfYear = Double(calendar.ordinality(of: .day, in: .year, for: date) ?? 1)
        
        // Get the decimal representation of the current hour (e.g., 14:30 becomes 14.5)
        let hour = Double(calendar.component(.hour, from: date))
        let minute = Double(calendar.component(.minute, from: date))
        let timeInHours = hour + (minute / 60.0)
        
        // 1. Declination - accounts for seasonal changes throughout the year
        let b = (360.0 / 365.0) * (dayOfYear + 10.0) * .pi / 180.0
        let declination = -23.44 * cos(b) * .pi / 180.0
        
        // 2. Hour Angle - accounts for the Earth's rotation
        let hourAngle = (timeInHours - 12.0) * 15.0 * .pi / 180.0
        
        // 3. Core Elevation Formula
        let latRad = latitude * .pi / 180.0
        let elevationRad = asin(sin(latRad) * sin(declination) + cos(latRad) * cos(declination) * cos(hourAngle))
        
        // Return in degrees
        return elevationRad * 180.0 / .pi
    }
    
    // Step 2: UI/UX Mapper
    private static func mapElevationToCircadian(elevation: Double) -> Double {
        let dayBoundary: Double = 10.0  // Start height of the daytime plateau (sun above 10 degrees is considered full daytime)
        let nightBottom: Double = -50.0 // The lowest limit of the nighttime U-shaped valley (determines the depth of the valley floor)
        
        if elevation >= dayBoundary {
            // 1. Daytime plateau: output 1.0 directly, drawing a perfect cool-toned horizontal line
            return 1.0
        } else {
            // 2. Nighttime U-shaped valley: no plateau, smooth descent straight to the minimum point and back up
            
            // Clamp the lowest point to prevent the curve from bouncing back in extremely high-latitude winter nights when the sun drops too low
            let clampedElevation = max(elevation, nightBottom)
            
            // Proportionally map the solar elevation from [nightBottom, dayBoundary] to mathematical [0, π] radians
            let phase = ((clampedElevation - nightBottom) / (dayBoundary - nightBottom)) * .pi
            
            // Core magic: Utilize the natural smoothness of the cosine wave (cos)
            // When the sun is at 10 degrees (phase = π): cos(π) = -1, the result is 1.0. The slope is 0, seamlessly connecting to the daytime flat top above.
            // When the sun is at -50 degrees (phase = 0): cos(0) = 1, the result is 0.0. The slope is 0, forming an extremely smooth and deep valley floor.
            return (1.0 - cos(phase)) / 2.0
        }
    }
}
