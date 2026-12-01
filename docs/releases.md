# Publishing a release

Merging a pull request into `main` creates a `vMAJOR.MINOR.PATCH` tag. A Conventional Commit PR title ending its type with `!` (such as `feat!:`) bumps the major version; `feat:` or `feat(scope):` bumps minor; other titles bump patch. Direct pushes don't create release tags, and a commit already included in a release tag isn't tagged again.

Pushing a release tag starts the signing workflow. It signs and notarizes the universal app, staples Apple's notarization ticket, and publishes `LivingRoom.zip` and a signed `appcast.xml` with the release notes to GitHub Releases. It does not publish if notarization or either signature fails. If that workflow fails, rerun it for the same tag.

## One-time repository setup

1. Install a private GitHub App on **only** `lookfirst/LivingRoom`. Give it **Contents: Read and write** and disable its webhook. The default Actions token cannot create protected tags or trigger another workflow by pushing a tag.
2. Keep the `v*` release tag rules, but split creation from updates and deletions into separate rulesets. Keep the existing administrator bypass on both; add the App as a bypass actor **only** on the creation ruleset.
3. Create the `release-tagging` Actions environment and allow deployments only from the `main` branch. Add the App's client ID as the `RELEASE_APP_CLIENT_ID` environment variable and its private key as the `RELEASE_APP_PRIVATE_KEY` environment secret.

Keep the `release` Actions environment restricted to protected `v*` tags. It needs these signing secrets:

| Secret | Value |
| --- | --- |
| `DEVELOPER_ID_P12_BASE64` | Base64-encoded `.p12` export of a dedicated [Developer ID Application certificate and private key](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/) |
| `DEVELOPER_ID_P12_PASSWORD` | Password used to export the `.p12` |
| `NOTARY_APPLE_ID` | Apple Account email for notarization |
| `NOTARY_TEAM_ID` | Apple Developer Team ID |
| `NOTARY_APP_PASSWORD` | [App-specific password](https://support.apple.com/en-us/102654) created for LivingRoom notarization |
| `SPARKLE_ED25519_PRIVATE_KEY` | Sparkle private key matching `SUPublicEDKey` in [`Info.plist`](../Info.plist); keep a secure backup of the key |

For example, upload the certificate without printing it:

```bash
base64 -i LivingRoom-signing.p12 | gh secret set DEVELOPER_ID_P12_BASE64 --env release --repo lookfirst/LivingRoom
```

The Sparkle key is stored in the maintainer's macOS Keychain under the `com.livingroom.app` account. [Build the app](building.md#building) to get the Sparkle tools, then export and upload the key from that Mac without printing it:

```bash
(
    set -e
    key_dir=$(mktemp -d)
    trap 'rm -rf "$key_dir"' EXIT
    build/sparkle/bin/generate_keys --account com.livingroom.app -x "$key_dir/key"
    gh secret set SPARKLE_ED25519_PRIVATE_KEY --env release --repo lookfirst/LivingRoom < "$key_dir/key"
)
```
