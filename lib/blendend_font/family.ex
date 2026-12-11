defmodule BlendendFont.Family do
  @moduledoc """
  Represents a font family grouping one or more `%BlendendFont.Face{}` variations.
  """

  @enforce_keys [:id, :family, :variations]
  defstruct [:id, :family, :variations]

  @type t :: %__MODULE__{
          id: String.t(),
          family: String.t(),
          variations: [BlendendFont.Face.t()]
        }
end
