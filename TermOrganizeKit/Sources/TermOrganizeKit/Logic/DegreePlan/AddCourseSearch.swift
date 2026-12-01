//
//  AddCourseSearch.swift
//  Term Organize
//
//  Copyright (C) 2026 Term Organize contributors.
//  SPDX-License-Identifier: AGPL-3.0-only
//  See LICENSE and NOTICE.md in the project root for details.
//

import Foundation

/// Pure helpers behind "Add Course" in a degree plan.
enum AddCourseSearch {
    /// Merges per-catalog results, given newest catalog first, into one list.
    ///
    /// A course found in several catalogs appears once, as the newest catalog's copy. The
    /// list is ordered by score, with ties kept in catalog order (newest first).
    static func merge(_ resultsNewestFirst: [[SearchResult]]) -> [SearchResult] {
        var seen = Set<CourseKey>()
        var merged: [SearchResult] = []
        for results in resultsNewestFirst {
            for result in results where seen.insert(result.course.key).inserted {
                merged.append(result)
            }
        }
        // `sorted` isn't stable, so break ties on the position in the merged list.
        return merged.enumerated()
            .sorted { $0.element.score != $1.element.score ? $0.element.score > $1.element.score : $0.offset < $1.offset }
            .map(\.element)
    }

    /// The catalogs to search for a semester, given every loaded catalog newest first: the
    /// semester's own when `ownTermCode` is loaded, else all of them merged.
    static func catalogs(_ indexesNewestFirst: [CatalogIndex], ownTermCode: String?) -> [CatalogIndex] {
        if let ownTermCode, let own = indexesNewestFirst.first(where: { $0.term.code == ownTermCode }) {
            return [own]
        }
        return indexesNewestFirst
    }

    /// Searches the catalogs chosen by `catalogs(_:ownTermCode:)` and merges the results.
    static func search(_ query: SearchQuery, in indexesNewestFirst: [CatalogIndex], ownTermCode: String?) -> [SearchResult] {
        merge(catalogs(indexesNewestFirst, ownTermCode: ownTermCode).map { SearchEngine.search(query, in: $0).results })
    }

    /// What a list of results answers: the trimmed query text and the catalogs searched.
    /// Results are only shown while the screen's current request equals the one they carry,
    /// so a changed query or catalog choice hides them at once instead of after the search.
    struct Request: Hashable, Sendable {
        var query: String
        /// Term codes of the catalogs searched, in search order.
        var termCodes: [String]
    }

    /// The request for a query against the catalogs `search` would use.
    static func request(query: String, indexes indexesNewestFirst: [CatalogIndex], ownTermCode: String?) -> Request {
        Request(query: query, termCodes: catalogs(indexesNewestFirst, ownTermCode: ownTermCode).map(\.term.code))
    }

    /// Results together with the request they answer.
    struct Completed: Sendable {
        var request: Request
        var results: [SearchResult]

        /// The results when they answer `current`, else none.
        func results(for current: Request?) -> [SearchResult] {
            request == current ? results : []
        }
    }

    /// The notice Add Course shows when it can't search the semester's own catalog.
    enum Notice: Equatable, Sendable {
        /// Banner's term list wasn't confirmed, so whether the semester is posted is unknown.
        case couldntCheck
        /// Banner's confirmed term list has no such semester.
        case notPosted
        /// The semester is a known term but its catalog isn't on the device.
        case notDownloaded

        /// - Parameters:
        ///   - bannerConfirmed: a Banner term fetch succeeded. A term list filled from the
        ///     bundled or cached terms or from local catalogs doesn't count.
        ///   - termKnown: the semester matches a term in the picker's list.
        ///   - ownCatalogLoaded: that term's catalog is loaded.
        /// - Returns: nil when the semester's own catalog is searched.
        static func decide(bannerConfirmed: Bool, termKnown: Bool, ownCatalogLoaded: Bool) -> Notice? {
            if termKnown { return ownCatalogLoaded ? nil : .notDownloaded }
            return bannerConfirmed ? .notPosted : .couldntCheck
        }
    }

    /// The course code the text names when it can be added by code alone: 2 to 4 ASCII
    /// letters, then 1 to 4 ASCII digits (`CS 3520`, `cs3520`, `cs-3520`), else nil.
    static func codeKey(from text: String) -> CourseKey? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        // Uppercasing can turn non-ASCII letters into ASCII ones (`ſ` to `S`, `ß` to `SS`),
        // so the text itself has to be ASCII before it is parsed.
        guard trimmed.allSatisfy(\.isASCII), let key = CourseKey(string: trimmed),
              (2...4).contains(key.subject.count),
              key.subject.allSatisfy({ $0.isASCII && $0.isLetter }),
              (1...4).contains(key.number.count),
              key.number.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return key
    }

    /// Credits for a course added by code, when no catalog lists it.
    static let byCodeCredits: Double = 4
}
