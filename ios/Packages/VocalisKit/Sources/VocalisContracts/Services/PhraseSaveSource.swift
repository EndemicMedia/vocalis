/// Source of a phrase saved from a spoken history utterance (FR-067; frozen
/// in V3-T01).
///
/// V3's save-as-phrase flow writes source ``PhraseSource/savedFromUtterance``.
/// The V2-T01 ``PhraseSource`` enum already persists that case with raw value
/// `savedFromUtterance`; V3 freezes the contract name ``PhraseSaveSource`` as
/// an alias so there is one persisted enum and no drift. The entry stays in
/// history when it is saved as a phrase.
public typealias PhraseSaveSource = PhraseSource
