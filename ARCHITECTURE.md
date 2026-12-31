# Architecture

An iPhone app and a home-screen widget, in Swift and SwiftUI. There's no server. The only network use is Apple's App Store, for the optional coffees. `project.yml` is the source of truth for the Xcode project, which XcodeGen creates.

## The parts

| Folder | What's in it |
| --- | --- |
| `SpellItOut/Game` | Guess the Word's rules: scoring, hard mode, stats, answer order, word lists, shared text, and `GameSession`, which runs play |
| `SpellItOut/FindAWord` | Find a Word: themes, the puzzle maker, the puzzle, its storage, and `FindAWordSession` |
| `SpellItOut/Puzzles` | Make a Word and Change a Word: their rules, and `PuzzleSession`, which runs both |
| `SpellItOut/Storage` | Saves progress for Guess the Word, Make a Word and Change a Word, and keeps the widget's numbers up to date |
| `SpellItOut/Store` | "Shout me a coffee": three optional in-app purchases that unlock nothing |
| `SpellItOut/Shared` | The widget's summary, built into both the app and the widget |
| `SpellItOut/Views` | The screens |
| `SpellItOut/Words` | Bundled word lists, made by `tools/make_wordlists.py` |
| `SpellItOutWidget` | The widget |

## How a game flows
1. `ContentView` shows the games menu or the chosen game.
2. A game's screen passes each move to its session.
3. The session applies the rules, updates the stats and saves after every change.
4. When a game finishes, the session updates the widget's summary.

Storage, the widget and the App Store sit behind protocols, so the rules can be tested without them.

## Saved data
- One SwiftData row per word length (Guess the Word), per puzzle size (Find a Word) and per game (the other two), each holding its progress as JSON. New fields get defaults, so older saves still open.
- Saved games stay in the app's own folder. `SpellItOutApp` sets this explicitly, because SwiftData would otherwise use the App Group shared with the widget.
- Stored names (fields, settings keys, the App Group) are permanent.

## Tests
- `SpellItOutTests`: unit tests for the rules, puzzle maker, stats, saving and widget numbers.
- `SpellItOutUITests`: one test that opens the app and plays a guess, run before a release.
