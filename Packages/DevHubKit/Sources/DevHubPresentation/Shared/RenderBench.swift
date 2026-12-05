import Foundation
import QuartzCore

enum RenderBench {
    #if DEBUG
    static var mapperCalls = 0
    static var mapperSeconds = 0.0

    static func reset() {
        mapperCalls = 0
        mapperSeconds = 0
    }
    #endif

    static func measureMapper<Value>(_ work: () -> Value) -> Value {
        #if DEBUG
        let start = CACurrentMediaTime()
        let value = work()
        mapperCalls += 1
        mapperSeconds += CACurrentMediaTime() - start
        return value
        #else
        work()
        #endif
    }
}
