defmodule MapkitJS.Config do
  @moduledoc false

  alias MapkitJS.Error

  @default_ttl 5 * 60

  defstruct [
    :team_id,
    :key_id,
    :private_key,
    :private_key_path,
    :origin,
    :token_ttl_seconds
  ]

  @type t :: %__MODULE__{
          team_id: String.t() | nil,
          key_id: String.t() | nil,
          private_key: String.t() | nil,
          private_key_path: String.t() | nil,
          origin: String.t() | nil,
          token_ttl_seconds: pos_integer()
        }

  @spec load(keyword()) :: t()
  def load(opts \\ []) do
    env = Application.get_all_env(:mapkit_js)
    merged = Keyword.merge(env, opts)

    %__MODULE__{
      team_id: fetch(merged, :team_id),
      key_id: fetch(merged, :key_id),
      private_key: fetch(merged, :private_key),
      private_key_path: fetch(merged, :private_key_path),
      origin: fetch(merged, :origin),
      token_ttl_seconds: Keyword.get(merged, :token_ttl_seconds, @default_ttl)
    }
  end

  @spec private_key_pem!(t()) :: String.t()
  def private_key_pem!(%__MODULE__{private_key: pem}) when is_binary(pem) and pem != "", do: pem

  def private_key_pem!(%__MODULE__{private_key_path: path}) when is_binary(path) and path != "" do
    File.read!(path)
  end

  def private_key_pem!(_), do: raise(ArgumentError, "missing :private_key or :private_key_path")

  @doc false
  @spec normalize_origin(term()) :: {:ok, String.t()} | {:error, Error.t()}
  def normalize_origin(origin) when is_binary(origin) do
    if String.valid?(origin) do
      normalized =
        origin
        |> String.split(",", trim: false)
        |> Enum.map(&String.trim/1)

      with true <- normalized != [] and Enum.all?(normalized, &(&1 != "")),
           {:ok, origins} <- normalize_origins(normalized) do
        {:ok, origins |> Enum.uniq() |> Enum.join(",")}
      else
        _ -> {:error, Error.invalid_origin(origin)}
      end
    else
      {:error, Error.invalid_origin(origin)}
    end
  end

  def normalize_origin(origin), do: {:error, Error.invalid_origin(origin)}

  # Cache lookup and signing must see the same file contents even during key rotation.
  @doc false
  @spec signing_config(t()) :: {:ok, t()} | {:error, term()}
  def signing_config(%__MODULE__{private_key: nil, private_key_path: path} = config)
      when is_binary(path) do
    case File.read(path) do
      {:ok, pem} ->
        {:ok, %{config | private_key: pem, private_key_path: nil}}

      {:error, reason} ->
        {:error, {:token_generation_failed, :file.format_error(reason) |> to_string()}}
    end
  end

  def signing_config(%__MODULE__{} = config), do: {:ok, config}

  defp normalize_origins(origins) do
    Enum.reduce_while(origins, {:ok, []}, fn origin, {:ok, normalized} ->
      case normalize_origin_item(origin) do
        {:ok, value} -> {:cont, {:ok, [value | normalized]}}
        :error -> {:halt, :error}
      end
    end)
    |> case do
      {:ok, normalized} -> {:ok, Enum.reverse(normalized)}
      :error -> :error
    end
  end

  defp normalize_origin_item(origin) do
    if String.starts_with?(String.downcase(origin), ["http://", "https://"]) do
      normalize_url_origin(origin)
    else
      normalize_domain_pattern(origin)
    end
  rescue
    ArgumentError -> :error
    FunctionClauseError -> :error
  end

  defp normalize_url_origin(origin) do
    case URI.new(origin) do
      {:ok,
       %URI{
         scheme: scheme,
         host: host,
         port: port,
         path: path,
         query: nil,
         fragment: nil,
         userinfo: nil
       }}
      when scheme in ["http", "https"] and is_binary(host) and path in [nil, "", "/"] and
             (is_nil(port) or (port > 0 and port <= 65_535)) ->
        if String.ends_with?(origin, [":", ":/"]),
          do: :error,
          else: normalize_domain_pattern(host)

      _ ->
        :error
    end
  end

  defp normalize_domain_pattern("*." <> suffix) do
    with {:ok, domain} <- normalize_domain(suffix),
         true <- valid_domain?(domain) do
      {:ok, "*." <> domain}
    else
      _ -> :error
    end
  end

  defp normalize_domain_pattern(domain), do: normalize_domain(domain)

  defp normalize_domain(domain) do
    domain = domain |> String.downcase() |> trim_one_trailing_dot()

    cond do
      valid_ipv4?(domain) -> {:ok, domain}
      domain == "localhost" -> {:ok, domain}
      valid_domain?(domain) -> {:ok, domain}
      true -> :error
    end
  end

  defp trim_one_trailing_dot(domain) do
    if String.ends_with?(domain, ".") do
      String.slice(domain, 0, String.length(domain) - 1)
    else
      domain
    end
  end

  defp valid_ipv4?(domain) do
    case :inet.parse_ipv4strict_address(String.to_charlist(domain)) do
      {:ok, {_, _, _, _}} -> true
      _ -> false
    end
  end

  defp valid_domain?(domain) do
    labels = String.split(domain, ".")

    byte_size(domain) <= 253 and length(labels) >= 2 and
      Regex.match?(~r/[a-z]/, List.last(labels)) and Enum.all?(labels, &valid_label?/1)
  end

  defp valid_label?(label) do
    String.length(label) <= 63 and Regex.match?(~r/\A[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\z/, label)
  end

  defp fetch(kw, key) do
    case Keyword.get(kw, key) do
      "" -> nil
      value -> value
    end
  end
end
