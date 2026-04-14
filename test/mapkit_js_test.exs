defmodule MapkitJSTest do
  use ExUnit.Case, async: false

  alias MapkitJS.TestKey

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

    MapkitJS.TokenCache.clear()

    on_exit(fn ->
      Application.put_all_env(mapkit_js: original_env)
    end)

    :ok
  end

  test "token/0 returns a JWT" do
    assert {:ok, token} = MapkitJS.token()
    assert length(String.split(token, ".")) == 3
  end

  test "generate_token/1 returns a JWT with override origin" do
    assert {:ok, token} = MapkitJS.generate_token(origin: "https://maps.example.com")
    [_, payload_b64, _sig] = String.split(token, ".")
    payload = payload_b64 |> Base.url_decode64!(padding: false) |> Jason.decode!()

    assert payload["origin"] == "https://maps.example.com"
  end

  test "authorization_callback_payload/0 returns token payload metadata" do
    assert {:ok, payload} = MapkitJS.authorization_callback_payload()
    assert is_binary(payload.token)
    assert payload.expires_in == 300
    assert payload.origin == "https://example.com"
  end
end
