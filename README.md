# MapkitJS

Elixir helper library for generating [MapKit JS](https://developer.apple.com/documentation/mapkitjs) authorization tokens.

It signs short-lived ES256 JWTs for browser clients that call `mapkit.init/1`. Every token is scoped to `mapkit_js` and restricted by a required domain origin.

## Installation

Add to your `mix.exs`:

```elixir
defp deps do
  [
    {:mapkit_js, "~> 0.4.0"}
  ]
end
```

## Configuration

```elixir
config :mapkit_js,
  team_id: System.get_env("APPLE_TEAM_ID"),
  key_id: System.get_env("MAPKIT_KEY_ID"),
  private_key_path: System.get_env("MAPKIT_PRIVATE_KEY_PATH"),
  origin: System.get_env("MAPKIT_ORIGIN")
```

Supported options:

- `team_id` - Apple Developer Team ID
- `key_id` - Maps key ID
- `private_key` - inline `.p8` contents
- `private_key_path` - path to the `.p8` file
- `origin` - required domain or comma-separated domains allowed to use the token
- `token_ttl_seconds` - positive lifetime in seconds; defaults to `300`

Apple documents exact domains such as `example.com`, wildcard patterns such as `*.example.com`, and comma-separated domain lists. Fully qualified HTTP(S) origins such as `https://example.com/` are accepted and normalized to the domain claim `example.com`. URL paths other than `/`, credentials, and unsupported schemes are rejected. Domain matching follows Apple's token validation; this option isn't an exact scheme-and-port browser-origin allowlist.

Dynamic tokens include `scope: "mapkit_js"`, `origin`, and Unix-second `iat` / `exp` claims. Apple's current dynamic-token documentation requires `exp` but doesn't specify a maximum lifetime; this library defaults to five minutes and rejects nonpositive TTLs. The portal's 30, 90, and 180 day choices apply to static Maps tokens.

See Apple's [Creating a Maps token](https://developer.apple.com/documentation/MapKitJS/creating-a-maps-token) and [Creating and using tokens with Maps Server API](https://developer.apple.com/documentation/applemapsserverapi/creating-and-using-tokens-with-maps-server-api) documentation. This package generates MapKit JS tokens only and never grants the `server_api` scope.

## Quick Start

```elixir
# Generate or fetch a cached token for the configured origin
{:ok, token} = MapkitJS.token()

# Generate a fresh token for a particular domain
{:ok, token} = MapkitJS.generate_token(origin: "https://example.com")

# Build a payload for a browser-side authorization callback
{:ok, payload} = MapkitJS.authorization_callback_payload()
```

`MapkitJS.token/1` and callback payloads use a cache keyed by the normalized origin and signing configuration. Switching origins won't return a token minted for a different origin. `MapkitJS.generate_token/1` always signs a fresh token.

## Browser Usage

```javascript
mapkit.init({
  authorizationCallback: async function(done) {
    const response = await fetch("/token")
    const payload = await response.json()
    done(payload.token)
  }
})
```

## Local Demo

The demo listens on `127.0.0.1` and issues tokens only for that address. For a
deployed token endpoint, configure the allowed domains on the server. Never
pass an untrusted request's `Origin` or `Host` header directly to the signer.

Run it with:

```bash
cd mapkit_js
source .env && elixir demo_server.exs
```

Then open:

```text
http://127.0.0.1:4002
```

## Live Smoke Test

```bash
cd mapkit_js
source .env && elixir test_live.exs
```

## License

MIT
