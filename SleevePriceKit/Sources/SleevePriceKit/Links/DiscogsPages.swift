import Foundation

/// Builds the discogs.com pages that hold the data the app shows.
public enum DiscogsPages {
    // Both URL shapes were checked in a browser on 2026-12-19.

    /// The page of a master release.
    public static func masterPage(masterID: Int) -> URL {
        URL(string: "https://www.discogs.com/master/\(masterID)")!
    }

    /// The page of one pressing.
    public static func releasePage(releaseID: Int) -> URL {
        URL(string: "https://www.discogs.com/release/\(releaseID)")!
    }
}
