import Foundation

extension PresentationAssembly {
    package func prepareForQuit() {
        simulatorQA.stopAllRecordings()
    }

    package func finishBeforeQuit() async {
        await clipboard.shutdown()
    }
}
