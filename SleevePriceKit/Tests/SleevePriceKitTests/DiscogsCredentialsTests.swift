import Foundation
import Testing
@testable import SleevePriceKit

@Test func credentialsWithKeyAndSecretAreNotEmpty() {
    #expect(!DiscogsCredentials(key: "k", secret: "s").isEmpty)
}

@Test func credentialsWithBlankValuesAreEmpty() {
    #expect(DiscogsCredentials(key: "", secret: "s").isEmpty)
    #expect(DiscogsCredentials(key: "k", secret: "").isEmpty)
    #expect(DiscogsCredentials(key: "  \n", secret: "s").isEmpty)
}

@Test func credentialsWithUnresolvedBuildSettingAreEmpty() {
    #expect(DiscogsCredentials(key: "$(DISCOGS_CONSUMER_KEY)", secret: "s").isEmpty)
    #expect(DiscogsCredentials(key: "k", secret: "$(DISCOGS_CONSUMER_SECRET)").isEmpty)
}

@Test func credentialsReadFromInfoDictionary() {
    let info: [String: Any] = ["DiscogsConsumerKey": "abc", "DiscogsConsumerSecret": "xyz"]
    #expect(DiscogsCredentials(infoDictionary: info) == DiscogsCredentials(key: "abc", secret: "xyz"))
}

@Test func credentialsFromMissingInfoKeysAreEmpty() {
    #expect(DiscogsCredentials(infoDictionary: [:]).isEmpty)
    #expect(DiscogsCredentials(infoDictionary: nil) == DiscogsCredentials(key: "", secret: ""))
}
