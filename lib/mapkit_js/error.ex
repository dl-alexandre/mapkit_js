defmodule MapkitJS.Error do
  @moduledoc "Structured error returned from MapKit JS token generation helpers."

  defexception [:message, :details]

  @type t :: %__MODULE__{message: String.t(), details: term()}

  @spec invalid_origin(term()) :: t()
  def invalid_origin(origin) do
    %__MODULE__{
      message:
        "invalid origin — expected a domain, wildcard domain, comma-separated list, or HTTP(S) origin URL",
      details: origin
    }
  end

  @spec invalid_token_ttl(term()) :: t()
  def invalid_token_ttl(ttl) do
    %__MODULE__{
      message: "invalid token TTL — expected a positive number of seconds",
      details: ttl
    }
  end
end
