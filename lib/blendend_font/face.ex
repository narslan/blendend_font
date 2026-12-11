defmodule BlendendFont.Face do
  @moduledoc """
  Represents a single font file on disk (e.g. Regular, Bold, Italic).
  """

  @enforce_keys [:id, :family, :style, :weight, :path]
  defstruct [:id, :family, :style, :weight, :path]

  @type t :: %__MODULE__{
          id: String.t(),
          family: String.t(),
          style: String.t(),
          weight: integer(),
          path: String.t()
        }
end
