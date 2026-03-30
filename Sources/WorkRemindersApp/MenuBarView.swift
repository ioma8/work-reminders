import SwiftUI
import WorkRemindersCore

struct MenuBarView: View {
    @ObservedObject var controller: AppController
    private let rowHeight: CGFloat = 82
    private let dateColumnWidth: CGFloat = 96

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
                            eventRow(event)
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
        .frame(width: 460)
    }

    @ViewBuilder
    private func eventRow(_ event: Event) -> some View {
        let isToday = EventPresentation.isToday(event, now: Date(), calendar: .current)
        let panelFill = isToday ? Color.blue.opacity(0.12) : Color.black.opacity(0.055)
        let cardFill = isToday ? Color.blue.opacity(0.08) : Color.black.opacity(0.035)
        let cardStroke = isToday ? Color.blue.opacity(0.1) : Color.black.opacity(0.05)
        let timeColor = isToday ? Color.blue.opacity(0.9) : Color.primary.opacity(0.82)

        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(EventPresentation.compactDateLabel(for: event))
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(isToday ? Color.blue : Color.primary)
                Text(EventPresentation.timeRangeLabel(for: event))
                    .font(.system(size: 12, weight: .medium, design: .rounded).monospacedDigit())
                    .foregroundStyle(timeColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.9)
                    .allowsTightening(true)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(width: dateColumnWidth, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(panelFill)
            )

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    Text(event.title)
                        .font(.system(size: 15, weight: isToday ? .semibold : .medium))
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    if isToday {
                        Text("Today")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(.blue.opacity(0.16), in: Capsule())
                            .foregroundStyle(.blue)
                    }
                }
            }
            .padding(.top, 2)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(cardFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(cardStroke, lineWidth: 1)
        )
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
