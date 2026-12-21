import Testing

@Suite("Source audit scanner")
struct SourceAuditTests {
  @Test func callScanFindsCallsAtIdentifierBoundaries() {
    #expect(SourceAudit.containsCall("print", in: #"print("x")"#))
    #expect(!SourceAudit.containsCall("print", in: #"myprint("x")"#))
    #expect(!SourceAudit.containsCall("print", in: #"print"#))
  }

  @Test func logCallScanExtractsCategoryLevelAndFullText() {
    let call = #"Log.persistence.fault("open failed")"#

    let calls = SourceAudit.logCalls(in: call)

    #expect(calls.count == 1)
    #expect(calls.first?.category == "persistence")
    #expect(calls.first?.level == "fault")
    #expect(calls.first?.text == call)
  }

  @Test func interpolationScanReturnsExpressions() {
    let call = #"Log.ui.info("count=\(count, privacy: .public)")"#

    #expect(SourceAudit.interpolations(in: call) == ["count, privacy: .public"])
  }

  @Test func literalArgumentCheckRejectsVariablesAndConcatenation() {
    #expect(SourceAudit.isSingleStringLiteralArgument(#"Log.ui.info("ok")"#))
    #expect(
      SourceAudit.isSingleStringLiteralArgument(
        #"Log.ui.info("count=\(count, privacy: .public)")"#
      )
    )
    #expect(!SourceAudit.isSingleStringLiteralArgument(#"Log.ui.info(message)"#))
    #expect(!SourceAudit.isSingleStringLiteralArgument(#"Log.ui.info("a" + text)"#))
  }

  @Test func declaredCategoriesComeFromLoggerDeclarations() {
    let source = """
      static let app = logger(.app)
      static let modelManager = logger(.modelManager)
      static let subsystem = "x"
      """

    #expect(SourceAudit.declaredLogCategories(in: source) == ["app", "modelManager"])
  }
}
