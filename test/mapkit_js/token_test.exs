defmodule MapkitJS.TokenTest do
  use ExUnit.Case, async: true

  alias MapkitJS.{TestKey, Token}

  test "generate_jwt/1 signs an ES256 MapKit JS JWT with its required claims" do
    {:ok, jwt} =
      Token.generate_jwt(
        team_id: "TEAM123",
        key_id: "KEY456",
        private_key: TestKey.pem(),
        origin: "https://example.com/",
        token_ttl_seconds: 120
      )

    [header_b64, payload_b64, _sig] = String.split(jwt, ".")
    header = header_b64 |> Base.url_decode64!(padding: false) |> Jason.decode!()
    payload = payload_b64 |> Base.url_decode64!(padding: false) |> Jason.decode!()

    assert header["alg"] == "ES256"
    assert header["kid"] == "KEY456"
    assert header["typ"] == "JWT"
    assert payload["iss"] == "TEAM123"
    assert payload["scope"] == "mapkit_js"
    assert payload["origin"] == "example.com"
    assert payload["exp"] - payload["iat"] == 120
  end

  test "generate_jwt/1 normalizes domains, wildcards, and URL origin lists" do
    assert {:ok, jwt} =
             Token.generate_jwt(
               team_id: "TEAM123",
               key_id: "KEY456",
               private_key: TestKey.pem(),
               origin: " HTTPS://Maps.Example.com/ , *.subdomain.example.org "
             )

    payload = token_payload(jwt)
    assert payload["origin"] == "maps.example.com,*.subdomain.example.org"
    assert payload["scope"] == "mapkit_js"
  end

  test "generate_jwt/1 fails closed for missing, empty, or unsupported origins" do
    base = [team_id: "TEAM123", key_id: "KEY456", private_key: TestKey.pem()]

    for origin <- [
          nil,
          "",
          "example.com/path",
          "example.com,,other.example.com",
          "https://example.com:0",
          "https://example.com:443junk",
          "https://example.com:/",
          "https://[example.com]",
          "127.0.1",
          "999.999.999.999",
          "*.127.0.0.1",
          Enum.join(List.duplicate(String.duplicate("a", 63), 4), "."),
          "ftp://example.com",
          "https://user@example.com",
          "*.com",
          "example.com..",
          <<255>>
        ] do
      assert {:error, %MapkitJS.Error{}} = Token.generate_jwt(Keyword.put(base, :origin, origin))
    end
  end

  test "a loopback origin with the demo port signs only the loopback address" do
    assert {:ok, jwt} =
             Token.generate_jwt(
               team_id: "TEAM123",
               key_id: "KEY456",
               private_key: TestKey.pem(),
               origin: "http://127.0.0.1:4002"
             )

    assert token_payload(jwt)["origin"] == "127.0.0.1"
  end

  test "generate_jwt/1 rejects nonpositive or noninteger TTLs" do
    base = [
      team_id: "TEAM123",
      key_id: "KEY456",
      private_key: TestKey.pem(),
      origin: "example.com"
    ]

    for ttl <- [0, -1, "300"] do
      assert {:error, %MapkitJS.Error{}} =
               Token.generate_jwt(Keyword.put(base, :token_ttl_seconds, ttl))
    end
  end

  test "generate_jwt/1 reports missing team_id" do
    assert {:error, {:missing_config, :team_id}} =
             Token.generate_jwt(key_id: "K", private_key: TestKey.pem(), origin: "example.com")
  end

  test "generate_jwt/1 reports missing key_id" do
    assert {:error, {:missing_config, :key_id}} =
             Token.generate_jwt(team_id: "T", private_key: TestKey.pem(), origin: "example.com")
  end

  test "generate_jwt/1 returns an error tuple for malformed PEM" do
    assert {:error, {:token_generation_failed, message}} =
             Token.generate_jwt(
               team_id: "TEAM123",
               key_id: "KEY456",
               private_key: "not a pem",
               origin: "example.com"
             )

    assert is_binary(message)
  end

  defp token_payload(jwt) do
    [_, payload_b64, _sig] = String.split(jwt, ".")
    payload_b64 |> Base.url_decode64!(padding: false) |> Jason.decode!()
  end
end
