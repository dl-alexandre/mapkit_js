#!/usr/bin/env elixir

Mix.install([
  {:mapkit_js, path: "."},
  {:dotenv, "~> 3.0"},
  {:plug_cowboy, "~> 2.7"}
])

Dotenv.load()

defmodule MapkitJSDemo.Router do
  use Plug.Router

  plug(Plug.Logger)
  plug(:match)
  plug(:dispatch)

  get "/" do
    conn
    |> Plug.Conn.put_resp_content_type("text/html")
    |> Plug.Conn.send_file(200, Path.expand("demo/index.html", File.cwd!()))
  end

  get "/token" do
    case MapkitJS.authorization_callback_payload(origin: request_origin(conn)) do
      {:ok, payload} ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(payload))

      {:error, reason} ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(500, Jason.encode!(%{error: inspect(reason)}))
    end
  end

  match _ do
    Plug.Conn.send_resp(conn, 404, "not found")
  end

  defp request_origin(conn) do
    case Plug.Conn.get_req_header(conn, "origin") do
      [origin | _] -> origin
      [] -> local_origin(conn)
    end
  end

  defp local_origin(conn) do
    scheme = Atom.to_string(conn.scheme)
    host = conn.host
    port = conn.port

    default_port? = (scheme == "http" and port == 80) or (scheme == "https" and port == 443)

    if default_port? do
      "#{scheme}://#{host}"
    else
      "#{scheme}://#{host}:#{port}"
    end
  end
end

Application.put_env(:mapkit_js, :team_id, System.get_env("APPLE_TEAM_ID"))
Application.put_env(:mapkit_js, :key_id, System.get_env("MAPKIT_KEY_ID"))
Application.put_env(:mapkit_js, :private_key_path, System.get_env("MAPKIT_PRIVATE_KEY_PATH"))

case System.get_env("MAPKIT_TOKEN_TTL_SECONDS") do
  nil -> :ok
  ttl -> Application.put_env(:mapkit_js, :token_ttl_seconds, String.to_integer(ttl))
end

port = 4002

{:ok, _} = Plug.Cowboy.http(MapkitJSDemo.Router, [], port: port)

IO.puts("MapKit JS demo running at http://127.0.0.1:#{port}")
IO.puts("Press Ctrl+C twice to stop.")

Process.sleep(:infinity)
