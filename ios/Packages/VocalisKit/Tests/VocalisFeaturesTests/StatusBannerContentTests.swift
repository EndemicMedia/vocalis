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
@Suite("StatusBanner presenter wiring")
struct StatusBannerWiringTests {
  private let english = ShellStrings(localeIdentifier: "en")

  /// Builds content the way `StatusBannerHost` does.
  private func hostContent(_ presenter: any StatusPresenter) -> StatusBannerContent? {
    presenter.currentMessage.map {
      StatusBannerContent(message: $0, canRetry: presenter.canRetry, strings: english)
    }
  }

  @Test func noMessageMeansNoBanner() {
    let presenter = FakeStatusPresenter()
    #expect(hostContent(presenter) == nil)
  }

  @Test func presentedMessageMapsToContentWithoutRetry() {
    let presenter = FakeStatusPresenter()
    let message = StatusMessage(severity: .success, messageKey: ShellStringKey.unavailable)
    presenter.present(message)
    let content = hostContent(presenter)
    #expect(content?.messageID == message.id)
    #expect(content?.severity == .success)
    #expect(content?.showsRetry == false)
  }

  @Test func dismissCallbackHidesBanner() {
    let presenter = FakeStatusPresenter()
    let message = StatusMessage(severity: .info, messageKey: ShellStringKey.unavailable)
    presenter.present(message)
    let onDismiss: () -> Void = { presenter.dismiss() }
    onDismiss()
    #expect(hostContent(presenter) == nil)
    #expect(presenter.dismissedMessageIDs == [message.id])
  }

  @Test func retryCallbackRunsActionOnceAndHidesBanner() {
    let presenter = FakeStatusPresenter()
    var runs = 0
    let message = StatusMessage(severity: .error, messageKey: ShellStringKey.unavailable)
    presenter.present(message, retry: { runs += 1 })
    #expect(hostContent(presenter)?.showsRetry == true)
    let onRetry: () -> Void = { presenter.retry() }
    onRetry()
    #expect(runs == 1)
    #expect(hostContent(presenter) == nil)
    #expect(presenter.retriedMessageIDs == [message.id])
  }

  @Test func retryCanPresentFollowUpMessage() {
    let presenter = FakeStatusPresenter()
    let followUp = StatusMessage(severity: .success, messageKey: ShellStringKey.unavailable)
    presenter.present(
      StatusMessage(severity: .error, messageKey: ShellStringKey.unavailable),
      retry: { presenter.present(followUp) })
    presenter.retry()
    let content = hostContent(presenter)
    #expect(content?.messageID == followUp.id)
    #expect(content?.severity == .success)
  }

  @Test func newMessageReplacesOldAndChangesID() {
    let presenter = FakeStatusPresenter()
    let first = StatusMessage(severity: .warning, messageKey: ShellStringKey.unavailable)
    let second = StatusMessage(severity: .error, messageKey: ShellStringKey.unavailable)
    presenter.present(first)
    let firstID = hostContent(presenter)?.messageID
    presenter.present(second)
    let secondID = hostContent(presenter)?.messageID
    #expect(firstID == first.id)
    #expect(secondID == second.id)
  }
}
