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
      MapkitJS.TokenCache.clear()
    end)

    :ok
  end

  test "token/0 returns a cached JWT" do
    assert {:ok, token1} = MapkitJS.token()
    assert {:ok, token2} = MapkitJS.token()
    assert token1 == token2
    assert token_claim(token1, "scope") == "mapkit_js"
  end

  test "generate_token/1 returns a JWT with the MapKit JS scope and normalized origin" do
    assert {:ok, token} = MapkitJS.generate_token(origin: "https://maps.example.com")

    assert token_claim(token, "scope") == "mapkit_js"
    assert token_claim(token, "origin") == "maps.example.com"
  end

  test "authorization_callback_payload/0 returns token payload metadata" do
    assert {:ok, payload} = MapkitJS.authorization_callback_payload()
    assert is_binary(payload.token)
    assert payload.expires_in == 300
    assert payload.origin == "example.com"
    assert token_claim(payload.token, "scope") == "mapkit_js"
    assert token_claim(payload.token, "origin") == payload.origin
  end

  test "authorization callback tokens stay bound to each requested origin" do
    assert {:ok, first} =
             MapkitJS.authorization_callback_payload(origin: "https://first.example.com")

    assert {:ok, second} =
             MapkitJS.authorization_callback_payload(origin: "https://second.example.com")

    assert first.origin == "first.example.com"
    assert token_claim(first.token, "origin") == first.origin
    assert second.origin == "second.example.com"
    assert token_claim(second.token, "origin") == second.origin
  end

  test "callback fails closed when an override removes the configured origin" do
    assert {:error, %MapkitJS.Error{}} = MapkitJS.authorization_callback_payload(origin: nil)
  end

  defp token_claim(jwt, claim) do
    [_, payload_b64, _sig] = String.split(jwt, ".")
    payload = payload_b64 |> Base.url_decode64!(padding: false) |> Jason.decode!()
    payload[claim]
  end
end
