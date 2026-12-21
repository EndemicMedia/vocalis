import SwiftUI
import VocalisDesignSystem

/// Edit-before-speaking sheet of one candidate (V4-T08).
///
/// The draft stays local to the sheet binding until the view model validates
/// it, so a cancelled or invalid edit never changes the candidate. Saving an
/// empty or too long draft keeps the sheet open with the content-free error.
struct CandidateEditorSheet: View {
  @Binding var text: String

  let errorText: String?
  let strings: ExpansionStrings
  let onSave: () -> Void
  let onCancel: () -> Void

  var body: some View {
    NavigationStack {
      VStack(alignment: .leading, spacing: VocalisSpacing.m) {
        if let errorText {
          Label {
            Text(verbatim: errorText)
          } icon: {
            Image(systemName: "exclamationmark.triangle.fill")
              .accessibilityHidden(true)
          }
          .vocalisFont(.callout)
          .vocalisForeground(.statusError)
          .accessibilityElement(children: .combine)
          .accessibilityLabel(Text(verbatim: errorText))
          .accessibilityIdentifier(ExpansionAccessibilityID.editorError)
        }

        Text(strings.editorLabel)
          .vocalisFont(.headline)
          .vocalisForeground(.textPrimary)

        TextField(strings.editorLabel, text: $text, axis: .vertical)
          .lineLimit(4...12)
          .vocalisFont(.communication)
          .accessibilityLabel(Text(verbatim: strings.editorLabel))
          .accessibilityHint(Text(verbatim: strings.editorHint))
          .accessibilityIdentifier(ExpansionAccessibilityID.editorText)

        Spacer(minLength: VocalisSpacing.m)

        ViewThatFits(in: .horizontal) {
          HStack(spacing: VocalisSpacing.m) {
            cancelButton
            saveButton
          }
          VStack(alignment: .leading, spacing: VocalisSpacing.s) {
            saveButton
            cancelButton
          }
        }
      }
      .vocalisPadding(VocalisSpacing.l)
      .vocalisBackground(.background)
      .navigationTitle(Text(verbatim: strings.editorTitle))
      #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
      #endif
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(ExpansionAccessibilityID.editor)
    }
  }

  private var cancelButton: some View {
    Button(role: .cancel, action: onCancel) {
      Text(verbatim: strings.editorCancelAction)
        .vocalisFont(.bodyEmphasized)
        .vocalisTouchTarget()
    }
    .buttonStyle(.plain)
    .accessibilityIdentifier(ExpansionAccessibilityID.editorCancel)
  }

  private var saveButton: some View {
    Button(action: onSave) {
      Text(verbatim: strings.editorSaveAction)
        .vocalisFont(.bodyEmphasized)
        .frame(maxWidth: .infinity)
        .vocalisTouchTarget(primary: true)
    }
    .buttonStyle(.borderedProminent)
    .accessibilityIdentifier(ExpansionAccessibilityID.editorSave)
  }
}
