defmodule MapkitJS.Token do
  @moduledoc """
  MapKit JS token generation.

  MapKit JS uses the JWT directly as its authorization token. Tokens are signed
  with an ES256 private key and may optionally include an `origin` claim.
  """

  alias MapkitJS.{Config, Error}

  @type jwt :: String.t()

  @doc "Generate a fresh ES256 JWT for MapKit JS authorization."
  @spec generate_jwt(keyword()) :: {:ok, jwt()} | {:error, term()}
  def generate_jwt(opts \\ []) do
    config = Config.load(opts)
    now = System.system_time(:second)

    with {:ok, team_id} <- require_field(config.team_id, :team_id),
         {:ok, key_id} <- require_field(config.key_id, :key_id),
         :ok <- validate_origin(config.origin) do
      claims = %{
        "iss" => team_id,
        "iat" => now,
        "exp" => now + config.token_ttl_seconds
      }

      claims = if config.origin, do: Map.put(claims, "origin", config.origin), else: claims

      header = %{
        "alg" => "ES256",
        "kid" => key_id,
        "typ" => "JWT"
      }

      try do
        jwk = Config.private_key_pem!(config) |> JOSE.JWK.from_pem()
        {_, compact} = JOSE.JWT.sign(jwk, header, claims) |> JOSE.JWS.compact()
        {:ok, compact}
      rescue
        e in [ArgumentError, MatchError, ErlangError, File.Error] ->
          {:error, {:token_generation_failed, Exception.message(e)}}
      end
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
    config = Config.load(opts)

    with {:ok, token} <- generate_jwt(opts) do
      expires_at = System.system_time(:second) + config.token_ttl_seconds
      {:ok, token, expires_at}
    end
  end

  defp validate_origin(nil), do: :ok

  defp validate_origin(origin) when is_binary(origin) do
    case URI.parse(origin) do
      %URI{scheme: scheme, host: host} when scheme in ["http", "https"] and is_binary(host) -> :ok
      _ -> {:error, Error.invalid_origin(origin)}
    end
  end

  defp validate_origin(origin), do: {:error, Error.invalid_origin(origin)}

  defp require_field(nil, name), do: {:error, {:missing_config, name}}
  defp require_field("", name), do: {:error, {:missing_config, name}}
  defp require_field(value, _), do: {:ok, value}
end
