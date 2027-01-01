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
