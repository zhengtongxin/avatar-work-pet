# Foundation sprint: v7.0.11–v7.0.19

This is the player-facing improvement queue. Check main, open pull requests, macOS CI and the latest release before starting. A version is shipped only once the release ZIP has been uploaded and its matching main workflow passed.

| Version | Scope | Acceptance criteria |
| --- | --- | --- |
| 7.0.11 | Onboarding | First launch offers Play now, optional salary setup, no repeat welcome for returning players; bilingual smoke tests. |
| 7.0.12 | Desktop card usability | Full trillion-scale balances in both languages, meaningful event accessibility, privacy when earnings hidden; bilingual regression tests. |
| 7.0.13 | Responsive layouts | Review text clipping and sizing on compact and expanded cards; verify small and large viewport fixtures. |
| 7.0.14 | Navigation | Make game, task, shop and pet destinations easy to reach; back navigation and language smoke tests. |
| 7.0.15 | Customization | Improve preview and accessory placement across built-in avatars; verify images and bounds. |
| 7.0.16 | Mini-game usability | Clear rules, feedback and restart controls; test legal actions and preserved rewards. |
| 7.0.17 | Casino UX | Verify house blackjack and poker wager/settlement rules, layout, and overflow handling; deterministic regressions. |
| 7.0.18 | Save and updater | Compatibility with earlier saves, interrupted play, update/restart safety; isolated fixtures. |
| 7.0.19 | Foundation polish | Comprehensive regression across bilingual surfaces, audit remaining UI issues, document verified changes. |

Protect saves and the existing 88T keep/188T reset gift choice. No new gifts, resets, caps on daily casino profit or shop till, or changes to five daily feeds and feeding overflow. Use cloud GitHub-hosted macOS CI, no physical Mac dependency. Add scoped source changes and regression tests before a PR; merge only the exact tested head and verify the release asset. Keep only one production release pending at a time. Move to the next compatible task when CI is running, but do not merge competing releases. 

## Release continuation checklist

When a previous session stops partway through the sprint, inspect existing version branches and open PRs before making additional commits. Staged branches may have cumulative changes and can run push CI concurrently; open/merge the next version's PR only after its predecessor is on main. Verify exact head SHA, successful macOS push and PR checks, no unrelated main changes, and the previous published release ZIP. After merge, wait for the matching main build and release verification. Never describe a staged commit as live or repeat a version gift.

The final regression fixture reopens an existing high-balance save across builds 96–104, verifies no new gift or bonus energy, refunds an interrupted multi-trillion casino wager once, checks an uncapped accumulated shop till, and checks saved accessories, board, mission progress and collection. The release workflow verifies the packaged version and uploaded ZIP size. Cloud CI does not verify remote avatar artwork individually or a physical Mac launch.


# Growth roadmap: v7.1–v8.0

Foundation v7.0.19 was released with the version-104 ZIP verified. The next phase prioritizes real player-visible gameplay, not version bumps. Each milestone is an independent acceptance gate; scope can be adjusted after player feedback.

| Version | Player-facing milestone | Acceptance |
| --- | --- | --- |
| 7.1 | Active cafe challenges | Quick, Classic and Rush modes with distinct order targets and saved personal records. Classic payout, energy and staff benefits remain compatible. |
| 7.2 | Shop progression | Show meaningful next objectives and purchase benefits for established shops; preserve uncapped till and all purchases. |
| 7.3 | Pet care & wardrobe | Clear pet growth and grooming goals, owned items, and previews; keep five feeds and overflow energy. |
| 7.4 | Daily events | Clearer mission eligibility, progress, claim feedback and event variety; no duplicate rewards. |
| 7.5 | Mini-games | Add an original skill-based game and verify rules, controls and progression. |
| 7.6 | Existing mini-game polish | Improve play feedback and persistent bests; no arbitrary energy changes. |
| 7.7 | Casino reliability | Audit legal actions, AI fairness, exact wagers, special hands and interrupted-round refunds; no daily casino cap. |
| 7.8 | Collections & records | Make earned trophies, records and unlocked content easier to browse. |
| 7.9 | Desktop usability | Improve compact bilingual layouts and useful navigation; verify screenshot fixtures. |
| 8.0 | Integrated release | Full save-upgrade and gameplay regression, documentation, UI review and verified release artifact; no forced reset or new update gifts. |

Follow the release continuation checklist above. Keep the existing one-time v7 gift choice and all player progress. No hourly automation is required; work is initiated explicitly. Avoid shipping superficial version bumps. Testing in cloud CI is not a physical-Mac test.

## v8 integrated verification

The v8 fixture reopens the same player save at each build from 105 through 114. It verifies the one-time gift, 360 station levels, uncapped shop revenue, daily brushing, cafe records, completed-only puzzle records, event chest, five feeding limit and overflow, accessories, 2048 board, and a high-stakes interrupted casino refund. The macOS test suite also runs each milestone’s isolated fixtures and the English/Chinese desktop captures. The production ZIP must match build 114; staged branches are not releases.
