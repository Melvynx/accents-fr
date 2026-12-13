// The list of corrected words, kept on this Mac only (~/Library/Application Support/Accents FR/history.json),
// and the small window that shows it, opened from the menu.

import AppKit
import SwiftUI

struct Fix: Codable, Identifiable {
  var id = UUID()
  let old: String
  let new: String
  let date: Date
}

final class History: ObservableObject {
  @Published private(set) var fixes: [Fix] = [] // newest first
  private let writer = DispatchQueue(label: "com.melvynx.accentsfr.history", qos: .utility)
  private let file = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Application Support/Accents FR/history.json")

  init() {
    if let data = try? Data(contentsOf: file), let saved = try? JSONDecoder().decode([Fix].self, from: data) {
      fixes = saved
    }
  }

  func add(_ old: String, _ new: String) {
    fixes.insert(Fix(old: old, new: new, date: Date()), at: 0)
    if fixes.count > 1000 { fixes.removeLast(fixes.count - 1000) }
    save()
  }

  func undoLast() {
    guard !fixes.isEmpty else { return }
    fixes.removeFirst()
    save()
  }

  func clear() {
    fixes = []
    save()
  }

  private func save() {
    // Keep encoding and disk I/O out of the keyboard callback. A serial queue
    // preserves the order of a correction immediately followed by an undo.
    writer.async { [file, fixes] in
      do {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(fixes).write(to: file, options: .atomic)
      } catch {
        NSLog("Accents FR could not save history: %@", error.localizedDescription)
      }
    }
  }
}

struct HistoryView: View {
  @ObservedObject var history: History

  var body: some View {
    VStack(spacing: 0) {
      HStack(alignment: .firstTextBaseline) {
        VStack(alignment: .leading, spacing: 2) {
          Text("Historique").font(.system(size: 15, weight: .semibold))
          Text(summary).font(.system(size: 12)).foregroundStyle(.secondary)
        }
        Spacer()
        if !history.fixes.isEmpty {
          Button("Effacer") { history.clear() }.controlSize(.small)
        }
      }
      .padding(.horizontal, 20)
      .padding(.vertical, 16)
      Divider()
      if history.fixes.isEmpty {
        VStack(spacing: 6) {
          Text("é").font(.system(size: 34, weight: .medium)).foregroundStyle(.tertiary)
          Text("Aucun mot corrigé pour l'instant").font(.system(size: 13)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
      } else {
        List(history.fixes) { fix in
          HStack(spacing: 8) {
            Text(fix.old).strikethrough().foregroundStyle(.secondary)
            Image(systemName: "arrow.right").font(.system(size: 10, weight: .semibold)).foregroundStyle(.tertiary)
            Text(fix.new).fontWeight(.medium)
            Spacer()
            Text(time(fix.date)).font(.system(size: 11).monospacedDigit()).foregroundStyle(.tertiary)
          }
          .font(.system(size: 13))
          .padding(.vertical, 3)
        }
        .listStyle(.inset)
      }
    }
    .frame(minWidth: 380, minHeight: 300)
    .background(Color(nsColor: .windowBackgroundColor))
  }

  var summary: String {
    let n = history.fixes.count
    return n == 0 ? "Les mots corrigés apparaîtront ici" : "\(n) mot\(n > 1 ? "s" : "") corrigé\(n > 1 ? "s" : "")"
  }

  func time(_ date: Date) -> String {
    Calendar.current.isDateInToday(date)
      ? date.formatted(date: .omitted, time: .shortened)
      : date.formatted(.dateTime.day().month(.abbreviated).hour().minute())
  }
}

var historyWindow: NSWindow?

func showHistory(_ history: History) {
  if historyWindow == nil {
    let window = NSWindow(contentViewController: NSHostingController(rootView: HistoryView(history: history)))
    window.title = "Accents FR"
    window.setContentSize(NSSize(width: 420, height: 480))
    window.isReleasedWhenClosed = false
    window.center()
    historyWindow = window
  }
  NSApp.activate()
  historyWindow?.makeKeyAndOrderFront(nil)
}
