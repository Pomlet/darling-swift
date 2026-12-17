// INObject, INIntent, INIntentResponse and the resolution results of Intents, including subclasses as apps
// declare them for custom intents, under Darling.
import Foundation
import Intents

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

final class CalendarObject: INObject {}
final class ConfigurationIntent: INIntent {}
final class ConfigurationIntentResponse: INIntentResponse {}

let object = INObject(identifier: "id-1", display: "Work", pronunciationHint: "werk")
check(object.identifier == "id-1" && object.displayString == "Work" && object.pronunciationHint == "werk", "INObject keeps its strings")
check(object.spokenPhrase == "Work" && object.vocabularyIdentifier == "id-1", "INObject speaks its display string")
check(INObject(identifier: nil, display: "x").identifier == nil, "identifier is optional")

object.subtitleString = "Calendar"
let copied = object.copy() as! INObject
check(copied == object && copied.subtitleString == "Calendar", "a copy is equal and keeps the subtitle")
check(INObject(identifier: "id-2", display: "Work") != object, "a different identifier is not equal")

let archived = try NSKeyedArchiver.archivedData(withRootObject: object, requiringSecureCoding: true)
let restored = try NSKeyedUnarchiver.unarchivedObject(ofClass: INObject.self, from: archived)
check(restored == object && restored?.subtitleString == "Calendar", "INObject round-trips through secure coding")

let calendar = CalendarObject(identifier: "c", display: "Home")
check(calendar.displayString == "Home" && calendar is INObject, "INObject subclasses initialize")

let intent = ConfigurationIntent()
check(intent.identifier?.isEmpty == false, "an intent gets an identifier")
check(ConfigurationIntent().identifier != intent.identifier, "each intent gets its own identifier")
check((intent.copy() as! INIntent).identifier == intent.identifier, "a copy keeps the identifier")
intent.suggestedInvocationPhrase = "Show calendar"
check(intent.suggestedInvocationPhrase == "Show calendar", "suggestedInvocationPhrase round-trips")

let response = ConfigurationIntentResponse()
let activity = NSUserActivity(activityType: "com.example.view")
response.userActivity = activity
check(response.userActivity === activity && (response.copy() as! INIntentResponse).userActivity === activity,
      "INIntentResponse keeps its user activity")

check(INObjectResolutionResult.success(with: object).isKind(of: INObjectResolutionResult.self), "success")
check(INObjectResolutionResult.disambiguation(with: [object, calendar]) is INIntentResolutionResult, "disambiguation")
check(INObjectResolutionResult.confirmationRequired(with: nil) is INObjectResolutionResult, "confirmation")
check(INObjectResolutionResult.needsValue() is INObjectResolutionResult, "needsValue keeps the subclass")
check(INIntentResolutionResult.notRequired() !== INIntentResolutionResult.notRequired(), "results are distinct")

exit(failures == 0 ? 0 : 1)
