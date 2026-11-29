import SwiftUI

/// Agent scratch folders: measured, previewed, and only then moved to the
/// Trash. Nothing here is deleted with `rm`, and a folder touched in the last
/// two hours is never eligible.
struct JunkCard: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette

    private var groups: [JunkGroup] { model.junkGroups }
    private var total: UInt64 { groups.reduce(0) { $0 + $1.bytes } }
    private var safe: [JunkGroup] { groups.filter(\.isSafe) }

    var body: some View {
        DetailCard(
            title: "Agent scratch folders",
            symbol: "trash.slash",
            tint: palette.disk,
            trailing: model.junkScanning ? "scanning…" : Fmt.memCompact(total)
        ) {
            if groups.isEmpty {
                Text(model.junkScanning
                     ? "Reading /private/tmp and the known agent caches…"
                     : "No agent scratch folders above 1 MB. Nothing to clean.")
                    .font(.system(size: 9.5)).foregroundStyle(.secondary)
            } else {
                VStack(spacing: 5) {
                    ForEach(groups.prefix(6)) { group in
                        HStack(spacing: 8) {
                            Image(systemName: group.isSafe ? "trash" : "lock")
                                .font(.system(size: 9))
                                .foregroundStyle(group.isSafe ? palette.disk : palette.ink2)
                                .frame(width: 14)
                            Text(group.label)
                                .font(.system(size: 9, weight: .medium))
                                .frame(width: 74, alignment: .leading)
                            Text(group.name)
                                .font(.system(size: 9)).foregroundStyle(.secondary)
                                .lineLimit(1)
                            Spacer()
                            Text(Fmt.memCompact(group.bytes))
                                .font(.system(size: 9, weight: .semibold)).monospacedDigit()
                            Text(group.isSafe ? "\(Int(group.age / 3600))h old" : "in use?")
                                .font(.system(size: 8)).foregroundStyle(.tertiary)
                                .frame(width: 54, alignment: .trailing)
                        }
                        Divider().opacity(0.18)
                    }
                }
                HStack(spacing: 8) {
                    Text("\(safe.count) safe · \(groups.count - safe.count) touched recently")
                        .font(.system(size: 8.5)).foregroundStyle(.tertiary)
                    Spacer()
                    PillButton(title: "Scan again", tint: palette.ink2) { model.scanJunk() }
                    PillButton(title: "Move safe to Trash", tint: palette.disk) { model.trashJunk() }
                        .disabled(safe.isEmpty)
                }
                .padding(.top, 2)
            }

            if let message = model.junkMessage {
                Text(message).font(.system(size: 8.5)).foregroundStyle(.secondary)
            }
        }
        .onAppear { model.scanJunk() }
        .confirmationDialog(
            "Move \(safe.count) folder\(safe.count == 1 ? "" : "s") to the Trash?",
            isPresented: Binding(
                get: { model.junkConfirm },
                set: { model.junkConfirm = $0 }
            ),
            titleVisibility: .visible
        ) {
            Button("Move to Trash", role: .destructive) { model.confirmTrashJunk() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Loadhold moves them to the Trash, so they can be recovered. A running agent may recreate its scratch folder.")
        }
    }
}
