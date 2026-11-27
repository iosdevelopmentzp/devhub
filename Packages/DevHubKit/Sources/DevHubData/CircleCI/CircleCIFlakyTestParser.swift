import Foundation
import DevHubDomain

enum CircleCIFlakyTestParser {
    private struct Page: Decodable {
        enum CodingKeys: String, CodingKey {
            case tests = "flaky-tests"
            case actualTests = "flaky_tests"
        }

        let tests: [FlakyTest]

        init(from decoder: any Decoder) throws {
            let fields = try decoder.container(keyedBy: CodingKeys.self)
            tests = try fields.decodeIfPresent([FlakyTest].self, forKey: .actualTests)
                ?? fields.decode([FlakyTest].self, forKey: .tests)
        }
    }

    private struct FlakyTest: Decodable {
        enum CodingKeys: String, CodingKey {
            case classname
            case name = "test-name"
            case jobName = "job-name"
            case workflowName = "workflow-name"
            case timesFlaked = "times-flaked"
            case actualName = "test_name"
            case actualJobName = "job_name"
            case actualWorkflowName = "workflow_name"
            case actualTimesFlaked = "times_flaked"
        }

        let classname: String?
        let name: String?
        let jobName: String?
        let workflowName: String?
        let timesFlaked: Int?

        init(from decoder: any Decoder) throws {
            let fields = try decoder.container(keyedBy: CodingKeys.self)
            classname = try fields.decodeIfPresent(String.self, forKey: .classname)
            name = try fields.decodeIfPresent(String.self, forKey: .actualName) ?? fields.decodeIfPresent(String.self, forKey: .name)
            jobName = try fields.decodeIfPresent(String.self, forKey: .actualJobName) ?? fields.decodeIfPresent(String.self, forKey: .jobName)
            workflowName = try fields.decodeIfPresent(String.self, forKey: .actualWorkflowName) ?? fields.decodeIfPresent(String.self, forKey: .workflowName)
            timesFlaked = try fields.decodeIfPresent(Int.self, forKey: .actualTimesFlaked) ?? fields.decodeIfPresent(Int.self, forKey: .timesFlaked)
        }
    }

    static func tests(from data: Data) throws -> [CIFlakyTest] {
        let page: Page
        do {
            page = try JSONDecoder().decode(Page.self, from: data)
        } catch {
            throw CIError.command("Cannot read the flaky tests of circleci: \(error.localizedDescription)")
        }
        return page.tests.compactMap(test)
    }

    private static func test(_ dto: FlakyTest) -> CIFlakyTest? {
        guard let name = dto.name, name.isEmpty == false else { return nil }
        return CIFlakyTest(
            className: dto.classname ?? "",
            name: name,
            jobName: dto.jobName,
            workflowName: dto.workflowName,
            timesFlaked: dto.timesFlaked ?? 0
        )
    }
}
