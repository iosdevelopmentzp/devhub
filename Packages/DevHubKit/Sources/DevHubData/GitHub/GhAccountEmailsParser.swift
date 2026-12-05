import Foundation
import DevHubDomain

enum GhAccountEmailsParser {
    private struct UserDTO: Decodable {
        let id: Int?
        let login: String?
        let email: String?
    }

    static func emails(from data: Data) throws -> [String] {
        guard let user = try? JSONDecoder().decode(UserDTO.self, from: data) else {
            throw PullRequestError.command("gh returned an unexpected user.")
        }
        var emails = [user.email].compactMap { $0 }
        if let login = user.login, login.isEmpty == false {
            if let id = user.id {
                emails.append("\(id)+\(login)@users.noreply.github.com")
            }
            emails.append("\(login)@users.noreply.github.com")
        }
        return emails
    }
}
