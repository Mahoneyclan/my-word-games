# Security

## What data the app holds
Only game data, all on the iPhone: stats, unfinished games, settings, and a small summary for the widget. No accounts, passwords, keys or personal details.

| Data | Where | Protection |
| --- | --- | --- |
| Stats and saved games | SwiftData, in the app's own folder | The iOS app sandbox and the iPhone's own encryption |
| Settings | `UserDefaults` | The same |
| Widget summary (streak, word length, games today) | `UserDefaults` in the App Group `group.com.mahoney.mywordgames` | Only this app and its widget can read it |

## What leaves the iPhone
The app's only network use is Apple's App Store, through StoreKit, for the optional coffees. Apple handles payment, checks each purchase and shares no payment details with the app; a coffee unlocks nothing, so there's nothing to fake. Two links in Settings open GitHub pages in the browser, over HTTPS. A result is shared only when the person uses the share sheet, and never includes the answer.

## Outside input
- Typed guesses are checked against the bundled word lists.
- The app acts on one link, `mywordgames://play`, sent by its own widget. Any other is ignored. It opens Guess the Word and carries no data.

## Risks that remain
- Someone holding the unlocked iPhone can see or change game stats.
- A device backup includes the game data.

## Reporting a problem
Email mahoneyclanapps+mywordgames@gmail.com. Please don't post security problems as public issues.
