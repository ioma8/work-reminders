import SwiftUI
import WorkRemindersCore

struct SettingsView: View {
    @ObservedObject var controller: AppController
    let onClose: () -> Void

    @State private var feedURLString: String
    @State private var hourlySummaryEnabled: Bool
    @State private var eventRemindersEnabled: Bool
    @State private var reminderMinutesBefore: [Int]
    @State private var errorMessage: String?
    @State private var isSaving = false

    init(controller: AppController, initialSettings: AppSettings, onClose: @escaping () -> Void) {
        self.controller = controller
        self.onClose = onClose
        _feedURLString = State(initialValue: initialSettings.feedURLString)
        _hourlySummaryEnabled = State(initialValue: initialSettings.hourlySummaryEnabled)
        _eventRemindersEnabled = State(initialValue: initialSettings.eventRemindersEnabled)
        _reminderMinutesBefore = State(initialValue: initialSettings.reminderMinutesBefore)
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("Calendar Feed") {
                    TextField("iCal URL", text: $feedURLString)
                        .textFieldStyle(.roundedBorder)
                        .font(.body.monospacedDigit())

                    Text("Changes take effect immediately after saving.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Notifications") {
                    Toggle("Hourly upcoming-events summary", isOn: $hourlySummaryEnabled)
                    Toggle("Reminders before events", isOn: $eventRemindersEnabled)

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
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                Spacer()

                Button("Cancel") {
                    onClose()
                }

                Button("Save") {
                    Task { await save() }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(isSaving)
            }
            .padding(16)
        }
        .frame(width: 520, height: 420)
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

    private func save() async {
        isSaving = true
        defer { isSaving = false }

        do {
            try await controller.saveSettings(
                AppSettings(
                    feedURLString: feedURLString,
                    hourlySummaryEnabled: hourlySummaryEnabled,
                    eventRemindersEnabled: eventRemindersEnabled,
                    reminderMinutesBefore: reminderMinutesBefore
                )
            )
            onClose()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
