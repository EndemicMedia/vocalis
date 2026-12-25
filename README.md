# Vocalis

Vocalis is a communication aid for iPad, in development. It helps you follow a conversation and
answer in your own words: it captions what is said, suggests ways to say what you mean and speaks the
one you choose. Your own words are always the first choice and one tap from speech.

It is not a medical device, does not diagnose or treat, and does not contact emergency services.

## iPad app

Native SwiftUI, in `ios/`. No server: speech recognition, suggestions, history and speech output stay
on the iPad. iPadOS 18 or later; suggestions and readings need iPadOS 26 with Apple Intelligence.
Not released yet. See [known limitations](docs/vocalis-ipad/release/known-limitations.md) and
[privacy inputs](docs/vocalis-ipad/release/privacy-labels.md).

```sh
scripts/ci/verify.sh L0 L1          # lint and package tests
scripts/ci/verify.sh L3 L4 L5       # hosted, UI and accessibility tests on the simulator
scripts/ci/release-audit.sh         # checks a Release build
```

The plan of record is [docs/vocalis-ipad/16-production-plan.md](docs/vocalis-ipad/16-production-plan.md).

## Landing page

Static `index.html` and `translations.js` with no build step, published with GitHub Pages at
<https://endemicmedia.github.io/vocalis/>. `npm test` runs the Playwright suite in `tests/`,
including axe accessibility checks.
