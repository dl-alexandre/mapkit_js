defmodule MapkitJS.Error do
  @moduledoc "Structured error returned from MapKit JS token generation helpers."

  defexception [:message, :details]

  @type t :: %__MODULE__{message: String.t(), details: term()}

  @spec invalid_origin(term()) :: t()
  def invalid_origin(origin) do
    %__MODULE__{
      message: "invalid origin — expected a fully qualified origin such as https://example.com",
      details: origin
    }
  end
end
