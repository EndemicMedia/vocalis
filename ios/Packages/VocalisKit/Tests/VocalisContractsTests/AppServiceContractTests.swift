import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("AppService contract")
struct AppServiceContractTests {
  @Test func fakeConformsToAppService() {
    let service: any AppService = FakeAppService()
    #expect(service.origin == .fake)
  }

  @Test func fakeIsAllowedInTestMode() {
    #expect(AppRunMode.test.allows(FakeAppService().origin))
  }
}
