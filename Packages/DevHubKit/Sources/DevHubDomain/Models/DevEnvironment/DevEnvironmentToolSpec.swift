import Foundation

package struct DevEnvironmentToolSpec: Hashable, Sendable {
    package var group: DevEnvironmentToolGroup
    package var tool: DoctorTool

    package init(group: DevEnvironmentToolGroup, tool: DoctorTool) {
        self.group = group
        self.tool = tool
    }

    package var name: String {
        tool.name
    }
}
