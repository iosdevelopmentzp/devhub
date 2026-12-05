import SwiftUI

package enum Motion {
    package static let fast = Animation.snappy(duration: 0.15)
    package static let fold = Animation.snappy(duration: 0.18)
    package static let standard = Animation.snappy(duration: 0.22)
    package static let pulse = Animation.easeInOut(duration: 0.9)
}
