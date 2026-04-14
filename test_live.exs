#!/usr/bin/env elixir

Mix.install([
  {:mapkit_js, path: "."},
  {:dotenv, "~> 3.0"}
])

Dotenv.load()

defmodule MapkitJSLiveTest do
  def run do
    IO.puts("=" <> String.duplicate("=", 70))
    IO.puts("MAPKIT JS LIVE TEST")
    IO.puts("=" <> String.duplicate("=", 70))
    IO.puts("")

    configure_from_env()

    {:ok, _} = Application.ensure_all_started(:mapkit_js)
    IO.puts("✅ MapKit JS application started")
    IO.puts("")

    IO.puts("Configuration:")
    IO.puts("  Team ID: #{System.get_env("APPLE_TEAM_ID") || "NOT SET"}")
    IO.puts("  Key ID: #{System.get_env("MAPKIT_KEY_ID") || "NOT SET"}")
    IO.puts("  Origin: #{System.get_env("MAPKIT_ORIGIN") || "NOT SET"}")
    IO.puts("  Key File: #{System.get_env("MAPKIT_PRIVATE_KEY_PATH") || "NOT SET"}")
    IO.puts("")

    IO.puts("► Test 1: Token Generation")
    IO.puts(String.duplicate("-", 50))

    case MapkitJS.token() do
      {:ok, token} ->
        IO.puts("✅ Token generated successfully")
        IO.puts("   Length: #{String.length(token)} characters")
        IO.puts("   Preview: #{String.slice(token, 0, 60)}...")

      {:error, reason} ->
        IO.puts("❌ Token generation failed")
        IO.puts("   Reason: #{inspect(reason)}")
    end

    IO.puts("")
    IO.puts("► Test 2: Authorization Callback Payload")
    IO.puts(String.duplicate("-", 50))

    case MapkitJS.authorization_callback_payload() do
      {:ok, payload} ->
        IO.puts("✅ Callback payload generated")
        IO.puts("   expires_in: #{payload.expires_in}")
        IO.puts("   origin: #{payload.origin}")

      {:error, reason} ->
        IO.puts("❌ Callback payload failed")
        IO.puts("   Reason: #{inspect(reason)}")
    end

    IO.puts("")
    IO.puts("=" <> String.duplicate("=", 70))
    IO.puts("Test complete")
    IO.puts("=" <> String.duplicate("=", 70))
  end

  defp configure_from_env do
    Application.put_env(:mapkit_js, :team_id, System.get_env("APPLE_TEAM_ID"))
    Application.put_env(:mapkit_js, :key_id, System.get_env("MAPKIT_KEY_ID"))
    Application.put_env(:mapkit_js, :private_key_path, System.get_env("MAPKIT_PRIVATE_KEY_PATH"))
    Application.put_env(:mapkit_js, :origin, System.get_env("MAPKIT_ORIGIN"))

    case System.get_env("MAPKIT_TOKEN_TTL_SECONDS") do
      nil -> :ok
      ttl -> Application.put_env(:mapkit_js, :token_ttl_seconds, String.to_integer(ttl))
    end
  end
end

MapkitJSLiveTest.run()
