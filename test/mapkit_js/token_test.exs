defmodule MapkitJS.TokenTest do
  use ExUnit.Case, async: true

  alias MapkitJS.{TestKey, Token}

  test "generate_jwt/1 signs an ES256 JWT with required header and claims" do
    {:ok, jwt} =
      Token.generate_jwt(
        team_id: "TEAM123",
        key_id: "KEY456",
        private_key: TestKey.pem(),
        origin: "https://example.com",
        token_ttl_seconds: 120
      )

    [header_b64, payload_b64, _sig] = String.split(jwt, ".")
    header = header_b64 |> Base.url_decode64!(padding: false) |> Jason.decode!()
    payload = payload_b64 |> Base.url_decode64!(padding: false) |> Jason.decode!()

    assert header["alg"] == "ES256"
    assert header["kid"] == "KEY456"
    assert header["typ"] == "JWT"
    assert payload["iss"] == "TEAM123"
    assert payload["origin"] == "https://example.com"
    assert payload["exp"] - payload["iat"] == 120
  end

  test "generate_jwt/1 omits origin when not configured" do
    {:ok, jwt} =
      Token.generate_jwt(team_id: "TEAM123", key_id: "KEY456", private_key: TestKey.pem())

    [_, payload_b64, _sig] = String.split(jwt, ".")
    payload = payload_b64 |> Base.url_decode64!(padding: false) |> Jason.decode!()

    refute Map.has_key?(payload, "origin")
  end

  test "generate_jwt/1 rejects invalid origin" do
    assert {:error, %MapkitJS.Error{}} =
             Token.generate_jwt(
               team_id: "TEAM123",
               key_id: "KEY456",
               private_key: TestKey.pem(),
               origin: "example.com"
             )
  end

  test "generate_jwt/1 reports missing team_id" do
    assert {:error, {:missing_config, :team_id}} =
             Token.generate_jwt(key_id: "K", private_key: TestKey.pem())
  end

  test "generate_jwt/1 reports missing key_id" do
    assert {:error, {:missing_config, :key_id}} =
             Token.generate_jwt(team_id: "T", private_key: TestKey.pem())
  end

  test "generate_jwt/1 returns an error tuple for malformed PEM" do
    assert {:error, {:token_generation_failed, message}} =
             Token.generate_jwt(team_id: "TEAM123", key_id: "KEY456", private_key: "not a pem")

    assert is_binary(message)
  end
end
