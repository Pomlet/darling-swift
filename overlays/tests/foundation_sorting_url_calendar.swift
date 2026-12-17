// Sort comparators, list formatting, the newer URL, FileHandle and NSArray API, weekends and RecurrenceRule through
// the Foundation overlay, under Darling.
import Foundation

// Unbuffered, so a crash still shows the last passing check.
setvbuf(stdout, nil, _IONBF, 0)

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

struct Item { var name: String; var size: Int? }
var items = [Item(name: "file10", size: 3), Item(name: "file2", size: nil), Item(name: "File1", size: 1)]

items.sort(using: KeyPathComparator(\Item.name, comparator: .localizedStandard))
check(items.map(\.name) == ["File1", "file2", "file10"], "localizedStandard sorts numerically and ignores case")
items.sort(using: KeyPathComparator(\Item.name, comparator: .localizedStandard, order: .reverse))
check(items.map(\.name) == ["file10", "file2", "File1"], "reverse order flips the comparison")

let bySize = KeyPathComparator(\Item.size, order: .reverse)
check(bySize.order == .reverse && bySize.keyPath == \Item.size, "comparator keeps key path and order")
items.sort(using: bySize)
check(items.map(\.size) == [3, 1, nil], "optional key path sorts nil last in reverse")
check(SortOrder.forward == .forward && SortOrder.forward != .reverse, "SortOrder equality")
check(String.StandardComparator.localized.compare("a", "B") == .orderedAscending, "localized compares case-insensitively first")

let en = Locale(identifier: "en_US")
check(["a", "b", "c"].formatted(.list(type: .and).locale(en)) == "a, b, and c", "and-list")
check(["a", "b"].formatted(.list(type: .or, width: .standard).locale(en)) == "a or b", "or-list")
check([1, 2].formatted(.list(memberStyle: .number, type: .and).locale(en)) == "1 and 2", "member style formats numbers")

var url = URL(string: "https://example.com/p?x=1")!
url.append(queryItems: [URLQueryItem(name: "q", value: "a b&c"), URLQueryItem(name: "flag", value: nil)])
check(url.absoluteString == "https://example.com/p?x=1&q=a%20b%26c&flag", "append(queryItems:) keeps and encodes")
check(URL(string: "https://example.com")!.appending(queryItems: []).absoluteString == "https://example.com",
      "no query items leaves the URL alone")

check(URL(filePath: "/tmp/dir/", directoryHint: .inferFromPath).hasDirectoryPath, "trailing slash infers a directory")
check(!URL(filePath: "/tmp/file").hasDirectoryPath, "no trailing slash is a file")
check(URL(filePath: "/tmp/x", directoryHint: .isDirectory).absoluteString == "file:///tmp/x/", "isDirectory adds a slash")
check(URL(filePath: "/", directoryHint: .checkFileSystem).hasDirectoryPath, "checkFileSystem finds a directory")
let base = URL(filePath: "/tmp/", directoryHint: .isDirectory)
check(URL(filePath: "a/b", relativeTo: base).path == "/tmp/a/b", "relative path resolves against the base")

let relative = URL(dataRepresentation: Data("sub/page".utf8), relativeTo: URL(string: "https://example.com/dir/"))
check(relative?.absoluteString == "https://example.com/dir/sub/page", "data representation relative to a base")
let absolute = URL(dataRepresentation: Data("../up".utf8), relativeTo: URL(string: "https://example.com/a/b/"),
                   isAbsolute: true)
check(absolute?.baseURL == nil && absolute?.absoluteString == "https://example.com/a/up", "isAbsolute resolves")
check(URL(dataRepresentation: Data(), relativeTo: nil) == nil, "empty data is no URL")

let bridged = URLQueryItem(name: "k", value: "v") as NSURLQueryItem
check(bridged.name == "k" && bridged.value == "v", "URLQueryItem bridges to NSURLQueryItem")
check((NSURLQueryItem(name: "n", value: nil) as URLQueryItem) == URLQueryItem(name: "n", value: nil), "and back")

let array = NSArray(objects: "a", 1, "c")
check(array.count() == 3 && array[0] as? String == "a" && array[1] as? Int == 1, "NSArray(objects:)")
check(NSMutableArray().count() == 0, "NSMutableArray() stays empty")

let path = NSTemporaryDirectory() + "foundation_sorting_url_calendar.txt"
FileManager.default.createFile(atPath: path, contents: nil)
let handle = NSFileHandle(fileDescriptor: open(path, O_WRONLY), closeOnDealloc: true)!
try handle.write(contentsOf: Data("ab".utf8))
try handle.write(contentsOf: [UInt8(0x63)])
handle.closeFile()
check(FileManager.default.contents(atPath: path) == Data("abc".utf8), "write(contentsOf:) writes each buffer")
try? FileManager.default.removeItem(atPath: path)
let readOnly = NSFileHandle(fileDescriptor: open("/etc/hosts", O_RDONLY), closeOnDealloc: true)!
check((try? readOnly.write(contentsOf: Data("x".utf8))) == nil, "writing a read-only handle throws")

let capacity = try URL(filePath: "/").resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
check(capacity.volumeAvailableCapacityForImportantUsage.map { $0 >= 0 } ?? true, "important-usage capacity reads")

check(Locale.Language(identifier: "en").script?.identifier == "Latn", "language script falls back to the likely script")
check(Locale.Language(identifier: "zh-Hant-TW").script?.identifier == "Hant", "explicit script")
check(Locale.Language(identifier: "pt-BR").region?.identifier == "BR", "language region")
check(Locale.Language(identifier: "fr").region == nil, "no region")

var gregorian = Calendar(identifier: .gregorian)
gregorian.timeZone = TimeZone(identifier: "UTC")!
func utc(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0) -> Date {
    gregorian.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: 0))!
}
// 2024-03-16 is a Saturday.
let weekend = DateInterval(start: utc(2024, 3, 16), end: utc(2024, 3, 18))
check(gregorian.dateIntervalOfWeekend(containing: utc(2024, 3, 16, 9)) == weekend, "Saturday is in the weekend")
check(gregorian.dateIntervalOfWeekend(containing: utc(2024, 3, 17, 23)) == weekend, "Sunday is in the weekend")
check(gregorian.dateIntervalOfWeekend(containing: utc(2024, 3, 15, 23)) == nil, "Friday is not")
check(gregorian.nextWeekend(startingAfter: utc(2024, 3, 13)) == weekend, "next weekend after a Wednesday")
check(gregorian.nextWeekend(startingAfter: utc(2024, 3, 16, 9))?.start == utc(2024, 3, 23), "next skips the current")
check(gregorian.nextWeekend(startingAfter: utc(2024, 3, 17), direction: .backward)?.start == utc(2024, 3, 9),
      "previous weekend")

let rule = Calendar.RecurrenceRule.weekly(calendar: gregorian, interval: 2, end: .afterOccurrences(3),
                                          weekdays: [.every(.monday), .nth(1, .friday)])
check(rule == rule && rule.end.occurrences == 3 && rule.interval == 2, "rule keeps its parts")
let decoded = try JSONDecoder().decode(Calendar.RecurrenceRule.self, from: JSONEncoder().encode(rule))
check(decoded == rule && Set([rule, decoded]).count == 1, "rule round-trips through Codable and hashes alike")

exit(failures == 0 ? 0 : 1)
