import AppKit
import Foundation

/// A small, local command layer that handles obvious desktop actions without
/// spending an API request. Anything it does not recognize falls through to
/// the normal chat model.
struct LocalCommand {
    let run: () -> String

    static func match(_ raw: String) -> LocalCommand? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let lower = text.lowercased()

        if contains(lower, ["几点了", "现在几点", "什么时间", "what time"]) {
            return LocalCommand { LocalCommand.timeReply() }
        }
        if contains(lower, ["今天几号", "今天日期", "星期几", "今天星期", "what date", "what day"]) {
            return LocalCommand { LocalCommand.dateReply() }
        }
        if contains(lower, ["打开浏览器", "打开 safari", "打开safari", "open safari"]) {
            return LocalCommand { LocalCommand.open(bundle: "com.apple.Safari", reply: "浏览器打开了。") }
        }
        if contains(lower, ["打开访达", "打开 finder", "打开finder", "open finder"]) {
            return LocalCommand {
                NSWorkspace.shared.open(URL(fileURLWithPath: NSHomeDirectory()))
                return "访达打开了。"
            }
        }
        if contains(lower, ["打开计算器", "open calculator"]) {
            return LocalCommand { LocalCommand.open(bundle: "com.apple.calculator", reply: "计算器打开了。") }
        }
        return nil
    }

    private static func contains(_ text: String, _ needles: [String]) -> Bool {
        needles.contains { text.contains($0) }
    }

    private static func open(bundle: String, reply: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundle) else {
            return "没找到这个 App。"
        }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration()) { _, error in
            _ = error
        }
        return reply
    }

    private static func timeReply() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return "现在 \(formatter.string(from: Date()))，\(weekday())。"
    }

    private static func dateReply() -> String {
        let calendar = Calendar.current
        let month = calendar.component(.month, from: Date())
        let day = calendar.component(.day, from: Date())
        return "\(month) 月 \(day) 日，\(weekday())。"
    }

    private static func weekday() -> String {
        let names = ["日", "一", "二", "三", "四", "五", "六"]
        let index = Calendar.current.component(.weekday, from: Date()) - 1
        return "星期\(names[max(0, min(names.count - 1, index))])"
    }
}
