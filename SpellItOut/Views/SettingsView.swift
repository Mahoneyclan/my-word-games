// Settings (hard mode, sensitive words), the About section (version, support and privacy links, and the
// word-list credits SCOWL requires) and the optional coffees. Opened from the games menu and from each game.
import SwiftUI

/// The app's public pages, all in its GitHub repo.
enum AppLinks {
    static let support = URL(string: "https://github.com/Mahoneyclan/my-word-games#get-help")
    static let privacy = URL(string: "https://github.com/Mahoneyclan/my-word-games/blob/main/PRIVACY.md")
}

/// Stored settings keys read outside this screen: never rename.
enum SettingsKey {
    static let includeSensitiveWords = "includeSensitiveWords"
}

struct SettingsView: View {
    /// Stored settings key: never rename.
    @AppStorage("hardMode") private var hardMode = false
    @AppStorage(SettingsKey.includeSensitiveWords) private var includeSensitiveWords = false
    @Environment(\.dismiss) private var dismiss
    @Environment(CoffeeStore.self) private var coffees

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Hard mode", isOn: $hardMode)
                } header: {
                    Text("Guess the Word")
                } footer: {
                    Text("Letters you've found must be used in later guesses. "
                         + "A change applies from your next new game.")
                }
                Section {
                    Toggle("Include sensitive words", isOn: $includeSensitiveWords)
                } header: {
                    Text("Words")
                } footer: {
                    Text("When this is off, games don't choose insults or words about sex, drugs, violence "
                         + "or illness. You can still type them. A change applies from your next new game or puzzle.")
                }
                Section("About") {
                    Text("My Word Games is a set of ad-free word games. It works offline and keeps "
                         + "everything on this phone.")
                    if let version { LabeledContent("Version", value: version) }
                    if let support = AppLinks.support { Link("Get help", destination: support) }
                    if let privacy = AppLinks.privacy { Link("Privacy policy", destination: privacy) }
                    NavigationLink("Word list credits") { CreditsView() }
                }
                CoffeeSection()
            }
            .task { await coffees.load() }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }

    private var version: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }
}

private struct CreditsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("The word lists come from the English Speller Database (ESDB, formerly "
                     + "SCOWL), release 2026.02.25, github.com/en-wl/wordlist.")
                Text(Self.atkinson)
                Text("Australian English information:").font(.headline)
                Text(Self.titze)
            }
            .font(.footnote)
            .padding()
        }
        .navigationTitle("Word list credits")
    }

    private static let atkinson = """
        Copyright 2000-2026 by Kevin Atkinson

        Permission to use, copy, modify, distribute, and sell any part of SCOWLv2, or \
        word lists created from it, is hereby granted without fee, provided that the \
        above copyright notice appears in all copies and that both the above \
        copyright notice and this notice appear in supporting documentation.  Kevin \
        Atkinson makes no representations about the suitability of this database for \
        any purpose.  It is provided "as is" without express or implied warranty.

        SCOWL is derived from many sources, most of which are in the Public Domain. \
        Data from the Corpus of Contemporary American English (COCA) was also used.

        All data from COCA comes from 3-gram data that is not freely available; \
        however, the usage is within the rights given by the NDA that was signed when \
        purchasing the data.  More information on COCA is available at \
        https://www.english-corpora.org/coca/.

        The primary source of words for SCOWL comes from 12dicts and ENABLE2K.  Both \
        are in the Public Domain, but Alan Beale <biljir@pobox.com> deserves special credit as he is the \
        author of 12dicts and a major contributor to ENABLE2K.  In addition, he gave me \
        an incredible amount of feedback and created a number of special lists in order \
        to help improve the overall quality of SCOWL.
        """

    private static let titze = """
        Copyright 2016 by Benjamin Titze

        Permission to use, copy, modify, distribute and sell this array, the \
        associated software, and its documentation for any purpose is hereby \
        granted without fee, provided that the above copyright notice appears \
        in all copies and that both that copyright notice and this permission \
        notice appear in supporting documentation. Benjamin Titze makes no \
        representations about the suitability of this array for any \
        purpose. It is provided "as is" without express or implied warranty.
        """
}
