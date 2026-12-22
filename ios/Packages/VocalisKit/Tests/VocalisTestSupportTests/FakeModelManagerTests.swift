import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

private func sampleModels() throws -> [ModelDescriptor] {
  let data = try loadRepositoryFixtureData("TestFixtures/models/sample-manifest.json")
  return try JSONDecoder().decode([ModelDescriptor].self, from: data)
}

private func install(_ id: String, on manager: FakeModelManager) async throws {
  try await manager.download(id)
  try await manager.advanceDownload(id, by: .max / 2)
  _ = try await manager.verify(id)
  try await manager.install(id)
}

@Test func sampleManifestDecodesWithNothingInstalled() throws {
  let models = try sampleModels()
  #expect(models.map(\.role) == [.llm, .stt])
  #expect(models.allSatisfy { $0.installState == .notInstalled && $0.installedVersion == nil })
  #expect(models[0].checksum?.count == 64)
  #expect(models[1].checksum == nil)
  let roundTrip = try JSONDecoder().decode(
    [ModelDescriptor].self, from: JSONEncoder().encode(models))
  #expect(roundTrip == models)
}

@Test func downloadPauseResumeVerifyInstallDelete() async throws {
  let manager = FakeModelManager(models: try sampleModels())
  try await manager.download("sample-llm")
  try await manager.advanceDownload("sample-llm", by: 10)
  try await manager.pause("sample-llm")
  await #expect(throws: ModelManagerError.invalidState(id: "sample-llm")) {
    try await manager.advanceDownload("sample-llm", by: 1)
  }
  try await manager.resume("sample-llm")
  try await manager.advanceDownload("sample-llm", by: 1_000)
  await #expect(throws: ModelManagerError.invalidState(id: "sample-llm")) {
    try await manager.install("sample-llm")
  }
  #expect(try await manager.verify("sample-llm") == .verified)
  try await manager.install("sample-llm")
  #expect(await manager.models()[0].installedVersion == "1.0.0")
  #expect(await manager.readiness(for: .english).issues == [.stt: .missing, .tts: .missing])
  try await manager.delete("sample-llm")
  #expect(try await manager.storageUsage().totalModelBytes == 0)
}

@Test func quarantinedUpdateKeepsLastKnownGoodAndRollbackRestores() async throws {
  let manager = FakeModelManager(models: try sampleModels())
  try await install("sample-llm", on: manager)
  try await manager.offerVersion("2.0.0", for: "sample-llm")
  try await manager.download("sample-llm")
  try await manager.advanceDownload("sample-llm", by: 1_000)
  await manager.setVerificationFails(true, for: "sample-llm")
  #expect(try await manager.verify("sample-llm") == .quarantined)
  #expect(await manager.models()[0].installedVersion == "1.0.0")
  #expect(await manager.readiness(for: .english).issues[.llm] == nil)

  await manager.setVerificationFails(false, for: "sample-llm")
  try await manager.retry("sample-llm")
  try await manager.advanceDownload("sample-llm", by: 1_000)
  _ = try await manager.verify("sample-llm")
  try await manager.install("sample-llm")
  try await manager.rollback("sample-llm")
  #expect(await manager.models()[0].installedVersion == "1.0.0")
  await #expect(throws: ModelManagerError.noPreviousVersion(id: "sample-llm")) {
    try await manager.rollback("sample-llm")
  }
}

@Test func reportedLoadFailureShowsInReadiness() async throws {
  let manager = FakeModelManager(models: try sampleModels())
  await #expect(throws: ModelManagerError.invalidState(id: "sample-llm")) {
    _ = try await manager.verifyInstalled("sample-llm")
  }
  try await install("sample-llm", on: manager)
  try await manager.reportLoadFailure("sample-llm")
  #expect(await manager.models()[0].installState == .loadFailed)
  #expect(await manager.readiness(for: .english).issues[.llm] == .loadFailed)

}

@Test func activeVersionStaysVerifiableDuringAnUpdate() async throws {
  let manager = FakeModelManager(models: try sampleModels())
  try await install("sample-llm", on: manager)
  try await manager.offerVersion("2.0.0", for: "sample-llm")
  try await manager.download("sample-llm")
  #expect(try await manager.verifyInstalled("sample-llm") == .verified)
  await manager.setVerificationFails(true, for: "sample-llm")
  #expect(try await manager.verifyInstalled("sample-llm") == .quarantined)
  let model = await manager.models()[0]
  #expect(model.installedVersion == nil && model.installState == .downloading)
  #expect(await manager.readiness(for: .english).issues[.llm] == .missing)
}

@Test func downloadGuardsChangeNothing() async throws {
  let models = try sampleModels()
  let manager = FakeModelManager(models: models, freeBytes: 0)
  await #expect(
    throws: ModelManagerError.insufficientSpace(
      requiredBytes: models[0].sizeBytes, availableBytes: 0)
  ) {
    try await manager.download("sample-llm")
  }
  await #expect(throws: ModelManagerError.sourceNotAllowed(id: "sample-pending")) {
    try await manager.download("sample-pending")
  }
  #expect(await manager.models() == models)
}

@Test func eventsReportProgressAndTestEnvironmentAcceptsFake() async throws {
  let manager = FakeModelManager(models: try sampleModels())
  var events = await manager.events().makeAsyncIterator()
  try await manager.setModelMode(.fast)
  #expect(await events.next() == .modeChanged(.fast))
  let environment = AppEnvironment(runMode: .test, modelManager: manager)
  #expect(environment.wiresOnlyAllowedServices)
  #expect(environment.services.count == 1)
}
