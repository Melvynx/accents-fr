// State belongs to one uninterrupted typing session. In particular, an undo must
// never delete characters in the next window or in a freshly sent chat message.
import Foundation

final class TypingSession {
  let engine = Engine()
  private var process: pid_t?
  private var previousKeyTime: TimeInterval?
  private var candidate: Edit?
  private var erasedSpace = false

  func reset() {
    process = nil
    previousKeyTime = nil
    cancelUndo()
    engine.reset()
  }

  private func cancelUndo() {
    candidate = nil
    erasedSpace = false
  }

  func focus(_ pid: pid_t, at now: TimeInterval) {
    if process != pid || now - (previousKeyTime ?? now) > 10 {
      reset()
    } else if let previousKeyTime, now - previousKeyTime > 3 {
      cancelUndo()
    }
    process = pid
    previousKeyTime = now
  }

  func type(_ ch: Character) -> Edit? {
    cancelUndo()
    let edit = engine.type(ch)
    if ch == " " { candidate = edit }
    return edit
  }

  func backspace(repeating: Bool) -> (edit: Edit, keep: String?)? {
    if repeating { cancelUndo() }
    if let candidate, erasedSpace {
      cancelUndo()
      return engine.undo(candidate)
    }
    engine.backspace()
    erasedSpace = candidate != nil
    return nil
  }
}

enum ReplacementKey: Equatable {
  case backspace
  case selectLeft
  case text(String)
}

extension Edit {
  func forEachReplacementKey(_ send: (ReplacementKey) -> Void) {
    switch (old, new) {
    case ("ca", "ça"), ("Ca", "Ça"), ("CA", "ÇA"):
      // Some editors discard a standalone combining mark. Replace the selection
      // with one precomposed string, including a pending period if present.
      for _ in 0..<delete { send(.selectLeft) }
      send(.text(insert.precomposedStringWithCanonicalMapping))
    default:
      for _ in 0..<delete { send(.backspace) }
      for ch in insert { send(.text(String(ch))) }
    }
  }
}
