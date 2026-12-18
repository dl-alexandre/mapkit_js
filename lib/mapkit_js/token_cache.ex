defmodule MapkitJS.TokenCache do
  @moduledoc """
  Caches the MapKit JS JWT so callers don't need to sign a new token on every request.
  """

  use GenServer

  alias MapkitJS.{Config, Token}

  @refresh_buffer_seconds 60

  @doc "Start the token cache GenServer."
  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, :ok, Keyword.put_new(opts, :name, __MODULE__))
  end

  @doc "Fetch a cached token for the configured or per-call origin, generating one if needed."
  @spec fetch() :: {:ok, String.t()} | {:error, term()}
  @spec fetch(keyword() | GenServer.server()) :: {:ok, String.t()} | {:error, term()}
  def fetch(server \\ __MODULE__)

  def fetch(server) when is_atom(server) or is_pid(server) or is_tuple(server) do
    fetch_with_expiry([], server) |> token_only()
  end

  def fetch(opts) when is_list(opts) do
    opts
    |> fetch_with_expiry()
    |> token_only()
  end

  @doc false
  @spec fetch_with_expiry(keyword(), GenServer.server()) ::
          {:ok, String.t(), integer()} | {:error, term()}
  def fetch_with_expiry(opts \\ [], server \\ __MODULE__) when is_list(opts) do
    GenServer.call(server, {:fetch, opts})
  end

  @doc "Clear the cached token, forcing a new token on next fetch."
  @spec clear() :: :ok
  def clear(server \\ __MODULE__) do
    GenServer.call(server, :clear)
  end

  @impl true
  def init(:ok), do: {:ok, %{token: nil, expires_at: 0, cache_key: nil}}

  @impl true
  def handle_call({:fetch, opts}, _from, state) do
    config = Config.load(opts)

    with {:ok, origin} <- Config.normalize_origin(config.origin),
         {:ok, signing_config} <- Config.signing_config(%{config | origin: origin}) do
      fetch_or_sign(signing_config, state)
    else
      {:error, _} = error -> {:reply, error, state}
    end
  end

  @impl true
  def handle_call(:clear, _from, _state) do
    {:reply, :ok, %{token: nil, expires_at: 0, cache_key: nil}}
  end

  defp fetch_or_sign(config, state) do
    cache_key = :crypto.hash(:sha256, :erlang.term_to_binary(config))

    if state.cache_key == cache_key and
         state.expires_at - System.system_time(:second) > @refresh_buffer_seconds do
      {:reply, {:ok, state.token, state.expires_at}, state}
    else
      case Token.generate_jwt_with_expiry(config) do
        {:ok, token, expires_at} ->
          new_state = %{token: token, expires_at: expires_at, cache_key: cache_key}
          {:reply, {:ok, token, expires_at}, new_state}

        {:error, _} = error ->
          {:reply, error, state}
      end
    end
  end

  defp token_only({:ok, token, _expires_at}), do: {:ok, token}
  defp token_only({:error, _} = error), do: error
end
