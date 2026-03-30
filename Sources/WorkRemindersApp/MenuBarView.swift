import SwiftUI
import WorkRemindersCore

struct MenuBarView: View {
    @ObservedObject var controller: AppController
    private let rowHeight: CGFloat = 72

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Upcoming This Week")
                    .font(.headline)
                Spacer()
                if controller.isRefreshing {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            if controller.upcomingWeekEvents.isEmpty {
                Text("No upcoming events this week.")
                    .foregroundStyle(.secondary)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(controller.upcomingWeekEvents, id: \.id) { event in
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(alignment: .top, spacing: 8) {
                                    Text(event.title)
                                        .font(.body)
                                        .fontWeight(EventPresentation.isToday(event, now: Date(), calendar: .current) ? .semibold : .regular)
                                    Spacer(minLength: 0)
                                    if EventPresentation.isToday(event, now: Date(), calendar: .current) {
                                        Text("Today")
                                            .font(.caption2)
                                            .fontWeight(.semibold)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(.blue.opacity(0.15), in: Capsule())
                                            .foregroundStyle(.blue)
                                    }
                                }
                                Text("\(event.startDate.formatted(date: .abbreviated, time: .shortened)) - \(event.endDate.formatted(date: .omitted, time: .shortened))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(EventPresentation.isToday(event, now: Date(), calendar: .current) ? Color.blue.opacity(0.08) : Color.clear)
                            )
                        }
                    }
                }
                .frame(height: listHeight)
            }

            Divider()

            if let lastRefreshDate = controller.lastRefreshDate {
                Text("Last refresh: \(lastRefreshDate.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let errorMessage = controller.lastErrorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let notificationGuidanceText = controller.notificationGuidanceText {
                Text(notificationGuidanceText)
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Button("Refresh") {
                    Task { await controller.refresh() }
                }

                Spacer()

                if !controller.notificationsEnabled {
                    Button("Open Settings") {
                        controller.openNotificationSettings()
                    }
                }

                Spacer()

                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
            }
        }
        .padding(14)
        .frame(width: 380)
    }

    private var listHeight: CGFloat {
        CGFloat(
            EventPresentation.listHeight(
                for: controller.upcomingWeekEvents.count,
                rowHeight: rowHeight,
                maxScreenHeight: Double(NSScreen.main?.visibleFrame.height ?? 900)
            )
        )
    }
}
