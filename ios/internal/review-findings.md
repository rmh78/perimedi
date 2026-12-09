# Review findings

Repeated review findings from merged pull requests. `AGENTS.md` links here. A guard of `not yet` has no failing check. This file is not input to a script.

| Finding | Pull requests | Guard |
| --- | --- | --- |
| A new UI test method is not named in Agents.md or a feature file. | #66, #105 | [`check-ui-test-names.py`](../scripts/check-ui-test-names.py) from #105. #106 still asks for an exact name match and the error text `AGENTS.md`. |
| A tracked file sits in a docs folder outside `docs/app-store`. | #137 | [`check-pr-attachments.py`](../scripts/check-pr-attachments.py) rejects it. |
| Committed markdown links a pull-request image host. | #167 | [`check-pr-attachments.py`](../scripts/check-pr-attachments.py) rejects that link in a tracked markdown file. A pull request body may keep the picture. |
| A python3 script under ios/scripts or .github/scripts runs in CI and Agents.md omits the file name. | #105, #107 | [`check-agent-rails.py`](../scripts/check-agent-rails.py) from #105. It does not see docs/app-store. #107 added the listing command to Agents.md by hand. |
| Pull request screenshots show an older commit, or a behavior change leaves the body stale. | #66, #105, #114 | Tracked in #106. Not rebuilt. |
| An ios/docs folder is missing from Agents.md. | #105, #106 | Tracked in #106. Not rebuilt. |
| The UI test name match is a substring, and the error says Agents.md. | #106 | Tracked in #106. Not rebuilt. |
| A date, a unit, or a decimal is a view-local literal, a language-code branch, or a dot swapped for a comma. | #66, #100, #102, #107 | [`check-review-repeats.py`](../scripts/check-review-repeats.py) on added Swift lines. An empty date uses `common.dateEmpty` through `app.t` (English Optional, German TT.MM.JJJJ). |
| A number and the next month or unit can wrap because the space breaks. | #100, #114 | Date runs are pinned by DateCopyTests (`4.` plus U+00A0 plus `April`, and `Mar` plus U+00A0 plus `7`). New `minutes` or `Minuten` lines in L10n.swift fail in [`check-review-repeats.py`](../scripts/check-review-repeats.py) unless the space is U+00A0. The Remind me again helpers use that space. |
| A label names the control and omits the object or the outcome. | #66, #114 | not yet |
| A new control uses a second pattern beside the sibling control. | #66, #114 | not yet |
| A green check never sees the new case. Examples are catalogOnly fixtures, a listing check that ignores PNG size, and one accessibility id covering a whole sheet. | #66, #108, #114 | not yet. Extra catalog PNGs and per-change screenshot folders stay in #106. |
| A spec or a feature note still describes the old control. | #66, #102 | not yet. #105 does not check the sentence next to a file name, because that check fails the manual build example in Agents.md. |
| A simulator failure outside the diff costs another review round. | #66, #114 | not yet |
| A new job copies the force_red guard and the drill test only counts copies. | #122 | `test_main_status_permissions_and_needs` names `openspec`, `domain`, and `ui`. |
