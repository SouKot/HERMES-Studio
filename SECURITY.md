# Security & Privacy Policy

## 100% Offline Privacy Guarantee

HERMES Studio is designed to run completely offline on your workstation:

- **Zero telemetry or analytics**
- **Zero cloud uploads of your models or results**
- **Zero network license phone-home calls**

License verification (`license.lic`) and child-binary integrity checks (`hermes.blake2b` BLAKE2b-256) run strictly locally inside the `hermes` launcher before starting the GUI or simulation engine.

## Verifying Release Downloads

Always verify downloaded release archives before extracting or running them:

```bash
sha256sum -c HERMES-0.1.0-beta-linux-x86_64-community.tar.gz.sha256
tar -xzf HERMES-0.1.0-beta-linux-x86_64-community.tar.gz
cd HERMES-0.1.0-beta-linux-x86_64-community
./hermes --verify-only
```

`./hermes --verify-only` checks the BLAKE2b-256 hashes of all bundled binaries and confirms the Ed25519 signature on `license.lic` without opening a GUI window.

## Reporting a Vulnerability

Please **do not** open a public GitHub Issue for security vulnerabilities (such as license/sandbox bypasses or memory corruption).

Instead, report privately via **GitHub Security Advisories**:
[https://github.com/SouKot/HERMES-Studio/security/advisories/new](https://github.com/SouKot/HERMES-Studio/security/advisories/new)

Include:
- Affected version (e.g., `v0.1.0-beta`) and OS
- Minimal steps to reproduce or proof of concept
- Impact assessment

You will receive an acknowledgment within 48 hours.
