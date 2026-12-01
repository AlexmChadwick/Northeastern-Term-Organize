//
//  AddCourseSearchTests.swift
//  Term Organize
//
//  Copyright (C) 2026 Term Organize contributors.
//  SPDX-License-Identifier: AGPL-3.0-only
//  See LICENSE and NOTICE.md in the project root for details.
//

import Foundation
import Testing
@testable import TermOrganizeKit

@Suite struct AddCourseSearchTests {
    private func result(_ subject: String, _ number: String, title: String, score: Double) -> SearchResult {
        let course = Course(
            subject: subject, number: number, title: title, description: "",
            minCredits: 4, maxCredits: 4, defaultCredits: 4, attributes: [],
            prereqs: nil, coreqs: nil, postreqs: [], specialTopics: false,
            college: nil, department: nil, detailsLoaded: true
        )
        return SearchResult(course: course, stats: CourseStats(), score: score, matchNote: nil)
    }

    @Test func mergeKeepsTheNewestCopy() {
        let newer = [result("CS", "3000", title: "New", score: 1)]
        let older = [result("CS", "3000", title: "Old", score: 5), result("CS", "3520", title: "PL", score: 1)]
        let merged = AddCourseSearch.merge([newer, older])
        #expect(merged.count == 2)
        #expect(merged.first { $0.course.number == "3000" }?.course.title == "New")
        #expect(merged.contains { $0.course.number == "3520" })
    }

    @Test func mergeOrdersByScoreThenNewestCatalog() {
        let newer = [result("CS", "1000", title: "A", score: 2)]
        let older = [result("CS", "2000", title: "B", score: 2), result("CS", "3000", title: "C", score: 9)]
        let merged = AddCourseSearch.merge([newer, older])
        #expect(merged.map(\.course.number) == ["3000", "1000", "2000"])
    }

    @Test func mergeOfNothingIsEmpty() {
        #expect(AddCourseSearch.merge([]).isEmpty)
        #expect(AddCourseSearch.merge([[], []]).isEmpty)
    }

    @Test func codeParsesWithOrWithoutSpace() {
        #expect(AddCourseSearch.codeKey(from: "CS 3520") == CourseKey(subject: "CS", number: "3520"))
        #expect(AddCourseSearch.codeKey(from: "  cs3520 ") == CourseKey(subject: "CS", number: "3520"))
        #expect(AddCourseSearch.codeKey(from: "cs-3520") == CourseKey(subject: "CS", number: "3520"))
    }

    @Test func codeRejectsTitlesAndNonNumericNumbers() {
        #expect(AddCourseSearch.codeKey(from: "") == nil)
        #expect(AddCourseSearch.codeKey(from: "algorithms") == nil)
        #expect(AddCourseSearch.codeKey(from: "CS") == nil)
        #expect(AddCourseSearch.codeKey(from: "CS 35X0") == nil)
        #expect(AddCourseSearch.codeKey(from: "CS ABC") == nil)
        #expect(AddCourseSearch.codeKey(from: "data structures") == nil)
    }

    @Test func codeRejectsTitlesThatEndInANumber() {
        #expect(AddCourseSearch.codeKey(from: "calculus 1") == nil)
        #expect(AddCourseSearch.codeKey(from: "intro 2") == nil)
        #expect(AddCourseSearch.codeKey(from: "C 3520") == nil)
    }

    @Test func codeRejectsNonASCIIDigitsAndLongNumbers() {
        #expect(AddCourseSearch.codeKey(from: "CS \u{00B2}") == nil)
        #expect(AddCourseSearch.codeKey(from: "CS \u{0663}") == nil)
        #expect(AddCourseSearch.codeKey(from: "CS 35200") == nil)
        #expect(AddCourseSearch.codeKey(from: "CS 1") == CourseKey(subject: "CS", number: "1"))
    }

    @Test func codeRejectsLettersThatUppercaseToASCII() {
        // "\u{017F}" (long s) uppercases to S, and "\u{00DF}" (sharp s) to SS.
        #expect(AddCourseSearch.codeKey(from: "c\u{017F} 1") == nil)
        #expect(AddCourseSearch.codeKey(from: "\u{00DF} 1") == nil)
        #expect(AddCourseSearch.codeKey(from: "cs 1") == CourseKey(subject: "CS", number: "1"))
    }

    private func index(_ termCode: String, _ description: String, courses: [Course]) -> CatalogIndex {
        CatalogIndex.build(TermCatalog(
            term: Term(code: termCode, bannerDescription: description),
            courses: courses, sections: [], subjects: [], attributes: [], campuses: []
        ))
    }

    private func course(_ number: String, title: String) -> Course {
        result("CS", number, title: title, score: 0).course
    }

    @Test func ownTermIsSearchedAloneWhenLoaded() {
        let newer = index("202810", "Fall 2028 Semester", courses: [course("1000", title: "Newer")])
        let older = index("202730", "Spring 2027 Semester", courses: [course("2000", title: "Older")])
        let chosen = AddCourseSearch.catalogs([newer, older], ownTermCode: "202730")
        #expect(chosen.map(\.term.code) == ["202730"])
    }

    @Test func allCatalogsAreSearchedWhenTheOwnTermIsNotLoaded() {
        let newer = index("202810", "Fall 2028 Semester", courses: [course("1000", title: "Newer")])
        let older = index("202730", "Spring 2027 Semester", courses: [course("2000", title: "Older")])
        for own in [nil, "202750"] as [String?] {
            let chosen = AddCourseSearch.catalogs([newer, older], ownTermCode: own)
            #expect(chosen.map(\.term.code) == ["202810", "202730"])
        }
    }

    @Test func searchUsesOnlyTheOwnTermWhenLoaded() {
        let newer = index("202810", "Fall 2028 Semester", courses: [course("1000", title: "Zebra Studies")])
        let older = index("202730", "Spring 2027 Semester", courses: [course("2000", title: "Zebra Husbandry")])
        let own = AddCourseSearch.search(SearchQuery(text: "zebra"), in: [newer, older], ownTermCode: "202730")
        #expect(own.map(\.course.number) == ["2000"])
        let all = AddCourseSearch.search(SearchQuery(text: "zebra"), in: [newer, older], ownTermCode: nil)
        #expect(Set(all.map(\.course.number)) == ["1000", "2000"])
    }

    @Test func resultsAnswerOnlyTheirOwnRequest() {
        let newer = index("202810", "Fall 2028 Semester", courses: [course("1000", title: "Zebra Studies")])
        let older = index("202730", "Spring 2027 Semester", courses: [course("2000", title: "Zebra Husbandry")])
        let merged = AddCourseSearch.request(query: "zebra", indexes: [newer, older], ownTermCode: nil)
        let own = AddCourseSearch.request(query: "zebra", indexes: [newer, older], ownTermCode: "202730")
        #expect(merged.termCodes == ["202810", "202730"])
        #expect(own.termCodes == ["202730"])
        let found = AddCourseSearch.search(SearchQuery(text: "zebra"), in: [newer, older], ownTermCode: nil)
        let completed = AddCourseSearch.Completed(request: merged, results: found)
        #expect(completed.results(for: merged).count == 2)
        // The semester's catalog loaded with the text unchanged: merged results no longer apply.
        #expect(completed.results(for: own).isEmpty)
        // The text changed during the debounce: the previous query's results no longer apply.
        let typed = AddCourseSearch.request(query: "zebra h", indexes: [newer, older], ownTermCode: nil)
        #expect(completed.results(for: typed).isEmpty)
        #expect(completed.results(for: nil).isEmpty)
    }

    @Test func noticeClaimsUnpostedOnlyAfterABannerFetch() {
        // Offline: the term list may be filled from bundled or cached terms, yet Banner wasn't reached.
        #expect(AddCourseSearch.Notice.decide(bannerConfirmed: false, termKnown: false, ownCatalogLoaded: false) == .couldntCheck)
        #expect(AddCourseSearch.Notice.decide(bannerConfirmed: true, termKnown: false, ownCatalogLoaded: false) == .notPosted)
        #expect(AddCourseSearch.Notice.decide(bannerConfirmed: false, termKnown: true, ownCatalogLoaded: false) == .notDownloaded)
        #expect(AddCourseSearch.Notice.decide(bannerConfirmed: true, termKnown: true, ownCatalogLoaded: false) == .notDownloaded)
        #expect(AddCourseSearch.Notice.decide(bannerConfirmed: false, termKnown: true, ownCatalogLoaded: true) == nil)
    }
}
