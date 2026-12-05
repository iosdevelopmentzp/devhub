import SwiftUI
import DevHubDomain
import DevHubUI

struct NetworkRequestDetail: View {
    @Environment(Toaster.self) private var toaster

    let model: NetworkRequestDetailModel
    let onMockThis: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            summary
            if model.graphQLOperations.isEmpty == false {
                graphQLCard
            }
            if let variables = model.graphQLVariables {
                bodyCard("GraphQL variables", systemImage: "curlybraces", text: variables)
            }
            if let requestBody = model.requestBody {
                bodyCard("Request body", systemImage: "arrow.up.doc", text: requestBody)
            }
            if let responseBody = model.responseBody {
                bodyCard("Response body", systemImage: "arrow.down.doc", text: responseBody)
            }
            if model.requestHeaders.isEmpty == false {
                headersCard("Request headers", model.requestHeaders)
            }
            if model.headers.isEmpty == false {
                headersCard("Response headers", model.headers)
            }
        }
        .padding(.leading, Space.gutter + NetworkRequestRow.methodWidth + Space.s)
        .padding(.trailing, Space.gutter)
        .padding(.vertical, Space.m)
        .background(Theme.base)
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(model.url)
                .font(Typo.mono)
                .textSelection(.enabled)
                .copyOnClick(model.url, label: "URL")
            HStack(spacing: Space.s) {
                Text(model.statusLine)
                    .font(Typo.label.weight(.semibold))
                    .foregroundStyle(model.statusTint.color)
                Spacer(minLength: Space.s)
                Button("Copy as cURL", systemImage: "terminal") {
                    toaster.copy(model.curl, label: "cURL command")
                }
                .fixedSize()
                .hint("Copy a curl command for this request. The command has no request headers, so add the token by hand.")
                Button("Copy Response Body", systemImage: "doc.on.doc") {
                    toaster.copy(model.rawResponseBody, label: "response body")
                }
                .fixedSize()
                .disabled(model.canCopyResponseBody == false)
                if let onMockThis {
                    Button("Mock This", systemImage: "theatermasks", action: onMockThis)
                        .fixedSize()
                        .disabled(model.canMock == false)
                        .hint("Add a rule to the current mock set that answers this method and path (and GraphQL operation) with this status and body. The rule opens in the editor.")
                }
            }
            .controlSize(.small)
            if let sourceNote = model.sourceNote {
                Text(sourceNote)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
            }
            if let error = model.error {
                Text(error)
                    .font(Typo.meta)
                    .foregroundStyle(Tint.red.color)
                    .textSelection(.enabled)
            }
        }
    }

    private var graphQLCard: some View {
        SectionCard("GraphQL", systemImage: "point.3.connected.trianglepath.dotted") {
            VStack(alignment: .leading, spacing: Space.xs) {
                ForEach(model.graphQLOperations, id: \.self) { operation in
                    Text(operation)
                        .font(Typo.mono)
                        .textSelection(.enabled)
                }
                ForEach(model.graphQLErrors, id: \.self) { error in
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(Typo.meta)
                        .foregroundStyle(Tint.red.color)
                        .textSelection(.enabled)
                }
            }
        }
    }

    private func bodyCard(_ title: String, systemImage: String, text: String) -> some View {
        SectionCard(title, systemImage: systemImage) {
            Text(text)
                .font(Typo.mono)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func headersCard(_ title: String, _ headers: [HTTPHeader]) -> some View {
        SectionCard(title, systemImage: "list.bullet", count: String(headers.count), isExpanded: nil) {
            VStack(alignment: .leading, spacing: Space.xs) {
                ForEach(Array(headers.enumerated()), id: \.offset) { _, header in
                    HStack(alignment: .firstTextBaseline, spacing: Space.xs + 2) {
                        Text(header.name)
                            .font(Typo.mono.weight(.semibold))
                            .fixedSize()
                        Text(header.value)
                            .font(Typo.mono)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }
    }
}

#Preview {
    NetworkRequestDetail(model: .preview, onMockThis: {})
        .previewEnvironment()
        .frame(width: 720)
}
