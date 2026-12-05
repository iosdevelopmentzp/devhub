import Foundation
import DevHubDomain
import DevHubUI

@MainActor
protocol CheckoutContext: AnyObject {
    var checkoutPath: String { get }
    var currentBranch: String? { get }
    var currentUpstream: String? { get }
    var baseName: String { get }
    var baseRef: String { get }
    var gitSettings: GitSettings { get }
    var webURL: URL? { get }
    var isClean: Bool? { get }
}
