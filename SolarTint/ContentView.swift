import SwiftUI
import Charts // Must import the Charts framework

// Define a simple data structure for chart rendering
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
    
    // Computed property specifically for handling the Slider data loop (modulo)
    var safeSimulatedTime: Double {
        let normalizedTime = timeOffset.truncatingRemainder(dividingBy: 24.0)
        return (timeOffset >= 24.0) ? 0.0 : normalizedTime
    }
    
    // Core brain: Get rhythm value from 0.0 to 1.0 (using sanitized data)
    var currentRhythm: Double {
        let dateToUse: Date
        if isAutoMode {
            dateToUse = currentTime
        } else {
            let hour = Int(safeSimulatedTime)
            let minute = Int((safeSimulatedTime - Double(hour)) * 60)
            dateToUse = Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
        }
        // Assuming your calculation logic is called here
        return CircadianCalculator.circadianAlgorithm(date: dateToUse, latitude: locationManager.latitude, longitude: locationManager.longitude)
    }
    
    // Mapper: Maps rhythm from 0.0~1.0 to color temperature from 3000K~6500K
    var currentTemperature: Double {
        return 3000.0 + (3500.0 * currentRhythm)
    }
    
    // The original dailyGradient computed property is no longer needed for the background,
    // we will regenerate the fill data inside the chart.
    
    // Computed property: Generate 24-hour color temp data points for the curve
    var dailyTemperatureData: [SolarTemperaturePoint] {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        
        // To make the curve connect seamlessly and smoothly at both ends, we calculate data from -1 to 25 hours,
        // but only display 0 to 24 hours in the chart.
        return (-1...25).map { h in
            let hour = Double(h)
            // Handle cross-day time calculations to ensure the algorithm gets the correct date
            let date = startOfDay.addingTimeInterval(hour * 3600)
            
            // Calculate the rhythm value and color temperature for that specific time
            let rhythm = CircadianCalculator.circadianAlgorithm(date: date, latitude: locationManager.latitude, longitude: locationManager.longitude)
            let temp = 3000.0 + (3500.0 * rhythm)
            
            return SolarTemperaturePoint(hour: hour, temperature: temp)
        }
    }
    
    var body: some View {
        VStack(spacing: 16) {
            // 1. Top Title
            HStack {
                VStack(alignment: .leading) {
                    Text("SolarTint").font(.headline)
                    Text(isAutoMode ? "Auto Sync Active" : "Demo Mode")
                        .font(.caption).foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: currentTemperature > 5000 ? "sun.max.fill" : "moon.stars.fill")
                    .foregroundColor(currentTemperature > 5000 ? .orange : .indigo)
                    .imageScale(.large)
            }
            
            // --- Replaced the original ZStack and RoundedRectangle ---
            // Now this is a dynamic color temperature curve chart
            VStack(spacing: 4) {
                Chart {
                    // 1. Draw the gradient fill area below the curve
                    ForEach(dailyTemperatureData) { point in
                        AreaMark(
                            x: .value("Time", point.hour),
                            // Height represents the color temperature value
                            y: .value("Temperature", point.temperature)
                        )
                        // Set interpolation to monotone for an extremely smooth curve
                        .interpolationMethod(.monotone)
                        // Fill with a gradient color
                        .foregroundStyle(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    Color.orange.opacity(0.7),
                                    Color.orange.opacity(0.1)
                                ]),
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    }
                    
                    // 2. Draw the color temperature curve itself (optional, makes the edge clearer)
                    ForEach(dailyTemperatureData) { point in
                        LineMark(
                            x: .value("Time", point.hour),
                            y: .value("Temperature", point.temperature)
                        )
                        .interpolationMethod(.monotone)
                        .foregroundStyle(Color.orange)
                        .lineStyle(StrokeStyle(lineWidth: 2))
                    }
                    
                    // 3. Draw the vertical indicator line and point for the current time
                    let displayTime = isAutoMode ? (Double(Calendar.current.component(.hour, from: currentTime)) + Double(Calendar.current.component(.minute, from: currentTime))/60.0) : timeOffset
                    
                    // Ensure the indicator time is clamped between 0~24
                    let cappedDisplayTime = max(0, min(24, displayTime))
                    
                    // Vertical indicator line
                    RuleMark(x: .value("Current Time", cappedDisplayTime))
                        .foregroundStyle(Color.red)
                        .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 3]))
                    
                    // Indicator point (position on the curve)
                    PointMark(
                        x: .value("Current Time", cappedDisplayTime),
                        y: .value("Current Temperature", currentTemperature)
                    )
                    .foregroundStyle(Color.red)
                    .symbolSize(100)
                }
                // Set X-axis domain to 0 to 24 hours
                .chartXScale(domain: 0...24)
                // Set Y-axis domain slightly wider than the color temp range for better visual effect
                .chartYScale(domain: 2800...6700)
                // Hide default axes and grid lines to keep the UI clean
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .frame(height: 100) // Set chart height
                .padding(.horizontal, 4)
                .background(Color.secondary.opacity(0.05))
                .cornerRadius(12)
                
                // Bottom time scale labels
                HStack {
                    Text("00:00").font(.system(size: 10, weight: .light))
                    Spacer()
                    Text("06:00").font(.system(size: 10, weight: .light))
                    Spacer()
                    Text("12:00").font(.system(size: 10, weight: .light)).foregroundColor(.orange)
                    Spacer()
                    Text("18:00").font(.system(size: 10, weight: .light))
                    Spacer()
                    Text("24:00").font(.system(size: 10, weight: .light))
                }
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)
            }
            .padding(.vertical, 5)
            // ---------------------------------------------------
            
            // 2. Status Text
            Text("Color Temp: \(Int(currentTemperature))K | Rhythm: \(Int(currentRhythm * 100))%")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // 3. Control Panel
            VStack {
                Toggle("Enable Auto Rhythm", isOn: $isAutoMode)
                    .toggleStyle(.switch)
                    .tint(.orange)
                
                if !isAutoMode {
                    Slider(value: $timeOffset, in: 0...24)
                        .tint(currentTemperature > 5000 ? .orange : .indigo)
                    Text("Simulated Time: \(String(format: "%02d:%02d", Int(safeSimulatedTime), Int((safeSimulatedTime - Double(Int(safeSimulatedTime))) * 60)))")
                        .font(.caption2).foregroundColor(.secondary)
                }
            }
            .padding(.vertical, 5)
            
            Divider()
            
            Button("Quit") {
                DisplayController.shared.reset()
                NSApplication.shared.terminate(nil)
            }.buttonStyle(.plain).foregroundColor(.red).font(.footnote)
        }
        .padding()
        // Slightly adjust the overall VStack height since the chart is taller
        .frame(width: 320, height: isAutoMode ? 320 : 380)
        .background(Material.ultraThin)
        
        // Bind underlying engine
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
