defmodule MapkitJS.Config do
  @moduledoc false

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

  defp fetch(kw, key) do
    case Keyword.get(kw, key) do
      "" -> nil
      value -> value
    end
  end
end
