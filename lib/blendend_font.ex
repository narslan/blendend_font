defmodule BlendendFont do
  @moduledoc """
  Font discovery and `blendend` font loading.

  `import BlendendFont` to use `font/2`, `font/3`, and `font_face/2`
  in Blendend drawing code.
  """

  alias BlendendFont.{Face, Family, Registry}

  @doc """
  List all discovered font families, 
  returns a list of %BlendendFont.Family{} structs
  BlendendFont.families()
  """
  @spec families() :: [Family.t()]
  defdelegate families(), to: Registry

  @doc """
  List all family display names
  ## Examples

      iex> BlendendFont.family_names()
      ["Alegreya Sans", "IBM Plex Mono", "Maple Mono"]
  """
  @spec family_names() :: [String.t()]
  defdelegate family_names(), to: Registry

  @doc """
  Fetches a `%BlendendFont.Family{}` metadata struct grouping all discovered
  style variations for a font family.

  Accepts a human-readable family name (`"Alegreya Sans"`), CamelCase
  (`"AlegreyaSans"`), or normalized slug (`"alegreya-sans"`).

  ## Examples

      iex> {:ok, family} = BlendendFont.fetch("Maple Mono")
      iex> Enum.map(family.variations, & &1.style)
      ["Regular", "Bold"]
  """
  @spec fetch(String.t() | atom()) :: {:ok, Family.t()} | {:error, :not_found}
  defdelegate fetch(id), to: Registry

  @doc """
  Fetches a `%BlendendFont.Face{}` metadata struct for a specific family and style.

  Pass `nil` for `style` to select the `"Regular"` variation (or the first
  available variation if `"Regular"` is absent).

  Use this when you need the file `:path` on disk—for example, to pass into
  `Blendend.Text.Face.load!/1` with custom OpenType features.

  ## Examples

      {:ok, %{path: path}} = BlendendFont.fetch("LXGW WenKai TC", "Regular")
      face = Blendend.Text.Face.load!(path)
      font = Blendend.Text.Font.create_with_features!(face, 282.0, [{"subs", 1}])
  """
  @spec fetch(String.t() | atom(), String.t() | atom() | nil) ::
          {:ok, Face.t()} | {:error, :not_found}
  defdelegate fetch(id, style), to: Registry

  @doc """
  Fetches a `%BlendendFont.Face{}` metadata struct directly by its normalized
  filename slug (without extension).

  Useful when a font file does not follow the `"Family-Style"` naming convention
  or when selecting a specific face ID from a LiveView dropdown.

  ## Examples

      {:ok, face_meta} = BlendendFont.fetch_face("lxgw-wen-kai-tc-regular")
      face_meta.path
      #=> "/home/user/.fonts/LXGW_WenKai_TC/LXGWWenKaiTC-Regular.ttf"
  """
  @spec fetch_face(String.t() | atom()) :: {:ok, Face.t()} | {:error, :not_found}
  defdelegate fetch_face(face_id), to: Registry

  @doc """
  Loads and returns a native `Blendend.Text.Face` for a family and optional style.

  Use this instead of `font/3` when you need to configure OpenType features via
  `Blendend.Text.Font.create_with_features!/3` or inspect face metrics before
  sizing.

  ## Examples

      import BlendendFont

      raw_face = face("LXGW WenKai TC", "Regular")
      font = Blendend.Text.Font.create_with_features!(raw_face, 282.0, [{"subs", 1}])
  """
  defmacro face(family, style \\ nil) do
    quote do
      BlendendFont.__font_path__(unquote(family), unquote(style))
      |> Blendend.Text.Face.load!()
    end
  end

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
