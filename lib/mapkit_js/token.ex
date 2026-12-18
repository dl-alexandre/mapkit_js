defmodule MapkitJS.Token do
  @moduledoc """
  MapKit JS token generation.

  MapKit JS uses the JWT directly as its authorization token. Tokens are signed
  with an ES256 private key, the `mapkit_js` scope, and a required `origin`
  claim.
  """

  alias MapkitJS.{Config, Error}

  @type jwt :: String.t()

  @doc "Generate a fresh ES256 JWT for MapKit JS authorization."
  @spec generate_jwt(keyword()) :: {:ok, jwt()} | {:error, term()}
  def generate_jwt(opts \\ []) do
    case generate_jwt_with_expiry(Config.load(opts)) do
      {:ok, token, _expires_at} -> {:ok, token}
      {:error, _} = error -> error
    end
  end

  @doc "Returns a JWT token (same as generate_jwt for direct use)."
  @spec access_token(keyword()) :: {:ok, String.t()} | {:error, term()}
  def access_token(opts \\ []) do
    generate_jwt(opts)
  end

  @doc "Generate a JWT and return it with the expiration timestamp."
  @spec access_token_with_expiry(keyword()) :: {:ok, String.t(), integer()} | {:error, term()}
  def access_token_with_expiry(opts \\ []) do
    generate_jwt_with_expiry(Config.load(opts))
  end

  @doc false
  @spec generate_jwt_with_expiry(Config.t()) :: {:ok, jwt(), integer()} | {:error, term()}
  def generate_jwt_with_expiry(%Config{} = config) do
    with {:ok, team_id} <- require_field(config.team_id, :team_id),
         {:ok, key_id} <- require_field(config.key_id, :key_id),
         {:ok, origin} <- Config.normalize_origin(config.origin),
         :ok <- validate_ttl(config.token_ttl_seconds) do
      now = System.system_time(:second)
      expires_at = now + config.token_ttl_seconds

      claims = %{
        "iss" => team_id,
        "iat" => now,
        "exp" => expires_at,
        "scope" => "mapkit_js",
        "origin" => origin
      }

      header = %{
        "alg" => "ES256",
        "kid" => key_id,
        "typ" => "JWT"
      }

      try do
        jwk = Config.private_key_pem!(config) |> JOSE.JWK.from_pem()
        {_, compact} = JOSE.JWT.sign(jwk, header, claims) |> JOSE.JWS.compact()
        {:ok, compact, expires_at}
      rescue
        e in [ArgumentError, MatchError, ErlangError, File.Error] ->
          {:error, {:token_generation_failed, Exception.message(e)}}
      end
    end
  end

  defp validate_ttl(ttl) when is_integer(ttl) and ttl > 0, do: :ok
  defp validate_ttl(ttl), do: {:error, Error.invalid_token_ttl(ttl)}

  defp require_field(nil, name), do: {:error, {:missing_config, name}}
  defp require_field("", name), do: {:error, {:missing_config, name}}
  defp require_field(value, _), do: {:ok, value}
end
