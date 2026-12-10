import SwiftUI
import AlarmKit

struct EmptyMetadata: AlarmMetadata {}

@main
struct WakeUpApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @State private var status = "Nothing scheduled yet."
    @State private var scheduledID: UUID?

    var body: some View {
        VStack(spacing: 20) {
            Text("WakeUp Phase 0").font(.title.bold())
            Button("Ring in ~1 minute") { Task { await schedule() } }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            Button("Cancel alarm") { cancel() }
                .buttonStyle(.bordered)
                .disabled(scheduledID == nil)
            Text(status).multilineTextAlignment(.center).padding()
        }
        .padding()
        .preferredColorScheme(.dark)
    }

    func schedule() async {
        do {
            let manager = AlarmManager.shared
            var state = manager.authorizationState
            if state == .notDetermined {
                state = try await manager.requestAuthorization()
            }
            guard state == .authorized else {
                status = "Alarm permission denied. Enable it in Settings."
                return
            }

            // Next whole minute that is at least 60 seconds away.
            let earliest = Date().addingTimeInterval(60)
            let fireDate = Calendar.current.nextDate(
                after: earliest,
                matching: DateComponents(second: 0),
                matchingPolicy: .nextTime
            ) ?? earliest

            let alert = AlarmPresentation.Alert(title: "Wake up!")
            let attributes = AlarmAttributes<EmptyMetadata>(
                presentation: AlarmPresentation(alert: alert),
                tintColor: .orange
            )
            let config = AlarmManager.AlarmConfiguration<EmptyMetadata>.alarm(
                schedule: .fixed(fireDate),
                attributes: attributes
            )
            let id = UUID()
            _ = try await manager.schedule(id: id, configuration: config)
            scheduledID = id
            status = "Scheduled for \(fireDate.formatted(date: .omitted, time: .standard)).\nSwipe the app away, lock the phone, and wait."
        } catch {
            status = "Error: \(error)"
        }
    }

    func cancel() {
        guard let id = scheduledID else { return }
        do {
            try AlarmManager.shared.cancel(id: id)
            scheduledID = nil
            status = "Alarm cancelled."
        } catch {
            status = "Cancel error: \(error)"
        }
    }
}
