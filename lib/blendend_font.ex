defmodule BlendendFont do
  @moduledoc """
  Font discovery and `blendend` font loading.

  `import BlendendFont` to use `font/2`, `font/3`, and `font_face/2`
  in Blendend drawing code.
  """

  alias BlendendFont.{Face, Family, Registry}

  @spec families() :: [Family.t()]
  defdelegate families(), to: Registry

  @spec family_names() :: [String.t()]
  defdelegate family_names(), to: Registry

  @spec fetch(String.t() | atom()) :: {:ok, Family.t()} | {:error, :not_found}
  defdelegate fetch(id), to: Registry

  @spec fetch(String.t() | atom(), String.t() | atom() | nil) ::
          {:ok, Face.t()} | {:error, :not_found}
  defdelegate fetch(id, style), to: Registry

  @spec fetch_face(String.t() | atom()) :: {:ok, Face.t()} | {:error, :not_found}
  defdelegate fetch_face(face_id), to: Registry

  @spec refresh() :: :ok
  defdelegate refresh(), to: Registry

  @doc """
  Loads a `Blendend.Text.Font` by family name/slug and size, with an optional style.

      import BlendendFont

      font("Alegreya Sans", 28.0)
      font("AlegreyaSans", 28.0, "Bold")
  """
  defmacro font(family, size, style \\ nil) do
    quote do
      Blendend.Draw.load_font(
        BlendendFont.__font_path__(unquote(family), unquote(style)),
        unquote(size)
      )
    end
  end

  @doc """
  Loads a `Blendend.Text.Font` directly by face ID (derived from filename).

      import BlendendFont

      font_face("maplemono-regular", 16.0)
  """
  defmacro font_face(face_id, size) do
    quote do
      Blendend.Draw.load_font(
        BlendendFont.__face_path__(unquote(face_id)),
        unquote(size)
      )
    end
  end

  @doc false
  def __font_path__(family, style) do
    case Registry.fetch(family, style) do
      {:ok, %Face{path: path}} ->
        path

      {:error, :not_found} ->
        raise ArgumentError,
              "unknown font family #{inspect(family)} (style: #{inspect(style)})"
    end
  end

  @doc false
  def __face_path__(face_id) do
    case Registry.fetch_face(face_id) do
      {:ok, %Face{path: path}} ->
        path

      {:error, :not_found} ->
        raise ArgumentError, "unknown font face #{inspect(face_id)}"
    end
  end
end
