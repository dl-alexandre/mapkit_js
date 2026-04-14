defmodule MapkitJS.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [MapkitJS.TokenCache]

    Supervisor.start_link(children, strategy: :one_for_one, name: MapkitJS.Supervisor)
  end
end
