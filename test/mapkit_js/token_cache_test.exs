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
      TokenCache.clear()
    end)

    :ok
  end

  test "fetch/0 returns the same cached token for subsequent calls" do
    assert {:ok, token1} = TokenCache.fetch()
    assert {:ok, token2} = TokenCache.fetch()
    assert token1 == token2
  end

  test "fetch/1 reuses tokens only for the normalized matching origin" do
    assert {:ok, token1} = TokenCache.fetch(origin: "https://first.example.com/")
    assert {:ok, token1_again} = TokenCache.fetch(origin: "FIRST.EXAMPLE.COM")
    assert token1_again == token1

    assert {:ok, token2} = TokenCache.fetch(origin: "https://second.example.com")
    assert token_claim(token2, "origin") == "second.example.com"
    assert token_claim(token2, "scope") == "mapkit_js"

    assert {:ok, token1_after_switch} = TokenCache.fetch(origin: "first.example.com")
    assert token_claim(token1_after_switch, "origin") == "first.example.com"
  end

  test "fetch/1 does not fall back to a cached token when origin is invalid" do
    assert {:ok, _token} = TokenCache.fetch()

    assert {:error, %MapkitJS.Error{}} = TokenCache.fetch(origin: nil)
    assert {:error, %MapkitJS.Error{}} = TokenCache.fetch(origin: "https://example.com/path")
  end

  @tag :tmp_dir
  test "rotating or removing the key at the same path invalidates the cache", %{tmp_dir: dir} do
    path = Path.join(dir, "signing.pem")
    opts = [private_key: nil, private_key_path: path]
    File.write!(path, TestKey.pem())
    assert {:ok, first} = TokenCache.fetch(opts)

    replacement = TestKey.pem()
    File.write!(path, replacement)
    assert {:ok, second} = TokenCache.fetch(opts)
    refute first == second

    assert {true, _, _} =
             JOSE.JWT.verify_strict(JOSE.JWK.from_pem(replacement), ["ES256"], second)

    File.rm!(path)
    assert {:error, {:token_generation_failed, _}} = TokenCache.fetch(opts)
  end

  test "clear/0 clears the cache" do
    assert {:ok, _token} = TokenCache.fetch()
    assert :ok = TokenCache.clear()
    assert {:ok, _token_after_clear} = TokenCache.fetch()
  end

  defp token_claim(jwt, claim) do
    [_, payload_b64, _sig] = String.split(jwt, ".")
    payload = payload_b64 |> Base.url_decode64!(padding: false) |> Jason.decode!()
    payload[claim]
  end
end
