import Foundation
import DevHubDomain

enum GlabAccountEmailsParser {
    private struct UserDTO: Decodable {
        let email: String?
        let commitEmail: String?
        let publicEmail: String?

        enum CodingKeys: String, CodingKey {
            case email
            case commitEmail = "commit_email"
            case publicEmail = "public_email"
        }
    }

    static func emails(from data: Data) throws -> [String] {
        guard let user = try? JSONDecoder().decode(UserDTO.self, from: data) else {
            throw PullRequestError.command("glab returned an unexpected user.")
        }
        return [user.email, user.commitEmail, user.publicEmail].compactMap { $0 }.filter { $0.isEmpty == false }
    }
}
