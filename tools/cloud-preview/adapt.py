"""Prepare offline SwiftUI sources outside the native checkout."""
from pathlib import Path
import re
import tempfile

here = Path(__file__).resolve().parent
src = here.parents[1] / "ios" / "ConferenceNoteAI"
out = Path(tempfile.mkdtemp(prefix="notes-")) / "NetworkNotes"
out.mkdir()


def read(name):
    return (src / "Views" / (name + ".swift")).read_text()


def save(name, text):
    (out / (name + ".swift")).write_text(text)


def between(text, start, end):
    """Select a Swift fragment by source markers, ignoring indentation."""
    def locate(marker, offset):
        pattern = r"^[ \t]*" + r"\s+".join(map(re.escape, marker.split()))
        match = re.compile(pattern, re.MULTILINE).search(text, offset)
        if not match:
            raise ValueError(f"Missing Swift preview marker {marker.strip()!r}")
        return match.start()

    pos = locate(start, 0)
    return text[pos:locate(end, pos + 1)]


def dates(text):
    return re.sub(r'session.startedAt\?\.formatted\([^)]*\) \?\? "[^"]*"', 'session.date', text)


def rgb(match):
    values = [int(v, 16) / 255 for v in re.findall('..', match[1])]
    return "Color(red: %s, green: %s, blue: %s)" % tuple(values)

save("Fixtures", (here / "Fixtures.swift").read_text())
for name in ["ConferenceNoteAIApp", "Theme/Colors", "Theme/Spacing", "Theme/Typography", "Theme/AppTheme"]:
    data = (src / (name + ".swift")).read_text()
    save(Path(name).name, re.sub(r'Color\(hex: "#([0-9A-Fa-f]{6})"\)', rgb, data))

content = read("ContentView")
# The browser runner uses a light tab bar.
save("ContentView", content[:content.index(".toolbarBackground")].replace(".tint(AppColors.accent)", ".tint(AppColors.background)") +
     ".sheet(isPresented: $showRecorder) { RecordingSheet() }\n    }\n}\n")

for name in ["SessionListView", "StudyView"]:
    view = read(name)
    sheet = "        .sheet(isPresented: $showSettings) { AISettings() }\n" if name == "SessionListView" else ""
    view = view.replace(
        between(view, ".task { await viewModel.load()", "private var "),
        sheet + "    }\n\n",
    )
    view = re.sub(r'if viewModel.sessions.isEmpty.*?\.foregroundColor\(AppColors.textSecondary\)\s*}', '', view, flags=re.S)
    view = re.sub(r'if APIClient.workerURL.*?\} else \{(.*?)\n                    }',r'\1',view,flags=re.S)
    view = view.replace("@ObservedObject var","let").replace("session.title.localizedCaseInsensitiveContains(searchText)", "session.title.lowercased().contains(searchText.lowercased())")
    if name == "SessionListView":
        view = view.replace(
            between(view, 'Section("On this device")', 'Section("AI processing")'),
            '                Section("On this device") {\n'
            '                    Text("This preview uses sample sessions. Changes reset when you reload.")\n'
            '                }\n',
        )
    save(name, view)

card = read("SessionCardView")
save("SessionCardView", dates(card.replace(between(card, "if let syncState", "HStack(spacing: Spacing.md)"), "")))

detail = read("SessionDetailView")
header = between(detail, "private func header(", 'HStack(spacing: Spacing.sm) { actionButton')
summary = between(detail, "private func summary(", "private func insights(")
bullet = between(detail, "private func bulletRow(", "private func resources(")
save("SessionDetailView", "import SwiftUI\n" + between(detail,"struct SessionDetailView:", "@StateObject") + """
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                if let session = samples.first(where: { $0.id == sessionId }) {
                    header(session)
                    summary(session.notes)
                }
            }.padding(Spacing.xl)
        }.background(AppTheme.backgroundGradient().ignoresSafeArea())
    }
""" + dates(header) + "        }\n    }\n" +
     summary.replace("ProcessingStateView()", 'Text("Saved on device. AI processing is unavailable in preview.").foregroundColor(AppColors.textSecondary)').replace("AI-generated notes from this recording","Sample notes · Offline preview") +
     bullet.replace('Image(systemName: systemImage)', 'Text("•")') + "}\n")

sheet = read("RecordingSheet")
save("RecordingSheet", "import SwiftUI\n" + between(sheet,"struct RecordingSheet:",r"@Environment(\.openURL)") + """
    @State private var title = ""
    let keepOpen = false
""" + between(sheet,"var body:","recordingMeta") + """
                    Text("Microphone and camera capture require the iPhone app.")
                        .foregroundColor(AppColors.textSecondary).glassPanel()
""" + between(sheet,'Button("Close")','.interactiveDismissDisabled') +
     "    }\n" + between(sheet,"private var sheetHeader:", "private var recordingMeta:").replace('viewModel.isRecording ? "Recording in progress" : "Everything ready to record"', '"Offline preview"').replace('$viewModel.sessionTitle','$title') + "}\n")
print(out)
