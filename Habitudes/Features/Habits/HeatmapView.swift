import SwiftUI

struct HeatmapView: View {
    var columns: [HeatmapColumn]
    var tint: Color
    var onSelect: (Date) -> Void

    private let cell: CGFloat = 13
    private let spacing: CGFloat = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 6) {
                    weekdayLabels
                    VStack(alignment: .leading, spacing: 4) {
                        monthLabels
                        HStack(alignment: .top, spacing: spacing) {
                            ForEach(columns) { column in
                                VStack(spacing: spacing) {
                                    ForEach(column.days) { day in
                                        cellView(day)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.vertical, 2)
            }
            .defaultScrollAnchor(.trailing)

            legend
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Calendrier, \(columns.count) semaines")
        .accessibilityValue(French.joursTenus(HabitMath.daysHeld(columns)))
    }

    private var weekdayLabels: some View {
        VStack(spacing: spacing) {
            ForEach(0..<7, id: \.self) { index in
                Text(Weekdays.symbols[index])
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.tertiary)
                    .frame(width: 12, height: cell)
            }
        }
        .padding(.top, 16)
        .accessibilityHidden(true)
    }

    private var monthLabels: some View {
        HStack(alignment: .bottom, spacing: spacing) {
            ForEach(columns) { column in
                Color.clear
                    .frame(width: cell, height: 12)
                    .overlay(alignment: .leading) {
                        if let label = column.monthLabel {
                            Text(label)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .fixedSize()
                        }
                    }
            }
        }
        .accessibilityHidden(true)
    }

    private func cellView(_ day: HeatmapDay) -> some View {
        let shape = RoundedRectangle(cornerRadius: 2.5, style: .continuous)
        return Button {
            guard !day.isFuture else { return }
            onSelect(day.date)
        } label: {
            shape
                .fill(fill(for: day))
                .frame(width: cell, height: cell)
                .overlay {
                    if day.isToday {
                        shape.strokeBorder(Color.primary.opacity(0.85), lineWidth: 1)
                    }
                }
        }
        .buttonStyle(.plain)
        .disabled(day.isFuture)
        .accessibilityHidden(true)
    }

    private func fill(for day: HeatmapDay) -> Color {
        if day.isFuture { return Color.primary.opacity(0.04) }
        if day.ratio <= 0 { return Color.primary.opacity(0.08) }
        if day.ratio < 0.5 { return tint.opacity(0.38) }
        if day.ratio < 1 { return tint.opacity(0.66) }
        return tint
    }

    private var legend: some View {
        HStack(spacing: 4) {
            Text("Moins")
            level(Color.primary.opacity(0.08))
            level(tint.opacity(0.38))
            level(tint.opacity(0.66))
            level(tint)
            Text("Plus")
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
    }

    private func level(_ color: Color) -> some View {
        RoundedRectangle(cornerRadius: 2, style: .continuous)
            .fill(color)
            .frame(width: 10, height: 10)
    }
}
