import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct SimctlDeviceDataParserTests {
    @Test func availableDevicesOverTheMinimumBecomeItemsTheLargestFirst() throws {
        let items = try SimctlDeviceDataParser.items(from: Data(DiskCleanupFixture.deviceData.utf8), minimumSize: 1000)

        #expect(items.map(\.id) == ["simulatorData:BBBB", "simulatorData:AAAA"])
        #expect(items.allSatisfy { $0.kind == .simulatorData })
        #expect(items[1].name == "iPhone 17")
        #expect(items[1].detail == "iOS 26.4")
        #expect(items[1].size == 4000)
        #expect(items[1].deviceID == "AAAA")
        #expect(items[1].paths == ["/Users/alex/Library/Developer/CoreSimulator/Devices/AAAA/data"])
        #expect(items[1].lastUsed != nil)
        #expect(items[1].isInUse == false)
    }

    @Test func aBootedDeviceIsInUse() throws {
        let items = try SimctlDeviceDataParser.items(from: Data(DiskCleanupFixture.deviceData.utf8), minimumSize: 1000)

        #expect(items[0].name == "iPhone 17 Pro")
        #expect(items[0].isInUse)
        #expect(items[0].lastUsed == nil)
    }

    @Test func theRuntimeNameComesFromItsIdentifier() {
        #expect(SimctlDeviceDataParser.runtimeName("com.apple.CoreSimulator.SimRuntime.iOS-26-4") == "iOS 26.4")
        #expect(SimctlDeviceDataParser.runtimeName("com.apple.CoreSimulator.SimRuntime.watchOS-11-0") == "watchOS 11.0")
        #expect(SimctlDeviceDataParser.runtimeName("custom") == "custom")
    }

    @Test func noDevicesGiveNoItems() throws {
        #expect(try SimctlDeviceDataParser.items(from: Data(DiskCleanupFixture.noUnavailableDevices.utf8), minimumSize: 0).isEmpty)
    }

    @Test func aBrokenAnswerThrows() {
        #expect(throws: DiskCleanupError.self) {
            try SimctlDeviceDataParser.items(from: Data("[]".utf8), minimumSize: 0)
        }
    }
}
