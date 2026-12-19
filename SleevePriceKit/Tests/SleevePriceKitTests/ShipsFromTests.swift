import Testing
@testable import SleevePriceKit

struct ShipsFromTests {
    @Test func regionsIncludeTheEuropeanUnion() {
        #expect(ShipsFrom.regions.count == 8)
        #expect(ShipsFrom.regions.contains("European Union"))
        #expect(ShipsFrom.isRegion("European Union"))
        #expect(!ShipsFrom.isRegion("Germany"))
    }

    @Test func countriesUseMarketplaceNames() {
        #expect(ShipsFrom.countries.contains("United Kingdom"))
        #expect(ShipsFrom.countries.contains("United States"))
        for name in ["UK", "US", "Europe", "Czechoslovakia"] {
            #expect(!ShipsFrom.countries.contains(name))
        }
    }

    @Test func countriesAreSorted() {
        #expect(ShipsFrom.countries == ShipsFrom.countries.sorted())
    }
}
