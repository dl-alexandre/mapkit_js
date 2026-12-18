# Changelog

## 0.4.0 (2026-12-18)

### Breaking

- Require a valid MapKit JS origin when signing tokens. Previously accepted origin-less tokens could not satisfy Apple's current dynamic-token requirements.
- `origin` claims now normalize URL origins to Apple's documented domain format, including comma-separated domains and `*.` wildcard patterns.

### Changed

- Add the required `scope: "mapkit_js"` claim and reject nonpositive token lifetimes.
- Key cached tokens to the normalized origin and signing configuration; callback payloads return the same normalized origin as their JWT.
- Remove the unused Req/Mint/HPAX HTTP dependency chain and declare Jason directly for the demo's JSON response and JWT tests.
- Restrict the demo listener and token origin to loopback. Reject malformed URL ports, invalid IPv4 addresses and wildcard IP addresses.

## 0.3.1 (2026-12-18)

### Security

- Raise the minimum Req, JOSE, Mint and HPAX versions to exclude releases with known advisories.

## 0.3.0 (2026-06-10)

### Changed
- Narrowed token-generation `rescue` to expected error types so programmer errors propagate.

## 0.2.0 (2026-06-09)

- Coordinated version bump across all packages; added missing documentation

## 0.1.0 (2025-04-13)

- Initial release
- JWT token generation for MapKit JS
- Basic configuration support
