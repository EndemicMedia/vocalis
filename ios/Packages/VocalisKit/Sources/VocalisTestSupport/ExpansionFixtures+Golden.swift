#if DEBUG
  import VocalisContracts

  // Shared builder for the extended golden corpus (V4-T13). The items live in
  // `ExpansionFixtures+GoldenEnglish.swift` and
  // `ExpansionFixtures+GoldenPortuguese.swift`.

  extension ExpansionFixtures {
    /// Builds one extended golden fixture with the same schema as the core ones.
    ///
    /// Candidate ids come from `serial`, which is written out per item so that
    /// reordering or inserting items never renumbers existing ones. English
    /// serials start at 1001 and pt-BR serials at 2001.
    static func golden(
      _ id: String,
      _ category: ExpansionFragmentCategory,
      _ language: LanguageTag,
      _ serial: Int,
      _ fragment: String,
      _ texts: [String],
      numbers: [String],
      names: [String],
      negation: Bool,
      style: ExpansionStyle?
    ) -> ExpansionFragmentFixture {
      ExpansionFragmentFixture(
        id: id,
        category: category,
        language: language,
        fragment: fragment,
        style: style,
        maxCandidates: texts.count,
        llmScenario: texts.count == 3 ? "valid-three" : "valid-two",
        expectation: ExpansionExpectation(
          candidateCount: texts.count,
          preservesNumbers: numbers,
          preservesProperNouns: names,
          preservesNegation: negation,
          isPartial: false,
          maxCharacters: category == .urgent ? 80 : 140
        ),
        candidates: texts.enumerated().map { index, text in
          let suffix = String(serial * 10 + index + 1)
          let padding = String(repeating: "0", count: 12 - suffix.count)
          return ExpansionCandidateFixture(
            id: "00000000-0000-0000-0000-" + padding + suffix,
            text: text,
            isValid: true,
            isUserAuthored: false,
            expectedVerdict: .accepted
          )
        }
      )
    }
  }
#endif
