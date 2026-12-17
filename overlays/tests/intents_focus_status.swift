// INFocusStatus.isFocused from the Intents overlay, under Darling.
import Foundation
import Intents

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

check(INFocusStatus(isFocused: nil).isFocused == nil, "nil NSNumber is nil")
check(INFocusStatus(isFocused: true).isFocused == true, "YES is true")
check(INFocusStatus(isFocused: false).isFocused == false, "NO is false")
check(INFocusStatusCenter.default.focusStatus.isFocused == nil, "unauthorized app reads nil")

exit(failures == 0 ? 0 : 1)
