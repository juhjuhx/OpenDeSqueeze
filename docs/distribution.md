# Distribution

The mobile and web release workflow publishes a commit-specific prerelease only after all three build jobs succeed. Verify downloaded files with SHA256SUMS. iOS archives are unsigned and require provisioning. Desktop builds use the source instructions in BUILDING.md and desktop/README.md.

## Verification

On Linux: sha256sum -c SHA256SUMS

On macOS: shasum -a 256 -c SHA256SUMS

On Windows: Get-FileHash -Algorithm SHA256 <filename>

Compare the result with manifest.json. The manifest identifies the source commit.
