# Term Organize

**Term Organize is unofficial. Not affiliated with, endorsed by, or sponsored by Northeastern University or Sandbox.**

Term Organize is a course planner for iPhone, iPad, and Mac. It searches Northeastern's public class listings, builds schedules, checks a degree plan, and watches seats. It is free software under the GNU Affero General Public License v3.0 only. Parts of the Banner parsing, requisite logic, and schedule generation are adapted from [SearchNEU](https://github.com/sandboxnu/searchneu) by Sandbox. See [`NOTICE.md`](NOTICE.md).

Class data comes from Northeastern's public Banner class search at `nubanner.neu.edu` (`BannerClient` in `TermOrganizeKit/Sources/TermOrganizeKit/Core/Banner/BannerClient.swift`). Degree-requirement pages are read from the public catalog at `catalog.northeastern.edu`.

## Releases

The Mac app is published as a signed and notarized zip on the [Releases page](https://github.com/AlexmChadwick/Northeastern-Term-Organize/releases). The release notes there give the version, the date, and the SHA-256 of the zip. iPhone and iPad builds come from the Xcode project. There is no App Store listing.

## Install the Mac app

1. Download the latest zip from the [Releases page](https://github.com/AlexmChadwick/Northeastern-Term-Organize/releases).
2. Unzip it and drag **Term Organize** into Applications.
3. Open it. The build is notarized, so macOS should open it without extra steps.

## Install on iPhone and iPad

Term Organize is not on the App Store or TestFlight, so on iPhone and iPad you build it yourself and sideload it:

1. Open `NEUClassSearch.xcodeproj` in Xcode on a Mac, and sign in with your Apple Account in Xcode > Settings > Apple Accounts.
2. Pick the `NEUClassSearch` scheme and your connected device.
3. Configure signing using [Personal Team without iCloud](#personal-team-without-icloud) or [iCloud sync in your own build](#icloud-sync-in-your-own-build).
4. On the device, enable Developer Mode under Settings > Privacy & Security before the first run.
5. Press Run. If the device asks, trust your developer profile in Settings > General > VPN & Device Management.

### Personal Team without iCloud

1. In Signing & Capabilities for `NEUClassSearch` and `NEUClassSearchWidgets`, enable automatic signing and select your Personal Team. Replace `com.alexchadwick.neuclasssearch` with a unique app bundle ID, such as `com.yourname.termorganize`. Replace `com.alexchadwick.neuclasssearch.widgets` with the new app ID plus `.widgets`. Apply the IDs to Debug and Release.
2. On the app target, remove iCloud and Push Notifications. Verify that `NEUClassSearchiOS/NEUClassSearch.entitlements` has no `com.apple.developer.icloud-services`, `com.apple.developer.icloud-container-identifiers`, or `aps-environment` entry. Remove `NEUCloudKitContainerIdentifier` from `NEUClassSearchiOS/Info.plist`. Under Background Modes, turn off Remote notifications and leave Background fetch enabled for watchlist checks.
3. Remove App Groups on both targets, clearing `com.apple.security.application-groups` from `NEUClassSearchiOS/NEUClassSearch.entitlements` and `NEUClassSearchWidgets/NEUClassSearchWidgets.entitlements`. The shipped group `group.com.alexchadwick.neuclasssearch` shares schedule data (`WidgetScheduleData` in `Shared/WidgetScheduleData.swift`) with both the widget and the Next Class shortcut (`NextClassIntent` in `NEUClassSearchiOS/Features/Intents/ClassSearchIntents.swift`). This setup leaves iCloud sync, widget schedule sharing, and the Next Class shortcut unavailable (the shortcut asks you to set up My Schedule whenever that app-group read returns nil, even if you already set it up). To omit the extension, remove `NEUClassSearchWidgets.appex` from the app target's Embed Foundation Extensions build phase and remove the widget target from Target Dependencies.

Personal Team provisioning expires after seven days, after which you need to rebuild and reinstall. See [Apple's developer account overview](https://developer.apple.com/help/account/basics/about-your-developer-account/).

## Features

- **Search, with an All / Undergrad / Grad filter.** Undergrad is a course number below 5000. Grad is 5000 and above. The rule is `DegreeLevelFilter` in `TermOrganizeKit/Sources/TermOrganizeKit/Services/SearchEngine.swift`. The control is `DegreeLevelFilterPicker` in `NEUClassSearch/DesignSystem/Components/CreditChoiceControl.swift`, used by `NEUClassSearchiOS/Features/Search/SearchFilterBar.swift` and `NEUClassSearchMac/Catalog/MacSearchFilterBar.swift`. Search matches codes, titles, instructors, and CRNs. It expands student shorthand (`SearchText.aliases`: `orgo`, `linalg`, `fundies`, `ml`, and the rest of that table) and allows small typos (`SearchText.editDistance`). `SearchFilters` in the same file also covers subject, NUpath, level, credits, campus, class type, instruction mode, meeting days and times, honors, and open seats.
- **Course pages.** A course page shows its description, its prerequisite and corequisite trees, a "Leads to" list of courses that name it as a prerequisite, and every section (`NEUClassSearchiOS/Features/Course/CourseDetailContent.swift`, `RequisiteTreeView.swift`, `CourseRequirementsSection.swift`). A course the loaded term does not list, such as one that was renumbered, gets a page read from Banner's course catalog (`CourseCatalogEntryView.swift`).
- **Renumbered courses.** In a degree plan, a course can be marked as counting as another, such as an old number for its new one. Prerequisite checks and degree requirements then treat the two as the same course (`NEUClassSearchiOS/Features/DegreePlan/DegreeEquivalenceSheet.swift`, `NEUClassSearchMac/DegreePlans/MacDegreeEquivalenceSheet.swift`).
- **Schedules.** Collect courses, pick sections, and generate ranked conflict-free options (`TermOrganizeKit/Sources/TermOrganizeKit/Logic/Schedule/ScheduleGenerator.swift`, `NEUClassSearchMac/Schedules/`, `NEUClassSearchiOS/Features/Schedule/`). Time, day, and campus preferences live in `TermOrganizeKit/Sources/TermOrganizeKit/Logic/Schedule/SchedulePreferences.swift`. A written description of the week can be filled into that survey on device with Apple Intelligence (`NEUClassSearch/Logic/Schedule/ScheduleAssistant.swift`, `NEUClassSearchiOS/Features/Schedule/SchedulePreferencesView.swift`).
- **Calendar export.** A plan can be added to Calendar or shared as `.ics`. The Mac sheet can also save a picture (`NEUClassSearch/Logic/Schedule/ScheduleExporter.swift`, `NEUClassSearchMac/Schedules/MacScheduleExport.swift`, `NEUClassSearchiOS/Features/Schedule/ScheduleExportViews.swift`).
- **Degree plans and an unofficial audit.** Import a degree-audit View Plan PDF, edit the semesters, and export a PDF in that layout (`TermOrganizeKit/Sources/TermOrganizeKit/Logic/DegreePlan/DegreePlanFormat.swift`, `NEUClassSearchMac/DegreePlans/MacDegreePlanImportSheet.swift`, `NEUClassSearchMac/DegreePlans/MacDegreePlanExportSheet.swift`, and the matching files under `NEUClassSearchiOS/Features/DegreePlan/`). Both apps register PDF as a document type in their `Info.plist`. Requirements for a catalog year and program are checked in `TermOrganizeKit/Sources/TermOrganizeKit/Logic/DegreePlan/DegreeAudit.swift`. NUpath handling is in `DegreeNUpath.swift`: one course counts for at most two of the eight areas. GPA and residency stay unchecked, because a plan has no grades and does not say where the credits were earned. Substitutions and petitions can be recorded. The requirements screen says: "Unofficial planning aid. Confirm with your degree audit and academic advisor." (`NEUClassSearchiOS/Features/DegreePlan/DegreeRequirementsView.swift`, `NEUClassSearchMac/DegreePlans/MacDegreeRequirementsView.swift`).
- **Variable credits.** When the low and high credit values differ, a stepper sets a whole-credit value inside that range (`CreditSpan` in `TermOrganizeKit/Sources/TermOrganizeKit/Core/Models/VariableCredits.swift`, `CreditChoiceControl` in `NEUClassSearch/DesignSystem/Components/CreditChoiceControl.swift`).
- **CPS restriction note.** A section limited to College of Professional Studies students is captioned "Restricted to CPS (College of Professional Studies) students". If only some sections are, the caption is "Some sections are CPS only" (`CPSNote` in `TermOrganizeKit/Sources/TermOrganizeKit/Core/Models/SectionRestriction.swift`).
- **Seat status.** Seats are shown as remaining versus capacity. A section with anyone on the waitlist is not open, because freed seats go to the waitlist first (`CourseSection.openSeats` and `isOpen` in `TermOrganizeKit/Sources/TermOrganizeKit/Core/Models/CourseSection.swift`). The status reads Full with no seats, Waitlist when free seats are held for a waitlist, and Open otherwise (`seatStatus`). The waitlist reads `Waitlist 7/10`, or `Waitlist 7` when Banner sends no capacity (`waitlistLabel`). The color is red when none remain, orange when few remain or seats are held for a waitlist, and green otherwise (`Theme.seatTone` in `NEUClassSearch/DesignSystem/Theme.swift`, `SeatsBadge` in `NEUClassSearch/DesignSystem/Components/Badges.swift`). When capacity is zero and remaining seats are zero or negative, the detailed badge shows `No seat limit listed` in a secondary tone, even with a waitlist queue. Waitlisted sections are left out of "N of M open" and the open seats filter. `docs/PARITY.md` has the full rules.
- **Watchlist and local notifications.** A watched section notifies when it goes from no seats to open seats. A section with a waitlist does not count as open. If "also notify on waitlist" is on, a still-full section can also notify when a waitlist spot appears (`TermOrganizeKit/Sources/TermOrganizeKit/Logic/Watchlist/WatchlistComparison.swift`, `NEUClassSearch/Logic/Watchlist/WatchlistService.swift`, `NEUClassSearch/Logic/Watchlist/WatchlistNotifications.swift`). On Mac, while the app is open, the default gap is 15 minutes. Settings offers 5, 10, 15, 30, or 60 (`NEUClassSearchMac/Shell/MacWatchlistMonitor.swift`). On iPhone and iPad the app asks iOS for a background check in about 20 minutes (`WatchlistService.backgroundRefreshInterval`). The watchlist screen says checks run about every 30 minutes when iOS allows (`NEUClassSearchiOS/Features/Watchlist/WatchlistTabView.swift`).
- **iCloud sync.** Schedules, degree plans (without the student name and ID), the watchlist (without each device's own seat-check results), saved courses, and a few preferences sync in the user's private CloudKit database. The container is `iCloud.com.alexchadwick.neuclasssearch` (`NEUCloudKitContainerIdentifier` in `NEUClassSearchiOS/Info.plist` and `NEUClassSearchMac/Info.plist`). Preferred campus, weekend columns, and calendar hours sync (`CloudSyncedPreferences`). The term being browsed, onboarding, auto-refresh, background refresh, recent courses, and search history stay on the device.
- **Keyboard list navigation on the Mac.** Up and down arrows move the highlight in Add Course (`NEUClassSearchMac/Schedules/MacAddCourseView.swift`, `NEUClassSearchMac/DegreePlans/MacDegreePlanAddCourse.swift`). Arrow keys also move through schedule cards, generated schedules, and degree-plan cards (`NEUClassSearchMac/Schedules/MacScheduleCards.swift`, `NEUClassSearchMac/Schedules/MacScheduleGenerator.swift`, `NEUClassSearchMac/DegreePlans/MacDegreePlanCards.swift`). Search results are a table: Return opens the selection (`NEUClassSearchMac/Catalog/MacCatalogCourseTable.swift`). The Go menu is Command-1 through Command-8. File and Edit menu commands include New Schedule (Command-N), New Degree Plan (Shift-Command-N), Import Degree Plan (Command-O), Export (Command-E), Print (Command-P), and Reload (Command-R) (`NEUClassSearchMac/Shell/MacCommands.swift`).
- **Mac menu bar and drag and drop.** An optional Up Next item in the menu bar shows the class in progress or the next one, and the rest of today's classes. It is controlled by "Show Up Next in the menu bar" in Settings (`NEUClassSearchMac/Shell/MacUpNextMenu.swift`, `NEUClassSearchMac/App/NEUClassSearchMacApp.swift`). Dropping a degree audit PDF anywhere on the window starts an import (`NEUClassSearchMac/App/MacRootView.swift`). Courses can also be dragged between semesters in a degree plan.

- **Free rooms.** `TermOrganizeKit/Sources/TermOrganizeKit/Logic/Rooms/RoomAvailability.swift`, `NEUClassSearchMac/Shell/MacRoomsView.swift`, `NEUClassSearchiOS/Features/Rooms/RoomsTabView.swift`.
- **Professors.** `TermOrganizeKit/Sources/TermOrganizeKit/Logic/Professors/ProfessorDirectoryData.swift`, `NEUClassSearchMac/Catalog/MacProfessorsView.swift`, `NEUClassSearchiOS/Features/Professors/ProfessorsDirectoryView.swift`.
- **Widgets.** Up Next and a daily agenda (`NEUClassSearchWidgets/UpNextWidget.swift`, `NEUClassSearchWidgets/TodayScheduleWidget.swift`).
- **Spotlight and shortcuts.** Courses are indexed for Spotlight (`NEUClassSearch/Services/SpotlightIndexer.swift`). App Shortcuts answer the next class (requires the shared widget app group, so it is unavailable on Personal Team builds without App Groups), open the schedule, or search courses (`NEUClassSearchiOS/Features/Intents/ClassSearchIntents.swift`).
- **Links.** `termorganize://course/<term>/<subject>/<number>`, `termorganize://section/<term>/<crn>`, `termorganize://schedule`, and `termorganize://search?q=...`, plus the older `neuclasssearch://` scheme (both schemes are in each app's `Info.plist`). iOS routing is `NEUClassSearchiOS/App/AppRouter.swift`. On the Mac, a course link opens a course window (`NEUClassSearchMac/App/MacRootView.swift`). Schedule, watchlist, plan, and search links go through `NEUClassSearchMac/App/MacNavigation.swift`. A seat-alert section link opens that course (`NEUClassSearchMac/Shell/MacShell.swift`).
- **Offline catalogs.** Fall 2026 is `NEUClassSearch/Resources/Catalog/term-202710.catalog`. Spring 2027 is `term-202730.catalog` in the same folder.
- **Platform parity.** [`docs/PARITY.md`](docs/PARITY.md) lists behavior the iPhone, iPad, and Mac apps share, starting with the waitlist display.
- **Local MCP helper.** `term-organize-mcp` is a stdio server in `TermOrganizeKit` for the bundled catalogs and for degree plans in `UserData.json`. Tool names are in [`docs/MCP.md`](docs/MCP.md).

## Privacy

Instructor email addresses are kept only when the domain is exactly `northeastern.edu` or `neu.edu`. The comparison is case-insensitive. The local part is kept as Banner wrote it. A subdomain is not that domain, so `husky.neu.edu`, `coe.neu.edu`, and `ece.northeastern.edu` are dropped, and so is any other host. If one field lists several addresses, only the institutional ones stay. A display name around an address (`Ada Lovelace <ada@northeastern.edu>`) is not stored as an address. The parser only accepts a normal mailbox. Text that is not one, including a lookalike host that does not parse as that mailbox or an obfuscated spelling, is not stored. This is done by `InstructorEmail.institutional` in `TermOrganizeKit/Sources/TermOrganizeKit/Core/Banner/BannerModels.swift`, and the test `instructorEmailsStayOnNortheasternDomains` covers it. The catalog snapshot tool counts what it dropped.

There is no account in the app. `LegalText.privacyNotice` says there is no analytics and no tracking. Schedule text you type for Apple Intelligence is processed on the device.

A degree-audit PDF can include a student name and ID. `DegreePlanFormat` reads the `Student:` and `StudentID:` lines on the device. On import, "Keep student name and ID for exports" starts on. Turn it off and both fields are cleared before the plan is saved (`NEUClassSearchMac/DegreePlans/MacDegreePlanImportSheet.swift`, `NEUClassSearchiOS/Features/DegreePlan/DegreePlanImportSheet.swift`). The sheet says they stay on this device and are never uploaded. If you leave them on, they stay in the local plan. iCloud sync removes them before upload (`CloudSyncModel.syncedForm` in `NEUClassSearch/Services/CloudSync/CloudSyncModel.swift`). PDF export omits them unless you turn on "Include student name and ID", which starts off (`NEUClassSearchMac/DegreePlans/MacDegreePlanExportSheet.swift`, `NEUClassSearchiOS/Features/DegreePlan/DegreePlanExportSheet.swift`).

## Build and test

The project was last upgraded with Xcode 27.0. Deployment targets are iOS 26.0 and macOS 26.0, and the Swift language version is 5.0. `TermOrganizeKit/Package.swift` declares macOS 26.0 as its only platform and has no external packages. The Xcode project uses that local package and no remote packages.

Shared schemes, in `NEUClassSearch.xcodeproj/xcshareddata/xcschemes/`:

- `NEUClassSearch` builds the iPhone and iPad app. Its test action runs `NEUClassSearchTests`.
- `NEUClassSearchMac` builds `Term Organize.app`. Its test action lists no test bundle.

On a Mac, open `NEUClassSearch.xcodeproj`, pick a scheme, and use Product > Run or Product > Test. For your own device, set the development team on `NEUClassSearch`, `NEUClassSearchWidgets`, and `NEUClassSearchMac`. The checked-in team is `832J6JB4V7`.

A Mac build with no development team can use `NEUClassSearchMac/NEUClassSearchMac-Local.entitlements`. That file keeps the sandbox and drops iCloud and push. The app then shows iCloud sync as not set up:

```bash
xcodebuild -project NEUClassSearch.xcodeproj -scheme NEUClassSearchMac -configuration Debug -destination 'platform=macOS' CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= CODE_SIGN_ENTITLEMENTS=NEUClassSearchMac/NEUClassSearchMac-Local.entitlements build
```

Package tests use a temporary `UserData.json` and do not read a real plans file:

```bash
cd TermOrganizeKit
swift test
```

To rebuild a bundled catalog, run `Tools/build-catalog-snapshot.sh` with an optional term code. On macOS the script compiles with `xcrun swiftc -swift-version 5`. On Linux it needs `swiftc` and the `lzfse` command, then compresses the JSON.

### iCloud sync in your own build

1. Use an Apple Developer Program team that can provision iCloud and Push Notifications. In Signing & Capabilities, select that team for each target you build (`NEUClassSearch`, `NEUClassSearchWidgets`, or `NEUClassSearchMac`). Use explicit app bundle IDs available to your team in Debug and Release. The iOS and Mac apps ship with `com.alexchadwick.neuclasssearch`; choose replacements as needed. On iOS, use the app bundle ID plus `.widgets` for the widget target.
2. Enable iCloud with CloudKit and Push Notifications on each app target. Select `iCloud.com.alexchadwick.neuclasssearch` only if your team has access to it. Otherwise register a team-owned container and associate it with each app ID that should sync, even if you keep the original bundle ID. Use that same container in `com.apple.developer.icloud-container-identifiers` and `NEUCloudKitContainerIdentifier` for each app. The files are `NEUClassSearchiOS/NEUClassSearch.entitlements` and `NEUClassSearchiOS/Info.plist` on iOS, and `NEUClassSearchMac/NEUClassSearchMac.entitlements` and `NEUClassSearchMac/Info.plist` on Mac. Keep `CloudKit` in `com.apple.developer.icloud-services` and use signing profiles that grant the platform's push entitlement (`aps-environment` on iOS and `com.apple.developer.aps-environment` on Mac). On iOS, keep Remote notifications enabled under Background Modes.
3. For iOS widgets, register a group such as `group.com.yourname.termorganize` and assign it to both the app and widget App IDs. Replace `group.com.alexchadwick.neuclasssearch` with that same group in the app and widget entitlements, `Shared/WidgetScheduleData.swift`, and `AppPaths.appGroupIdentifier` in `TermOrganizeKit/Sources/TermOrganizeKit/Services/AppPaths.swift`. On Mac, replace `832J6JB4V7.com.alexchadwick.termorganize` with your team-prefixed group in the Mac entitlements and `AppPaths.macPlanAppGroupIdentifier`. If you build the MCP helper or use the local Mac entitlements, match the group in those entitlement files too.
4. Let Xcode refresh signing profiles automatically, or select profiles that cover the updated IDs and capabilities for each target. See [Apple's capability setup guide](https://developer.apple.com/help/account/identifiers/enable-app-capabilities/).

Which CloudKit database a build uses comes from the effective signed entitlement (`com.apple.developer.icloud-container-environment`) and provisioning profile (development profiles with `get-task-allow` default to Development; distribution profiles such as Developer ID, Ad Hoc, TestFlight, or the App Store default to Production), not from how the build was launched. Before a Production client can save this app's record types, deploy the schema from Development to Production in [CloudKit Console](https://icloud.developer.apple.com). Development creates the record types on first save. Settings > iCloud shows a diagnostics line with the CloudKit environment, the account status, the last sync, and the last error. Two devices must show the same environment to see each other's data. Removing `NEUCloudKitContainerIdentifier` from `Info.plist` is what reliably disables CloudKit sync and keeps Settings reporting that sync is not set up. Removing iCloud entitlements alone while keeping that `Info.plist` key does not guarantee no CloudKit access: the app can register for remote notifications before the entitlement check finishes, and if it cannot read the build's code signature it trusts the `Info.plist` container.

See [`docs/MCP.md`](docs/MCP.md) for Mac app group details for the MCP helper.

## Layout

```
TermOrganizeKit/          shared models, Banner client, search, degree and schedule logic, MCP server
NEUClassSearch/           sources compiled into both apps (CloudKit, Spotlight, PDF, watchlist, design system)
NEUClassSearchiOS/        iPhone and iPad interface
NEUClassSearchMac/        Mac interface
NEUClassSearchWidgets/    WidgetKit extension
NEUClassSearchTests/      Swift Testing suites for the NEUClassSearch scheme
Shared/                   code compiled into the apps and the widgets
Tools/                    catalog snapshot script
docs/MCP.md               MCP tool reference
docs/PARITY.md            behavior shared by the iPhone, iPad, and Mac apps
```

## License

Copyright (C) 2026 Term Organize contributors.
Source: <https://github.com/AlexmChadwick/Northeastern-Term-Organize>.

GNU Affero General Public License v3.0 only. The text is [`LICENSE`](LICENSE). There is no warranty. See `LegalText.noWarranty` and `LegalText.licenseGrant`. Course information is copyright Northeastern University (`LegalText.dataNotice`).
