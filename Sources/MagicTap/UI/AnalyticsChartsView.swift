import Charts
import MagicTapCore
import SwiftUI

struct AnalyticsChartsView: View {
    @ObservedObject var state: AppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(L("analytics.title", "Touch Analytics & Charts"))
                        .font(.system(size: 16, weight: .semibold))
                    Spacer()
                    Button(L("analytics.reset", "Reset Stats")) {
                        state.resetAnalytics()
                    }
                    .controlSize(.small)
                }

                // Summary metric cards
                HStack(spacing: 12) {
                    metricCard(
                        L("metric.total", "Total Contacts"),
                        "\(state.totalAccepted + state.totalRejected)",
                        .primary
                    )
                    metricCard(
                        L("metric.accepted", "Triggered Actions"),
                        "\(state.totalAccepted)",
                        .green
                    )
                    metricCard(
                        L("metric.blocked", "Blocked False Taps"),
                        "\(state.totalRejected)",
                        .red
                    )
                    metricCard(
                        L("metric.rate", "Block Rate"),
                        "\(state.blockRatePercent)%",
                        .orange
                    )
                }

                // Charts row
                HStack(alignment: .top, spacing: 14) {
                    // Chart 1: Click vs Rejection breakdown
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L("chart.breakdown", "Outcome Breakdown"))
                            .font(.system(size: 13, weight: .semibold))

                        if state.rejectionStats.isEmpty {
                            emptyChartPlaceholder(L("chart.empty", "Tap your Magic Mouse to collect live data…"))
                        } else {
                            Chart(state.rejectionStats.prefix(10)) { stat in
                                BarMark(
                                    x: .value("Count", stat.count),
                                    y: .value("Category", stat.reason)
                                )
                                .foregroundStyle(stat.isAccepted ? Color.green.gradient : Color.red.opacity(0.8).gradient)
                                .cornerRadius(4)
                            }
                            .frame(height: 210)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))

                    // Chart 2: Touch signature scatter plot (duration vs contact size)
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L("chart.scatter", "Touch Signature (Duration vs Size)"))
                            .font(.system(size: 13, weight: .semibold))

                        if state.recentEvents.isEmpty {
                            emptyChartPlaceholder(L("chart.empty", "Tap your Magic Mouse to collect live data…"))
                        } else {
                            Chart {
                                ForEach(state.recentEvents.prefix(120)) { ev in
                                    PointMark(
                                        x: .value("Duration (ms)", min(600.0, ev.duration * 1000.0)),
                                        y: .value("Size", min(5.0, Double(ev.maxSize)))
                                    )
                                    .foregroundStyle(ev.kind.isAccepted ? Color.blue : Color.red.opacity(0.75))
                                    .symbolSize(34)
                                }

                                RuleMark(x: .value("Max Tap", state.activeProfile.rejection.maxTapDuration * 1000.0))
                                    .lineStyle(StrokeStyle(lineWidth: 1.2, dash: [4, 3]))
                                    .foregroundStyle(.orange)

                                if state.activeProfile.rejection.isMaxSizeLimited {
                                    RuleMark(y: .value("Max Size", state.activeProfile.rejection.maxTouchSize))
                                        .lineStyle(StrokeStyle(lineWidth: 1.2, dash: [4, 3]))
                                        .foregroundStyle(.red)
                                }
                            }
                            .chartXAxisLabel("ms")
                            .chartYAxisLabel("size")
                            .frame(height: 210)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))
                }

                // Event Log
                VStack(alignment: .leading, spacing: 8) {
                    Text(L("analytics.log", "Recent Event Stream"))
                        .font(.system(size: 13, weight: .semibold))

                    if state.recentEvents.isEmpty {
                        Text(L("chart.empty", "Tap your Magic Mouse to collect live data…"))
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .padding(.vertical, 8)
                    } else {
                        VStack(spacing: 4) {
                            ForEach(state.recentEvents.prefix(25)) { ev in
                                HStack(spacing: 10) {
                                    Text(ev.kind.isAccepted ? "✓" : "×")
                                        .foregroundColor(ev.kind.isAccepted ? .green : .red)
                                        .font(.system(size: 12, weight: .bold))
                                    Text(ev.kind.categoryKey)
                                        .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                                        .frame(width: 115, alignment: .leading)
                                    Text(String(format: "x=%.2f y=%.2f", ev.x, ev.y))
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundColor(.secondary)
                                    Text(String(format: "%.0fms", ev.duration * 1000.0))
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundColor(.secondary)
                                    Text(String(format: "sz=%.2f maj=%.1f", ev.maxSize, ev.maxMajorAxis))
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text(ev.zone.rawValue)
                                        .font(.system(size: 10.5))
                                        .foregroundColor(.secondary)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(RoundedRectangle(cornerRadius: 5).fill(Color(nsColor: .controlBackgroundColor)))
                            }
                        }
                    }
                }
            }
            .padding(18)
        }
    }

    private func metricCard(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))
    }

    private func emptyChartPlaceholder(_ message: String) -> some View {
        VStack {
            Image(systemName: "chart.xyaxis.line")
                .font(.system(size: 28))
                .foregroundColor(.secondary.opacity(0.5))
            Text(message)
                .font(.system(size: 11.5))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 210)
    }
}
