import SettingsViewModels
import SwiftUI

/// Exporting a backup or a workout table, and restoring a backup.
struct BackupSection: View {
    @Bindable private var model: SettingsModel
    @State private var isChoosingBackup = false

    init(model: SettingsModel) {
        self.model = model
    }

    var body: some View {
        Section {
            exportButton
            exportTableButton
            restoreButton
        } header: {
            Text("settings.backup", bundle: .module)
        } footer: {
            Text("settings.backup.footer", bundle: .module)
        }
    }

    private var exportButton: some View {
        Button {
            Task { await model.export(.backup) }
        } label: {
            Text("settings.backup.export", bundle: .module)
        }
        .accessibilityIdentifier("settings.backup.export")
        .fileExporter(
            isPresented: Binding(
                get: { model.exported != nil },
                set: { isPresented in
                    if !isPresented { model.finishExport(failed: false) }
                }
            ),
            document: model.exported.map { ExportDocument(data: $0.data) },
            contentType: model.exported?.kind == .workoutTable ? .commaSeparatedText : .json,
            defaultFilename: model.exported.map(Self.fileName)
        ) { result in
            // Saving or cancelling already closed the sheet through the binding.
            if case .failure = result { model.finishExport(failed: true) }
        }
    }

    private var exportTableButton: some View {
        Button {
            Task { await model.export(.workoutTable) }
        } label: {
            Text("settings.backup.exportTable", bundle: .module)
        }
        .accessibilityIdentifier("settings.backup.exportTable")
    }

    private static func fileName(for file: ExportedFile) -> String {
        switch file.kind {
        case .backup: String(localized: "settings.backup.fileName", bundle: .module)
        case .workoutTable: String(localized: "settings.backup.tableFileName", bundle: .module)
        }
    }

    private var restoreButton: some View {
        Button {
            isChoosingBackup = true
        } label: {
            Text("settings.backup.restore", bundle: .module)
        }
        .accessibilityIdentifier("settings.backup.restore")
        .fileImporter(isPresented: $isChoosingBackup, allowedContentTypes: [.json]) { result in
            Task { await model.restoreBackup(Self.contents(of: result)) }
        }
    }

    // A file picked outside the app's container can only be read inside a security scope.
    private static func contents(of result: Result<URL, any Error>) -> Data? {
        guard case .success(let url) = result else { return nil }
        let isScoped = url.startAccessingSecurityScopedResource()
        defer { if isScoped { url.stopAccessingSecurityScopedResource() } }
        return try? Data(contentsOf: url)
    }
}
