import Testing
import VocalisContracts
import VocalisDesignSystem
import VocalisFeatures
import VocalisTestSupport

@MainActor
@Suite("StatusBannerContent")
struct StatusBannerContentTests {
  private let english = ShellStrings(localeIdentifier: "en")
  private let portuguese = ShellStrings(localeIdentifier: "pt-BR")

  private func content(
    _ severity: StatusSeverity, key: String? = nil, canRetry: Bool = false,
    strings: ShellStrings? = nil
  ) -> StatusBannerContent {
    StatusBannerContent(
      message: StatusMessage(
        severity: severity, messageKey: key ?? ShellStringKey.genericMessage(severity)),
      canRetry: canRetry,
      strings: strings ?? english)
  }

  @Test(arguments: StatusSeverity.allCases)
  func everySeverityHasIconLabelAndText(severity: StatusSeverity) {
    let content = content(severity)
    let style = VocalisStatusStyle.style(for: severity)
    #expect(content.severity == severity)
    #expect(content.symbolName == style.symbolName)
    #expect(!content.symbolName.isEmpty)
    #expect(content.color == style.color)
    #expect(content.severityLabel == english.severityLabel(for: severity))
    #expect(!content.severityLabel.isEmpty)
    #expect(!content.text.isEmpty)
  }

  @Test func severitiesUseDistinctIconsAndLabels() {
    let all = StatusSeverity.allCases.map { content($0) }
    #expect(Set(all.map(\.symbolName)).count == all.count)
    #expect(Set(all.map(\.severityLabel)).count == all.count)
  }

  @Test(arguments: StatusSeverity.allCases)
  func accessibilityLabelNamesSeverityThenText(severity: StatusSeverity) {
    let content = content(severity)
    #expect(content.accessibilityLabel == "\(content.severityLabel). \(content.text)")
    #expect(content.announcement == content.accessibilityLabel)
  }

  @Test func errorMessageResolvesFromKey() {
    let content = content(.error, key: "shell.status.generic.unavailable")
    #expect(content.text == english.string(ShellStringKey.unavailable))
  }

  @Test func unknownKeyFallsBackToGenericMessageOfSameSeverity() {
    let content = content(.warning, key: "status.does.not.exist")
    #expect(content.text == english.string(ShellStringKey.genericMessage(.warning)))
    #expect(!content.text.contains("status.does.not.exist"))
  }

  @Test func retryVisibilityFollowsCanRetry() {
    #expect(content(.error, canRetry: true).showsRetry)
    #expect(!content(.error, canRetry: false).showsRetry)
  }

  @Test func actionTextComesFromShellStrings() {
    let content = content(.error, canRetry: true)
    #expect(content.dismissLabel == english.string(ShellStringKey.dismissAction))
    #expect(content.dismissHint == english.string(ShellStringKey.dismissHint))
    #expect(content.retryLabel == english.string(ShellStringKey.retryAction))
    #expect(content.retryHint == english.string(ShellStringKey.retryHint))
  }

  @Test func contentFollowsLocale() {
    let en = content(.error, strings: english)
    let pt = content(.error, strings: portuguese)
    #expect(pt.severityLabel == "Erro")
    #expect(pt.text != en.text)
    #expect(pt.dismissLabel != en.dismissLabel)
  }

  @Test func messageIDIsCarriedSoRepeatedMessagesReannounce() {
    let first = StatusMessage(severity: .info, messageKey: ShellStringKey.unavailable)
    let second = StatusMessage(severity: .info, messageKey: ShellStringKey.unavailable)
    let a = StatusBannerContent(message: first, canRetry: false, strings: english)
    let b = StatusBannerContent(message: second, canRetry: false, strings: english)
    #expect(a.messageID == first.id)
    #expect(a.messageID != b.messageID)
  }

  @Test func identifiersAreDistinct() {
    let ids = [
      StatusBannerIdentifier.banner, StatusBannerIdentifier.message,
      StatusBannerIdentifier.dismiss, StatusBannerIdentifier.retry,
    ]
    #expect(Set(ids).count == ids.count)
  }
}

@MainActor
@Suite("StatusBannerBinding")
struct StatusBannerBindingTests {
  private let english = ShellStrings(localeIdentifier: "en")

  private func binding(_ presenter: FakeStatusPresenter) -> StatusBannerBinding {
    StatusBannerBinding(presenter: presenter, strings: english)
  }

  private func message(_ severity: StatusSeverity = .error) -> StatusMessage {
    StatusMessage(severity: severity, messageKey: ShellStringKey.unavailable)
  }

  @Test func noMessageMeansNoContent() {
    #expect(binding(FakeStatusPresenter()).content == nil)
  }

  @Test func presentedMessageMapsToContentWithoutRetry() {
    let presenter = FakeStatusPresenter()
    let shown = message(.success)
    presenter.present(shown)
    let content = binding(presenter).content
    #expect(content?.messageID == shown.id)
    #expect(content?.severity == .success)
    #expect(content?.showsRetry == false)
  }

  @Test func contentShowsRetryWhenPresenterOffersIt() {
    let presenter = FakeStatusPresenter()
    presenter.present(message(), retry: {})
    #expect(binding(presenter).content?.showsRetry == true)
  }

  @Test func dismissHidesCurrentMessage() {
    let presenter = FakeStatusPresenter()
    let shown = message(.info)
    presenter.present(shown)
    binding(presenter).dismiss(messageID: shown.id)
    #expect(binding(presenter).content == nil)
    #expect(presenter.dismissedMessageIDs == [shown.id])
  }

  @Test func retryRunsActionOnceAndHidesMessage() {
    let presenter = FakeStatusPresenter()
    var runs = 0
    let shown = message()
    presenter.present(shown, retry: { runs += 1 })
    binding(presenter).retry(messageID: shown.id)
    #expect(runs == 1)
    #expect(binding(presenter).content == nil)
    #expect(presenter.retriedMessageIDs == [shown.id])
  }

  @Test func retryCanPresentFollowUpMessage() {
    let presenter = FakeStatusPresenter()
    let failed = message()
    let followUp = message(.success)
    presenter.present(failed, retry: { presenter.present(followUp) })
    binding(presenter).retry(messageID: failed.id)
    #expect(binding(presenter).content?.messageID == followUp.id)
    #expect(binding(presenter).content?.severity == .success)
  }

  @Test func staleDismissDoesNotHideReplacementMessage() {
    let presenter = FakeStatusPresenter()
    let old = message(.warning)
    let replacement = message(.error)
    presenter.present(old)
    presenter.present(replacement)
    binding(presenter).dismiss(messageID: old.id)
    #expect(binding(presenter).content?.messageID == replacement.id)
    #expect(presenter.dismissedMessageIDs.isEmpty)
  }

  @Test func staleRetryDoesNotRunReplacementRetryAction() {
    let presenter = FakeStatusPresenter()
    var oldRuns = 0
    var newRuns = 0
    let old = message(.error)
    let replacement = message(.error)
    presenter.present(old, retry: { oldRuns += 1 })
    presenter.present(replacement, retry: { newRuns += 1 })
    binding(presenter).retry(messageID: old.id)
    #expect(oldRuns == 0)
    #expect(newRuns == 0)
    #expect(binding(presenter).content?.messageID == replacement.id)
    #expect(presenter.retriedMessageIDs.isEmpty)
  }

  @Test func staleRetryDoesNothingWhenReplacementOffersNoRetry() {
    let presenter = FakeStatusPresenter()
    var runs = 0
    let old = message(.error)
    let replacement = message(.info)
    presenter.present(old, retry: { runs += 1 })
    presenter.present(replacement)
    binding(presenter).retry(messageID: old.id)
    #expect(runs == 0)
    #expect(binding(presenter).content?.messageID == replacement.id)
  }

  @Test func retryAfterDismissDoesNothing() {
    let presenter = FakeStatusPresenter()
    var runs = 0
    let shown = message()
    presenter.present(shown, retry: { runs += 1 })
    binding(presenter).dismiss(messageID: shown.id)
    binding(presenter).retry(messageID: shown.id)
    #expect(runs == 0)
    #expect(presenter.retriedMessageIDs.isEmpty)
  }

  @Test func replacementMessageChangesContentID() {
    let presenter = FakeStatusPresenter()
    let first = message(.warning)
    let second = message(.warning)
    presenter.present(first)
    let firstID = binding(presenter).content?.messageID
    presenter.present(second)
    #expect(firstID == first.id)
    #expect(binding(presenter).content?.messageID == second.id)
  }
}
