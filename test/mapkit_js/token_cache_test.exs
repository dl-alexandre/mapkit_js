defmodule MapkitJS.TokenCacheTest do
  use ExUnit.Case, async: false

  alias MapkitJS.{TestKey, TokenCache}

  setup do
    original_env = Application.get_all_env(:mapkit_js)

    Application.put_all_env(
      mapkit_js: [
        team_id: "TEAM123",
        key_id: "KEY456",
        private_key: TestKey.pem(),
        token_ttl_seconds: 300,
        origin: "https://example.com"
      ]
    )

    TokenCache.clear()

    on_exit(fn ->
      Application.put_all_env(mapkit_js: original_env)
    end)

    :ok
  end

  test "fetch/0 returns cached token on subsequent calls" do
    assert {:ok, token1} = TokenCache.fetch()
    assert {:ok, token2} = TokenCache.fetch()
    assert token1 == token2
  end

  test "clear/0 removes cached token" do
    assert {:ok, token1} = TokenCache.fetch()
    assert :ok = TokenCache.clear()
    assert {:ok, token2} = TokenCache.fetch()
    assert token1 != token2
  end
end
