import SwiftUI

/// Settings → Diagnostics: the report is built on demand and only leaves the Mac when the user
/// pastes or sends it themselves.
struct DiagnosticsSection: View {
    @EnvironmentObject var hp: HeadphoneController
    @State private var message: String?

    var body: some View {
        Section {
            Text("Bağlantı adımlarını, son protokol olaylarını ve hata kodlarını içerir. Kulaklık adı ve adresi maskelenir; hiçbir şey internete gönderilmez.")
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button {
                    DiagnosticsReport.copy(hp)
                    message = DiagnosticsReport.copiedMessage(hp.buildChannel)
                } label: {
                    Label("Raporu kopyala", systemImage: "doc.on.clipboard")
                }
                Button {
                    if DiagnosticsReport.save(hp) { message = L("Rapor kaydedildi.") }
                } label: {
                    Label("Dosyaya kaydet (.txt)", systemImage: "square.and.arrow.down")
                }
                Spacer()
            }
            if let message {
                Text(message).font(.caption).foregroundStyle(.secondary)
            }
        } header: {
            Text("Tanılama")
        }
    }
}

/// Menu shortcut, shown once an experimental adapter has reported an error, also after the
/// connection failed (the report matters most then).
struct DiagnosticsMenuRow: View {
    @EnvironmentObject var hp: HeadphoneController
    @ObservedObject var log = DiagnosticsLog.shared
    @State private var copied = false

    var body: some View {
        if log.hasExperimentalErrors {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Image(systemName: "doc.on.clipboard").foregroundStyle(.secondary).accessibilityHidden(true)
                    Button(L("Raporu kopyala")) {
                        DiagnosticsReport.copy(hp)
                        copied = true
                    }
                    .buttonStyle(.plain)
                    Spacer()
                    ExperimentalBadge()
                }
                Text(copied ? DiagnosticsReport.copiedMessage(hp.buildChannel)
                            : L("Deneysel adaptör hata verdi; tanılama raporu sorunu bulmamıza yardım eder."))
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Main window while disconnected: the same two exports, so a failed connection can be reported.
struct DiagnosticsExportMenu: View {
    @EnvironmentObject var hp: HeadphoneController

    var body: some View {
        Menu {
            Button(L("Raporu kopyala")) { DiagnosticsReport.copy(hp) }
            Button(L("Dosyaya kaydet (.txt)")) { DiagnosticsReport.save(hp) }
        } label: {
            Text("Tanılama")
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help(L("Bağlantı adımlarını, son protokol olaylarını ve hata kodlarını içerir. Kulaklık adı ve adresi maskelenir; hiçbir şey internete gönderilmez."))
    }
}
