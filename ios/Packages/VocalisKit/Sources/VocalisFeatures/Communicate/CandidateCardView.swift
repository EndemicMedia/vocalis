import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// One candidate card: the text, its authorship as icon plus text, and the
/// speak, edit and save actions (V4-T08).
///
/// Authorship is never color-only: a sparkles icon with "Suggested by AI", or
/// a pencil with "Edited by you", is always shown (FR-096, NFR-054). The card
/// text follows Dynamic Type without a line limit, and every action is at
/// least 44 pt with Speak at the 56 pt primary size (FR-092).
struct CandidateCardView: View {
  let candidate: Candidate
  let strings: ExpansionStrings
  let isSpeaking: Bool
  let isSaved: Bool
  let onSpeak: () -> Void
  let onEdit: () -> Void
  let onSave: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      Text(verbatim: candidate.text)
        .vocalisFont(.communication)
        .vocalisForeground(.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
        .textSelection(.enabled)
        .accessibilityIdentifier(ExpansionAccessibilityID.candidateText(id: candidate.id))

      authorshipBadge

      if isSpeaking {
        Label {
          Text(verbatim: strings.speakingLabel)
        } icon: {
          Image(systemName: "speaker.wave.2.fill")
            .accessibilityHidden(true)
        }
        .vocalisFont(.callout)
        .vocalisForeground(.primary)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: strings.speakingLabel))
      }

      actions
    }
    .vocalisPadding(VocalisSpacing.m)
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisBackground(.surface)
    .overlay(
      RoundedRectangle(cornerRadius: VocalisRadius.large, style: .continuous)
        .stroke(VocalisColor.border.color, lineWidth: VocalisBorderWidth.standard)
    )
    .vocalisCornerRadius(VocalisRadius.large)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(ExpansionAccessibilityID.candidate(id: candidate.id))
  }

  private var authorshipBadge: some View {
    Label {
      Text(verbatim: strings.authorshipLabel(for: candidate))
    } icon: {
      Image(systemName: strings.authorshipSymbolName(for: candidate))
        .accessibilityHidden(true)
    }
    .vocalisFont(.footnote)
    .vocalisForeground(candidate.isUserAuthored ? .primary : .statusInfo)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(Text(verbatim: strings.authorshipLabel(for: candidate)))
    .accessibilityIdentifier(ExpansionAccessibilityID.candidateAuthorship(id: candidate.id))
  }

  private var actions: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: VocalisSpacing.s) {
        speakButton
        copyButton
        editButton
        saveButton
      }
      VStack(alignment: .leading, spacing: VocalisSpacing.s) {
        speakButton
        copyButton
        editButton
        saveButton
      }
    }
  }

  private var copyButton: some View {
    CopySentenceButton(
      text: candidate.text,
      identifier: ExpansionAccessibilityID.candidate(id: candidate.id) + "-copy"
    )
    .buttonStyle(.bordered)
  }

  private var speakButton: some View {
    Button(action: onSpeak) {
      Label {
        Text(verbatim: strings.speakAction)
      } icon: {
        Image(systemName: "speaker.wave.2")
          .accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .frame(maxWidth: .infinity)
      .vocalisTouchTarget(primary: true)
    }
    .buttonStyle(.borderedProminent)
    .accessibilityLabel(Text(verbatim: strings.speakAction))
    .accessibilityHint(Text(verbatim: strings.speakHint))
    .accessibilityIdentifier(ExpansionAccessibilityID.candidateSpeak(id: candidate.id))
  }

  private var editButton: some View {
    Button(action: onEdit) {
      Label {
        Text(verbatim: strings.editAction)
      } icon: {
        Image(systemName: "pencil")
          .accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .vocalisTouchTarget()
    }
    .buttonStyle(.bordered)
    .accessibilityLabel(Text(verbatim: strings.editAction))
    .accessibilityHint(Text(verbatim: strings.editHint))
    .accessibilityIdentifier(ExpansionAccessibilityID.candidateEdit(id: candidate.id))
  }

  private var saveButton: some View {
    Button(action: onSave) {
      Label {
        Text(verbatim: isSaved ? strings.savedLabel : strings.saveAction)
      } icon: {
        Image(systemName: isSaved ? "checkmark" : "square.and.arrow.down")
          .accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .vocalisTouchTarget()
    }
    .buttonStyle(.bordered)
    .disabled(isSaved)
    .accessibilityLabel(Text(verbatim: isSaved ? strings.savedLabel : strings.saveAction))
    .accessibilityHint(Text(verbatim: strings.saveHint))
    .accessibilityIdentifier(ExpansionAccessibilityID.candidateSave(id: candidate.id))
  }
}
