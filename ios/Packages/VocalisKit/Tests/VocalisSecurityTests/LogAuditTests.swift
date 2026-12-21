import Foundation
import Testing

@Suite("Log audit")
struct LogAuditTests {
  /// App and package production sources, but not tests or docs.
  private static let auditedDirectories = [
    "ios/Vocalis",
    "ios/Packages/VocalisKit/Sources",
  ]

  private func sources() throws -> [AuditedSource] {
    try SourceAudit.swiftSources(in: Self.auditedDirectories)
  }

  @Test func sourcesDoNotUsePrintOrRawUnifiedLogging() throws {
    let sources = try sources()
    #expect(!sources.isEmpty)
    for source in sources {
      for name in SourceAudit.forbiddenLoggingCalls {
        #expect(
          !SourceAudit.containsCall(name, in: source.text),
          "\(source.path) calls \(name)"
        )
      }
    }
  }

  @Test func logCategoriesUsedInCodeAreDeclaredInLogging() throws {
    let sources = try sources()
    let loggingPath = "ios/Vocalis/App/Logging.swift"
    let logging = try #require(sources.first { $0.path == loggingPath })
    let declared = SourceAudit.declaredLogCategories(in: logging.text)
    #expect(!declared.isEmpty)
    var callCount = 0
    for source in sources {
      for call in SourceAudit.logCalls(in: source.text) {
        callCount += 1
        #expect(
          declared.contains(call.category),
          "\(source.path) uses undeclared Log.\(call.category)"
        )
      }
    }
    #expect(callCount > 0)
  }

  @Test func loggerIsOnlyConstructedInLogging() throws {
    let loggingPath = "ios/Vocalis/App/Logging.swift"
    for source in try sources() where source.path != loggingPath {
      #expect(
        !source.text.contains("Logger("),
        "\(source.path) constructs a Logger directly"
      )
    }
  }

  @Test func everyLogCallIsAContentFreeStringLiteral() throws {
    var interpolationCount = 0
    for source in try sources() {
      for call in SourceAudit.logCalls(in: source.text) {
        #expect(
          SourceAudit.isSingleStringLiteralArgument(call.text),
          "\(source.path) logs a non-literal argument: \(call.text)"
        )
        for interpolation in SourceAudit.interpolations(in: call.text) {
          interpolationCount += 1
          #expect(
            interpolation.contains("privacy: .public"),
            "\(source.path) logs a value without privacy: .public: \(interpolation)"
          )
          let expression =
            interpolation.split(separator: ",").first.map(String.init) ?? interpolation
          for token in SourceAudit.forbiddenContentTokens {
            #expect(
              !expression.lowercased().contains(token),
              "\(source.path) logs possible content '\(token)': \(interpolation)"
            )
          }
        }
      }
    }
    #expect(interpolationCount > 0)
  }
}
