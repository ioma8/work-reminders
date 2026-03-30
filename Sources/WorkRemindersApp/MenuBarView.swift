import SwiftUI
import AppKit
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
                Button {
                    for window in NSApp.windows where window.isVisible {
                        window.orderOut(nil)
                    }
                    controller.openSettingsWindow()
                } label: {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(.plain)
                .focusable(false)
                .foregroundStyle(.secondary)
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
                            EventRowView(event: event, dateColumnWidth: dateColumnWidth)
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

private struct EventRowView: View {
    let event: Event
    let dateColumnWidth: CGFloat
    @State private var isHovering = false

    var body: some View {
        content(
            isCurrent: isCurrent,
            isToday: isToday,
            panelFill: panelFill,
            cardFill: cardFill,
            cardStroke: cardStroke,
            timeColor: timeColor
        )
        .onHover { hovering in
            guard event.descriptionText != nil else { return }
            isHovering = hovering
        }
        .background {
            HoverPopover(isPresented: isHovering && event.descriptionText != nil, preferredEdge: .maxX) {
                EventDescriptionPopover(text: event.descriptionText ?? "")
            }
        }
    }

    private var now: Date { Date() }
    private var isToday: Bool { EventPresentation.isToday(event, now: now, calendar: .current) }
    private var isCurrent: Bool { EventPresentation.isCurrent(event, now: now) }
    private var panelFill: Color {
        if isCurrent { return Color.red.opacity(0.14) }
        if isToday { return Color.blue.opacity(0.12) }
        return Color.black.opacity(0.055)
    }
    private var cardFill: Color {
        if isCurrent { return Color.red.opacity(0.08) }
        if isToday { return Color.blue.opacity(0.08) }
        return Color.black.opacity(0.035)
    }
    private var cardStroke: Color {
        if isCurrent { return Color.red.opacity(0.14) }
        if isToday { return Color.blue.opacity(0.1) }
        return Color.black.opacity(0.05)
    }
    private var timeColor: Color {
        if isCurrent { return Color.red.opacity(0.9) }
        if isToday { return Color.blue.opacity(0.9) }
        return Color.primary.opacity(0.82)
    }

    @ViewBuilder
    private func content(
        isCurrent: Bool,
        isToday: Bool,
        panelFill: Color,
        cardFill: Color,
        cardStroke: Color,
        timeColor: Color
    ) -> some View {
        let row = HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(EventPresentation.compactDateLabel(for: event))
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(isCurrent ? Color.red : (isToday ? Color.blue : Color.primary))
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
                        .font(.system(size: 15, weight: (isToday || isCurrent) ? .semibold : .medium))
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    if isCurrent {
                        Text("Now")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(.red.opacity(0.16), in: Capsule())
                            .foregroundStyle(.red)
                    } else if isToday {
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

        if let linkURL = event.linkURL {
            Button {
                for window in NSApp.windows where window.isVisible {
                    window.orderOut(nil)
                }
                NSWorkspace.shared.open(linkURL)
            } label: {
                row
            }
            .buttonStyle(.plain)
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        } else {
            row
        }
    }
}

private struct EventDescriptionPopover: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Details")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(text)
                .font(.system(size: 13))
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(.primary)
        }
        .padding(12)
        .frame(width: 280, alignment: .leading)
    }
}
