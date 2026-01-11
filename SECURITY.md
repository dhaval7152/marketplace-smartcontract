# Security Policy

## Supported Versions

The current stable version of the Marketplace is supported for security updates.

| Version | Supported          |
| ------- | ------------------ |
| 1.0.x   | :white_check_mark: |
| < 1.0   | :x:                |

## Reporting a Vulnerability

If you discover a security vulnerability within this project, please send an e-mail to **security@example.com**. All security vulnerabilities will be promptly addressed.

### Critical Areas
- **Reentrancy**: Ensure `nonReentrant` is applied to all external state-changing functions.
- **Access Control**: Verify `onlyOwner` functions are strictly limited to admin actions.
- **Upgrades**: Implementation contracts must be initialized properly and unauthorized upgrades must be blocked.

## Audit History
- *Pending Audit*
