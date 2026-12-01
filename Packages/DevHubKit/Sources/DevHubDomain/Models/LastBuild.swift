import Foundation

package struct LastBuild: Hashable, Sendable {
    package let product: BuildProduct
    package let builtAt: Date

    package init(product: BuildProduct, builtAt: Date) {
        self.product = product
        self.builtAt = builtAt
    }
}
