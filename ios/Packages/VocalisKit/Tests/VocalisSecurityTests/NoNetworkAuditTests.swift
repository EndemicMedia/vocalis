import Foundation
import Testing

@Suite("No-network audit")
struct NoNetworkAuditTests {
  /// App and package production sources, but not tests or docs.
  private static let auditedDirectories = [
    "ios/Vocalis",
    "ios/Packages/VocalisKit/Sources",
  ]

  @Test func appAndPackageSourcesUseNoNetworkAPIs() throws {
    let sources = try SourceAudit.swiftSources(in: Self.auditedDirectories)
    #expect(!sources.isEmpty)
    for source in sources {
      for token in SourceAudit.forbiddenNetworkTokens {
        #expect(!source.text.contains(token), "\(source.path) uses \(token)")
      }
    }
  }

  @Test func infoPlistDeclaresNoNetworkException() throws {
    let url = SourceAudit.repositoryRoot
      .appending(path: "ios/Vocalis/Resources/Info.plist", directoryHint: .notDirectory)
    let text = try String(contentsOf: url, encoding: .utf8)
    for token in SourceAudit.forbiddenInfoPlistTokens {
      #expect(!text.contains(token), "Info.plist declares \(token)")
    }
  }

  @Test func projectDeclaresNoOutboundEntitlements() throws {
    let projectURL = SourceAudit.repositoryRoot
      .appending(path: "ios/project.yml", directoryHint: .notDirectory)
    let project = try String(contentsOf: projectURL, encoding: .utf8)
    for token in SourceAudit.forbiddenEntitlementTokens {
      #expect(!project.contains(token), "project.yml declares \(token)")
    }
    let entitlements = try SourceAudit.textFiles(withExtension: "entitlements", in: ["ios"])
    for file in entitlements {
      for token in SourceAudit.forbiddenEntitlementTokens {
        #expect(!file.text.contains(token), "\(file.path) declares \(token)")
      }
    }
  }
}
