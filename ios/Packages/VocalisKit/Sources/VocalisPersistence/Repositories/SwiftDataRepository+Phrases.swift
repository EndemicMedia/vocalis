import Foundation
import SwiftData
import VocalisContracts

// MARK: - PhraseRepository

extension SwiftDataRepository {
  public func phrases(
    matching filter: PhraseFilter
  ) throws(RepositoryError) -> [PhraseItem] {
    let context = ModelContext(container)
    let records = try phraseRecords(in: context)
    var items: [PhraseItem] = []
    for record in records {
      items.append(try phraseItem(from: record))
    }
    return items.filter(filter.includes).sorted(by: PhraseItem.precedesInList)
  }

  @discardableResult
  public func addPhrase(
    _ content: PhraseContent,
    source: PhraseSource,
    isFavorite: Bool
  ) throws(RepositoryError) -> PhraseItem {
    try content.validate()
    let date = now()
    let phrase = PhraseItem(
      id: UUID(),
      text: content.text,
      language: content.language,
      tags: content.tags,
      isFavorite: isFavorite,
      source: source,
      createdAt: date,
      updatedAt: date
    )
    return try mutate { context throws(RepositoryError) in
      context.insert(VocalisSchemaV1.PhraseRecord(item: phrase))
      return (phrase, true)
    }
  }

  @discardableResult
  public func updatePhrase(
    id: UUID,
    with content: PhraseContent
  ) throws(RepositoryError) -> PhraseItem {
    try content.validate()
    return try mutate { context throws(RepositoryError) in
      guard let record = try phraseRecord(id: id, in: context) else {
        throw .notFound(id: id)
      }
      let current = try phraseItem(from: record)
      guard current.content != content else {
        return (current, false)
      }
      let updated = PhraseItem(
        id: current.id,
        text: content.text,
        language: content.language,
        tags: content.tags,
        isFavorite: current.isFavorite,
        source: current.source,
        createdAt: current.createdAt,
        updatedAt: now()
      )
      record.text = updated.text
      record.languageRaw = updated.language.rawValue
      record.tags = updated.tags
      record.updatedAt = updated.updatedAt
      return (updated, true)
    }
  }

  @discardableResult
  public func setFavorite(
    _ isFavorite: Bool,
    forPhraseID id: UUID
  ) throws(RepositoryError) -> PhraseItem {
    try mutate { context throws(RepositoryError) in
      guard let record = try phraseRecord(id: id, in: context) else {
        throw .notFound(id: id)
      }
      let current = try phraseItem(from: record)
      guard current.isFavorite != isFavorite else {
        return (current, false)
      }
      let updated = PhraseItem(
        id: current.id,
        text: current.text,
        language: current.language,
        tags: current.tags,
        isFavorite: isFavorite,
        source: current.source,
        createdAt: current.createdAt,
        updatedAt: now()
      )
      record.isFavorite = isFavorite
      record.updatedAt = updated.updatedAt
      return (updated, true)
    }
  }

  @discardableResult
  public func deletePhrase(id: UUID) throws(RepositoryError) -> PhraseDeletion {
    let deleted = try mutate { context throws(RepositoryError) in
      guard let record = try phraseRecord(id: id, in: context) else {
        throw .notFound(id: id)
      }
      let phrase = try phraseItem(from: record)
      context.delete(record)
      return (phrase, true)
    }
    let deletion = PhraseDeletion(id: UUID(), phrase: deleted)
    pendingDeletions[deletion.id] = deletion
    return deletion
  }

  @discardableResult
  public func undoPhraseDeletion(
    _ deletion: PhraseDeletion
  ) throws(RepositoryError) -> PhraseItem {
    guard pendingDeletions[deletion.id] == deletion else {
      throw .undoUnavailable
    }
    let restored = try mutate { context throws(RepositoryError) in
      guard try phraseRecord(id: deletion.phrase.id, in: context) == nil else {
        throw .undoUnavailable
      }
      context.insert(VocalisSchemaV1.PhraseRecord(item: deletion.phrase))
      return (deletion.phrase, true)
    }
    pendingDeletions[deletion.id] = nil
    return restored
  }
}
