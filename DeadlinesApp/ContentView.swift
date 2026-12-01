import SwiftUI

struct ContentView: View {
    @State private var items: [Deadline] = DeadlineStore.upcoming(DeadlineStore.bundled())

    var body: some View {
        List(items) { item in
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline) {
                    Text(item.title)
                        .font(.headline)
                    Spacer()
                    Text(item.date, format: .dateTime.weekday(.wide).month(.wide).day().hour().minute())
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Text(item.course)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                HStack(spacing: 6) {
                    Text(item.kind)
                        .font(.caption)
                        .fontWeight(.semibold)
                    if let hardDate = item.hardDate {
                        Text("· hard deadline \(hardDate, format: .dateTime.month(.abbreviated).day().hour().minute())")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                if let note = item.note {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 2)
        }
        .navigationTitle("Deadlines")
        .frame(minWidth: 480, minHeight: 320)
        .task {
            items = await DeadlineStore.fetch()
        }
    }
}
