# App Store privacy answers

What to enter in App Store Connect for v1, and what would change it. Update this file, the
[privacy policy](../site/privacy/index.html), the in-app Privacy screen and the privacy
manifest in the same PR as any change to data handling (S-14).

## Entries

| Field | Where | Value |
|---|---|---|
| Privacy Policy URL | App Privacy, Privacy Policy, Edit | `https://keeganirish.github.io/SteadySet/privacy/` |
| User Privacy Choices URL | Same dialog, optional | Leave blank |
| Data collection | App Privacy, Get Started | No, we do not collect data from this app |
| Support URL | Version page | `https://keeganirish.github.io/SteadySet/support/` |

Click Publish on the App Privacy page afterwards. The product page then shows "Data Not
Collected". The app does no tracking, so it needs no App Tracking Transparency prompt.

## Why the answer is no

[Apple defines "collect"](https://developer.apple.com/app-store/app-privacy-details/) as
sending data off the device in a way that lets the developer or a partner access it for
longer than the request takes. Data processed only on the device does not count.

| Data | What v1 does | Collected? |
|---|---|---|
| Workouts, routines, body weight, setup answers | Stored in SwiftData in the App Group; CloudKit is off (ADR 0002) | No |
| Apple Health body weight | Read on the device to estimate calories; not stored (ADR 0007) | No |
| Workouts saved to Apple Health | Written to the on-device Health store when the person turns it on | No |
| Backup and CSV files | Saved where the person chooses; the developer has no access | No |
| Routines sent as a link | Packed into the link by the app; the person sends it, and browsers don't send the packed part to the web page's host (ADR 0010) | No |
| Age range, where the law makes apps ask | Requested from iOS once per version and dropped at once | No |
| Widget summary, rest alerts | App Group file and local notifications | No |
| Logs | On-device OSLog; nothing uploads them | No |
| Identifiers, location, contacts, purchases | Not used | No |

The app makes no network requests and has no third-party packages.

Apple says developers are not responsible for disclosing data that Apple collects. Crash
reports and statistics that Apple provides through App Store Connect, Xcode and TestFlight
are described in the privacy policy. Support requests are made outside the app.

## What changes the answer

Any account, sync, friend streaks, first-party analytics or in-app feedback form makes the
answer yes. Synced workouts and typed body weight are Health and Fitness data, and an account
adds an identifier and possibly an email address, all linked to the person. Before that
version is submitted, update the App Privacy answers and the policy, add the fields to
[`data-inventory.md`](data-inventory.md) and offer account deletion in the app (P-04).

## Hosting

`.github/workflows/pages.yml` publishes `site/` to GitHub Pages on each push to `main` that
changes it. The URLs contain the account and repository names, so renaming either breaks the
links in the App Store and in released versions of the app.

A `keeganirish.github.io` repository can be added later for universal links, which need a file
at the domain root. A project site keeps its own path beside it, so these URLs stay the same.
