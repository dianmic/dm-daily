import Foundation

enum CSVExporter {
    static func exportTransactions(_ transactions: [Transaction]) -> URL? {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"

        var csv = "\u{FEFF}日期,类型,分类,金额,账户,备注\n"
        for tx in transactions.sorted(by: { $0.date > $1.date }) {
            let dateStr = formatter.string(from: tx.date)
            let typeStr = tx.type.displayName
            let catStr = tx.category.name
            let amountStr = String(format: "%.2f", tx.amount)
            let accountStr = tx.account.rawValue
            let escapedNote = tx.note.replacingOccurrences(of: "\"", with: "\"\"")
            csv += "\"\(dateStr)\",\"\(typeStr)\",\"\(catStr)\",\(amountStr),\"\(accountStr)\",\"\(escapedNote)\"\n"
        }

        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("DMDaily_Export_\(Int(Date().timeIntervalSince1970)).csv")
        do {
            try csv.write(to: fileURL, atomically: true, encoding: .utf8)
            return fileURL
        } catch {
            return nil
        }
    }
}
