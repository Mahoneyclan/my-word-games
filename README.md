# My Word Games: Spell It Out

## About the app

My Word Games is a free set of word games for iPhone, with no ads. Play as much as you like.

- **Find a Word:** find the hidden words in a grid of letters. There are 22 themes, from Australian animals to cycling, and three puzzle sizes.
- **Make a Word:** make as many words as you can from six jumbled letters.
- **Change a Word:** turn one word into another, one letter at a time.
- **Guess the Word:** work out a hidden word in six guesses, with 4, 5 or 6 letters. There's a hard mode if you want one.
- It keeps your stats and winning streaks, and picks up where you left off.
- A small home-screen widget shows your winning streak and how many games you've played today.
- It works offline. The word lists use Australian spelling.

## Get help

Questions, problems or ideas? Email **[mahoneyclanapps+mywordgames@gmail.com](mailto:mahoneyclanapps+mywordgames@gmail.com)**.

If you're reporting a problem, please include:

- what you were doing and what happened
- your iPhone model and its iOS version
- the app version (shown in the app's Settings)
- a screenshot, if it helps

**Please note:** I'm a novice developer and make this app as a hobby, in my spare time. I'm happy to help and I read every message, but replies and fixes may take a while, and some problems may be beyond what I can fix.

## Shout me a coffee

My Word Games is free. I make it as a hobby, so I can't promise regular updates or new features. If My Word Games is useful to you and you'd like to say thanks, you can shout me a coffee from the Support section in the app's Settings. It's completely optional, and the app works the same either way.

## Privacy

The app doesn't collect anything about you. See the [privacy policy](PRIVACY.md).

---

# How it works (for developers)

An iPhone app (Swift, SwiftUI, SwiftData) with a home-screen widget. There's no server and no third-party code. The only network use is Apple's App Store, for the optional coffees. [ARCHITECTURE.md](ARCHITECTURE.md) has the map and [SECURITY.md](SECURITY.md) covers what data the app holds.

## Building

You need Xcode 27 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
xcodegen generate
open SpellItOut.xcodeproj
```

To run it on your own iPhone, change `DEVELOPMENT_TEAM`, the bundle IDs and the App Group in `project.yml` to your own, and the App Group name in `SpellItOut/Shared/WidgetSummary.swift` to match.

## Licence

© 2026 Mahoneyclan. This is free software, released under the [GNU General Public License v3.0](LICENSE)
(GPL-3.0). You may share and change it under that licence; it comes with no warranty.

### Word lists

The word lists in `SpellItOut/Words/` are made by `tools/make_wordlists.py` from the English
Speller Database (ESDB, formerly SCOWL), release 2026.02.25, https://github.com/en-wl/wordlist.
They keep that project's own licence, reproduced here as it requires:

> Copyright 2000-2026 by Kevin Atkinson
>
> Permission to use, copy, modify, distribute, and sell any part of SCOWLv2, or
> word lists created from it, is hereby granted without fee, provided that the
> above copyright notice appears in all copies and that both the above
> copyright notice and this notice appear in supporting documentation.  Kevin
> Atkinson makes no representations about the suitability of this database for
> any purpose.  It is provided "as is" without express or implied warranty.
>
> SCOWL is derived from many sources, most of which are in the Public Domain.
> Data from the Corpus of Contemporary American English (COCA) was also used.
>
> All data from COCA comes from 3-gram data that is not freely available;
> however, the usage is within the rights given by the NDA that was signed when
> purchasing the data.  More information on COCA is available at
> https://www.english-corpora.org/coca/.
>
> The primary source of words for SCOWL comes from 12dicts and ENABLE2K.  Both
> are in the Public Domain, but Alan Beale <biljir@pobox.com> deserves special
> credit as he is the author of 12dicts and a major contributor to ENABLE2K.  In
> addition, he gave me an incredible amount of feedback and created a number of
> special lists in order to help improve the overall quality of SCOWL.

The Australian English information it uses is under this notice:

> Copyright 2016 by Benjamin Titze
>
> Permission to use, copy, modify, distribute and sell this array, the
> associated software, and its documentation for any purpose is hereby
> granted without fee, provided that the above copyright notice appears
> in all copies and that both that copyright notice and this permission
> notice appear in supporting documentation. Benjamin Titze makes no
> representations about the suitability of this array for any
> purpose. It is provided "as is" without express or implied warranty.

The lists use ESDB sizes of 80 or below, so the UKACD notice does not apply.

To remake the lists: build ESDB (`make` in its folder), then run
`python3 tools/make_wordlists.py --db <path>/scowl.db`. Words in `tools/blocklist.txt`
are kept out of the answers.
