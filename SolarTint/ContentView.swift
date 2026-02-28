import SwiftUI
import Charts

// --- Data structure remains unchanged ---
struct SolarTemperaturePoint: Identifiable {
    var id = UUID()
    var hour: Double
    var temperature: Double
}

struct ContentView: View {
    @StateObject private var locationManager = LocationManager()
    @State private var timeOffset: Double = 12.0
    @State private var isAutoMode: Bool = true
    @State private var currentTime = Date()
    let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()
    
    // Window dimension constants
    let windowWidth: CGFloat = 320
    let windowHeight: CGFloat = 350
    
    var safeSimulatedTime: Double {
        let normalizedTime = timeOffset.truncatingRemainder(dividingBy: 24.0)
        return (timeOffset >= 24.0) ? 0.0 : normalizedTime
    }
    
    var currentRhythm: Double {
        let dateToUse: Date
        if isAutoMode {
            dateToUse = currentTime
        } else {
            let hour = Int(safeSimulatedTime)
            let minute = Int((safeSimulatedTime - Double(hour)) * 60)
            dateToUse = Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
        }
        return CircadianCalculator.circadianAlgorithm(date: dateToUse, latitude: locationManager.latitude, longitude: locationManager.longitude)
    }
    
    var currentTemperature: Double {
        return 3000.0 + (3500.0 * currentRhythm)
    }
    
    var themeAccentColor: Color {
        let orange   = (r: 1.00, g: 0.60, b: 0.15)
        let coral    = (r: 1.00, g: 0.50, b: 0.50)
        let lilac    = (r: 0.70, g: 0.55, b: 0.90)
        let deepBlue = (r: 0.35, g: 0.30, b: 0.85)
        
        let r, g, b: Double
        if currentRhythm > 0.66 {
            let t = (currentRhythm - 0.66) / 0.34
            r = coral.r + (orange.r - coral.r) * t
            g = coral.g + (orange.g - coral.g) * t
            b = coral.b + (orange.b - coral.b) * t
        } else if currentRhythm > 0.33 {
            let t = (currentRhythm - 0.33) / 0.33
            r = lilac.r + (coral.r - lilac.r) * t
            g = lilac.g + (coral.g - lilac.g) * t
            b = lilac.b + (coral.b - lilac.b) * t
        } else {
            let t = currentRhythm / 0.33
            r = deepBlue.r + (lilac.r - deepBlue.r) * t
            g = deepBlue.g + (lilac.g - deepBlue.g) * t
            b = deepBlue.b + (lilac.b - deepBlue.b) * t
        }
        return Color(red: r, green: g, blue: b)
    }

    var dailyTemperatureData: [SolarTemperaturePoint] {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        return (-1...25).map { h in
            let hour = Double(h)
            let date = startOfDay.addingTimeInterval(hour * 3600)
            let rhythm = CircadianCalculator.circadianAlgorithm(date: date, latitude: locationManager.latitude, longitude: locationManager.longitude)
            let temp = 3000.0 + (3500.0 * rhythm)
            return SolarTemperaturePoint(hour: hour, temperature: temp)
        }
    }
    
    var body: some View {
        VStack(spacing: 16) {
            // 1. Top Header
            HStack {
                VStack(alignment: .leading) {
                    Text("SolarTint").font(.headline)
                    Text(isAutoMode ? "Auto Sync Active" : "Demo Mode")
                        .font(.caption).foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: currentTemperature > 5000 ? "sun.max.fill" : "moon.stars.fill")
                    .foregroundColor(themeAccentColor)
                    .imageScale(.large)
            }
            
            // 2. Chart Section
            VStack(spacing: 4) {
                Chart {
                    ForEach(dailyTemperatureData) { point in
                        AreaMark(
                            x: .value("Time", point.hour),
                            y: .value("Temperature", point.temperature)
                        )
                        .interpolationMethod(.monotone)
                        .foregroundStyle(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    themeAccentColor.opacity(0.6),
                                    themeAccentColor.opacity(0.05)
                                ]),
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    }
                    
                    ForEach(dailyTemperatureData) { point in
                        LineMark(
                            x: .value("Time", point.hour),
                            y: .value("Temperature", point.temperature)
                        )
                        .interpolationMethod(.monotone)
                        .foregroundStyle(themeAccentColor)
                        .lineStyle(StrokeStyle(lineWidth: 2))
                    }
                    
                    let displayTime = isAutoMode ? (Double(Calendar.current.component(.hour, from: currentTime)) + Double(Calendar.current.component(.minute, from: currentTime))/60.0) : timeOffset
                    let cappedDisplayTime = max(0, min(24, displayTime))
                    
                    // Timeline indicator
                    RuleMark(x: .value("Current Time", cappedDisplayTime))
                        .foregroundStyle(.white.opacity(0.3))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    
                    // Current status point
                    PointMark(
                        x: .value("Current Time", cappedDisplayTime),
                        y: .value("Current Temperature", currentTemperature)
                    )
                    .foregroundStyle(.white)
                    .symbolSize(80)
                }
                .chartXScale(domain: 0...24)
                .chartYScale(domain: 2800...6700)
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .frame(height: 100)
                .padding(.horizontal, 4)
                .background(themeAccentColor.opacity(0.08))
                .cornerRadius(12)
                
                HStack {
                    Text("00:00").font(.system(size: 10, weight: .light))
                    Spacer()
                    Text("12:00").font(.system(size: 10, weight: .bold)).foregroundColor(themeAccentColor)
                    Spacer()
                    Text("24:00").font(.system(size: 10, weight: .light))
                }
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)
            }
            
            // 3. Status Text
            Text("Color Temp: \(Int(currentTemperature))K | Rhythm: \(Int(currentRhythm * 100))%")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // 4. Control Panel
            VStack(spacing: 10) {
                Toggle("Enable Auto Rhythm", isOn: $isAutoMode)
                    .toggleStyle(.switch)
                    .tint(themeAccentColor)
                
                // Maintain layout stability with fixed height container
                VStack {
                    if !isAutoMode {
                        Slider(value: $timeOffset, in: 0...24)
                            .tint(themeAccentColor)
                        Text("Simulated Time: \(String(format: "%02d:%02d", Int(safeSimulatedTime), Int((safeSimulatedTime - Double(Int(safeSimulatedTime))) * 60)))")
                            .font(.caption2).foregroundColor(.secondary)
                    } else {
                        // Spacer to prevent UI jump when switching modes
                        Spacer().frame(height: 38)
                    }
                }
                .frame(height: 50)
            }
            
            // Divider and Quit Button removed for a cleaner look
        }
        .padding()
        // Fixed window dimensions
        .frame(width: windowWidth, height: windowHeight)
        .contentShape(Rectangle())
        .background(Material.ultraThin)
        .background(themeAccentColor.opacity(0.18)) // Immersive backlight effect
        .onReceive(timer) { input in
            currentTime = input
            if isAutoMode { DisplayController.shared.setScreenTemperature(to: currentTemperature) }
        }
        .onChange(of: timeOffset) {
            if !isAutoMode { DisplayController.shared.setScreenTemperature(to: currentTemperature) }
        }
        .onChange(of: isAutoMode) {
            DisplayController.shared.setScreenTemperature(to: currentTemperature)
        }
        .onAppear {
            DisplayController.shared.setScreenTemperature(to: currentTemperature)
        }
    }
}
