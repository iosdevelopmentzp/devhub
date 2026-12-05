#if DEBUG
import Foundation

package extension PresentationAssembly {
    func debugTurnOnClipboard() async {
        await clipboard.turnOn()
    }
}
#endif
