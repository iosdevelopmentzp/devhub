import Foundation
import DevHubDomain

@MainActor
protocol AILaunchFavoritesLookup: AnyObject {
    var favoriteIDs: Set<AISession.ID> { get }
}
