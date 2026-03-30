import AppKit
import SwiftUI
import WorkRemindersCore

struct SettingsView: View {
    @ObservedObject var controller: AppController
    let onClose: () -> Void

    @State private var feedURLString: String
    @State private var hourlySummaryEnabled: Bool
    @State private var eventRemindersEnabled: Bool
    @State private var reminderMinutesBefore: [Int]
    @State private var eventStartedReminderEnabled: Bool
    @State private var quietHoursEnabled: Bool
    @State private var quietHoursStartMinutes: Int
    @State private var quietHoursEndMinutes: Int
    @State private var workdaysOnly: Bool
    @State private var launchAtLogin: Bool
    @State private var errorMessage: String?
    @State private var statusMessage: String?
    @State private var isSaving = false
    @State private var isWorking = false

    init(controller: AppController, initialSettings: AppSettings, onClose: @escaping () -> Void) {
        self.controller = controller
        self.onClose = onClose
        _feedURLString = State(initialValue: initialSettings.feedURLString)
        _hourlySummaryEnabled = State(initialValue: initialSettings.hourlySummaryEnabled)
        _eventRemindersEnabled = State(initialValue: initialSettings.eventRemindersEnabled)
        _reminderMinutesBefore = State(initialValue: initialSettings.reminderMinutesBefore)
        _eventStartedReminderEnabled = State(initialValue: initialSettings.eventStartedReminderEnabled)
        _quietHoursEnabled = State(initialValue: initialSettings.quietHoursEnabled)
        _quietHoursStartMinutes = State(initialValue: initialSettings.quietHoursStartMinutes)
        _quietHoursEndMinutes = State(initialValue: initialSettings.quietHoursEndMinutes)
        _workdaysOnly = State(initialValue: initialSettings.workdaysOnly)
        _launchAtLogin = State(initialValue: initialSettings.launchAtLogin)
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("Calendar Feed") {
                    TextField("iCal URL", text: $feedURLString)
                        .textFieldStyle(.roundedBorder)
                        .font(.body.monospaced())

                    HStack(spacing: 10) {
                        Button("Validate Feed") {
                            Task { await validateFeed() }
                        }
                        .disabled(isWorking)

                        Button("Test Notification") {
                            Task { await testNotification() }
                        }
                        .disabled(isWorking)
                    }

                    Text("Changes take effect immediately after saving.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Notifications") {
                    Toggle("Hourly upcoming-events summary", isOn: $hourlySummaryEnabled)
                    Toggle("Reminders before events", isOn: $eventRemindersEnabled)
                    Toggle("Notification when event starts", isOn: $eventStartedReminderEnabled)
                    Toggle("Only notify on workdays", isOn: $workdaysOnly)

                    if eventRemindersEnabled {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(reminderMinutesBefore.indices, id: \.self) { index in
                                HStack {
                                    Stepper(value: binding(for: index), in: 1 ... 1_440) {
                                        Text(reminderLabel(for: reminderMinutesBefore[index]))
                                    }
                                    .labelsHidden()

                                    Text(reminderLabel(for: reminderMinutesBefore[index]))
                                        .frame(maxWidth: .infinity, alignment: .leading)

                                    Button {
                                        reminderMinutesBefore.remove(at: index)
                                    } label: {
                                        Image(systemName: "minus.circle.fill")
                                            .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            Button {
                                addReminderOffset()
                            } label: {
                                Label("Add Reminder", systemImage: "plus")
                            }
                        }
                        .padding(.top, 4)
                    }
                }

                Section("Quiet Hours") {
                    Toggle("Mute notifications during quiet hours", isOn: $quietHoursEnabled)

                    if quietHoursEnabled {
                        DatePicker("From", selection: quietHoursStartBinding, displayedComponents: .hourAndMinute)
                        DatePicker("Until", selection: quietHoursEndBinding, displayedComponents: .hourAndMinute)
                    }
                }

                Section("Startup") {
                    Toggle("Launch at login", isOn: $launchAtLogin)
                }

                Section("Status") {
                    statusRow(label: "Last successful refresh", value: controller.lastRefreshDate.map { $0.formatted(date: .abbreviated, time: .shortened) } ?? "Not yet")
                    statusRow(label: "Next scheduled refresh", value: controller.nextRefreshDate.map { $0.formatted(date: .omitted, time: .shortened) } ?? "Not scheduled")
                    statusRow(label: "Next pending reminder", value: controller.nextPendingNotificationSummary ?? "None")
                }

                Section("Settings File") {
                    HStack(spacing: 10) {
                        Button("Import") {
                            importSettings()
                        }

                        Button("Export") {
                            exportSettings()
                        }

                        Button("Reset to Defaults") {
                            load(settings: .default)
                            statusMessage = "Defaults restored in the form. Save to apply them."
                            errorMessage = nil
                        }
                    }
                }
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    if let errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    if let statusMessage {
                        Text(statusMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Button("Cancel") {
                    onClose()
                }

                Button("Save") {
                    Task { await save() }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(isSaving || isWorking)
            }
            .padding(16)
        }
        .frame(width: 620, height: 620)
    }

    private var quietHoursStartBinding: Binding<Date> {
        Binding(
            get: { date(forMinutesFromMidnight: quietHoursStartMinutes) },
            set: { quietHoursStartMinutes = minutesFromMidnight(for: $0) }
        )
    }

    private var quietHoursEndBinding: Binding<Date> {
        Binding(
            get: { date(forMinutesFromMidnight: quietHoursEndMinutes) },
            set: { quietHoursEndMinutes = minutesFromMidnight(for: $0) }
        )
    }

    @ViewBuilder
    private func statusRow(label: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .multilineTextAlignment(.trailing)
        }
    }

    private func binding(for index: Int) -> Binding<Int> {
        Binding(
            get: { reminderMinutesBefore[index] },
            set: { reminderMinutesBefore[index] = $0 }
        )
    }

    private func addReminderOffset() {
        let nextValue = (reminderMinutesBefore.max() ?? 0) + 5
        reminderMinutesBefore.append(nextValue)
    }

    private func reminderLabel(for minutes: Int) -> String {
        minutes == 1 ? "1 minute before" : "\(minutes) minutes before"
    }

    private func currentDraftSettings() -> AppSettings {
        AppSettings(
            feedURLString: feedURLString,
            hourlySummaryEnabled: hourlySummaryEnabled,
            eventRemindersEnabled: eventRemindersEnabled,
            reminderMinutesBefore: reminderMinutesBefore,
            eventStartedReminderEnabled: eventStartedReminderEnabled,
            quietHoursEnabled: quietHoursEnabled,
            quietHoursStartMinutes: quietHoursStartMinutes,
            quietHoursEndMinutes: quietHoursEndMinutes,
            workdaysOnly: workdaysOnly,
            launchAtLogin: launchAtLogin
        )
    }

    private func load(settings: AppSettings) {
        feedURLString = settings.feedURLString
        hourlySummaryEnabled = settings.hourlySummaryEnabled
        eventRemindersEnabled = settings.eventRemindersEnabled
        reminderMinutesBefore = settings.reminderMinutesBefore
        eventStartedReminderEnabled = settings.eventStartedReminderEnabled
        quietHoursEnabled = settings.quietHoursEnabled
        quietHoursStartMinutes = settings.quietHoursStartMinutes
        quietHoursEndMinutes = settings.quietHoursEndMinutes
        workdaysOnly = settings.workdaysOnly
        launchAtLogin = settings.launchAtLogin
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        statusMessage = nil
        defer { isSaving = false }

        do {
            try await controller.saveSettings(currentDraftSettings())
            statusMessage = "Settings saved."
            onClose()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func validateFeed() async {
        isWorking = true
        errorMessage = nil
        statusMessage = nil
        defer { isWorking = false }

        do {
            statusMessage = try await controller.validateFeed(urlString: feedURLString)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func testNotification() async {
        isWorking = true
        errorMessage = nil
        statusMessage = nil
        defer { isWorking = false }

        await controller.sendTestNotification()
        statusMessage = "Test notification queued."
    }

    private func exportSettings() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "WorkRemindersSettings.json"

        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            try controller.exportSettings(currentDraftSettings(), to: url)
            statusMessage = "Settings exported."
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func importSettings() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            load(settings: try controller.importSettings(from: url))
            statusMessage = "Settings imported into the form. Save to apply them."
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func date(forMinutesFromMidnight minutes: Int) -> Date {
        var components = DateComponents()
        components.hour = minutes / 60
        components.minute = minutes % 60
        return Calendar.current.date(from: components) ?? .now
    }

    private func minutesFromMidnight(for date: Date) -> Int {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (components.hour ?? 0) * 60 + (components.minute ?? 0)
    }
}
