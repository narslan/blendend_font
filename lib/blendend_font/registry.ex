defmodule BlendendFont.Registry do
  @moduledoc false
  use GenServer

  alias BlendendFont.{Face, Family}

  @table :blendend_font_cache
  @font_exts ~w(.otf .ttf)

  # --- Client API ---

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @spec families() :: [Family.t()]
  def families do
    :ets.match_object(@table, {{:family, :_}, :_})
    |> Enum.map(fn {_key, family} -> family end)
    |> Enum.sort_by(& &1.family)
  end

  @spec family_names() :: [String.t()]
  def family_names do
    families() |> Enum.map(& &1.family)
  end

  @spec fetch(String.t() | atom()) :: {:ok, Family.t()} | {:error, :not_found}
  def fetch(id) do
    case :ets.lookup(@table, {:family, normalize_id(id)}) do
      [{{:family, _}, family}] -> {:ok, family}
      [] -> {:error, :not_found}
    end
  end

  @spec fetch(String.t() | atom(), String.t() | atom() | nil) ::
          {:ok, Face.t()} | {:error, :not_found}
  def fetch(id, style) do
    with {:ok, %Family{variations: variations}} <- fetch(id),
         %Face{} = face <- pick_variation(variations, style) do
      {:ok, face}
    else
      _ -> {:error, :not_found}
    end
  end

  @spec fetch_face(String.t() | atom()) :: {:ok, Face.t()} | {:error, :not_found}
  def fetch_face(face_id) do
    case :ets.lookup(@table, {:face, normalize_id(face_id)}) do
      [{{:face, _}, face}] -> {:ok, face}
      [] -> {:error, :not_found}
    end
  end

  @spec refresh() :: :ok
  def refresh do
    GenServer.call(__MODULE__, :refresh)
  end

  # --- Server Callbacks ---

  @impl true
  def init(_opts) do
    if :ets.whereis(@table) == :undefined do
      :ets.new(@table, [:set, :public, :named_table, read_concurrency: true])
    end

    load_fonts()
    {:ok, %{}}
  end

  @impl true
  def handle_call(:refresh, _from, state) do
    load_fonts()
    {:reply, :ok, state}
  end

  # --- Internals ---

  defp load_fonts do
    :ets.delete_all_objects(@table)

    faces =
      resolve_font_paths()
      |> Enum.flat_map(&list_font_files/1)
      |> Enum.uniq_by(&Path.expand/1)
      |> Enum.map(&build_face/1)

    for %Face{id: id} = face <- faces do
      :ets.insert(@table, {{:face, id}, face})
    end

    faces
    |> Enum.group_by(& &1.family)
    |> Enum.each(fn {family_name, family_faces} ->
      id = normalize_id(family_name)

      variations =
        Enum.sort_by(family_faces, fn %Face{weight: w, style: s} ->
          {w, s != "Regular", s}
        end)

      :ets.insert(
        @table,
        {{:family, id}, %Family{id: id, family: family_name, variations: variations}}
      )
    end)

    :ok
  end

  defp resolve_font_paths do
    configured =
      Application.get_env(:blendend_font, :font_paths, [])
      |> List.wrap()
      |> Enum.map(&Path.expand/1)

    system_paths =
      if Application.get_env(:blendend_font, :include_system_fonts, true) do
        default_system_paths()
      else
        []
      end

    (configured ++ system_paths)
    |> Enum.reject(&is_nil/1)
    |> Enum.uniq()
  end

  defp build_face(file) do
    base = file |> Path.basename() |> Path.rootname()
    {family, style} = split_family_style(base)

    %Face{
      id: normalize_id(base),
      family: family,
      style: style,
      weight: weight_from_style(style),
      path: Path.expand(file)
    }
  end

  defp default_system_paths do
    home = System.get_env("HOME")

    user_paths =
      if home do
        [
          Path.join(home, ".fonts"),
          Path.join(home, ".local/share/fonts"),
          Path.join(home, "Library/Fonts")
        ]
      else
        []
      end

    os_paths = [
      "/usr/local/share/fonts",
      "/usr/share/fonts",
      "/Library/Fonts",
      "/System/Library/Fonts"
    ]

    user_paths ++ os_paths
  end

  defp list_font_files(root) do
    if File.dir?(root) do
      root
      |> Path.join("**/*")
      |> Path.wildcard()
      |> Enum.filter(fn path ->
        File.regular?(path) and String.downcase(Path.extname(path)) in @font_exts
      end)
    else
      []
    end
  end

  defp split_family_style(base) do
    case String.split(base, "-", parts: 2) do
      [family, style] -> {humanize(family), humanize(style)}
      [family] -> {humanize(family), "Regular"}
    end
  end

  defp split_camel_case(string) do
    string
    |> String.replace(~r/([a-z0-9])([A-Z])/, "\\1 \\2")
    |> String.replace(~r/([A-Z]+)([A-Z][a-z])/, "\\1 \\2")
  end

  defp pick_variation([], _style), do: nil

  defp pick_variation(variations, nil) do
    Enum.find(variations, &(&1.style == "Regular")) || hd(variations)
  end

  defp pick_variation(variations, style) do
    target = style |> to_string() |> String.trim() |> String.downcase()
    Enum.find(variations, fn %Face{style: s} -> String.downcase(s) == target end)
  end

  defp weight_from_style(style) do
    compact =
      style
      |> String.downcase()
      |> String.replace(~r/[\s_-]+/, "")

    cond do
      String.contains?(compact, "thin") or String.contains?(compact, "hairline") -> 100
      String.contains?(compact, "extralight") or String.contains?(compact, "ultralight") -> 200
      String.contains?(compact, "light") -> 300
      String.contains?(compact, "medium") -> 500
      String.contains?(compact, "semibold") or String.contains?(compact, "demibold") -> 600
      String.contains?(compact, "extrabold") or String.contains?(compact, "ultrabold") -> 800
      String.contains?(compact, "bold") -> 700
      String.contains?(compact, "black") or String.contains?(compact, "heavy") -> 900
      true -> 400
    end
  end

  defp humanize(string) do
    string
    |> split_camel_case()
    |> String.replace(~r/[_-]+/, " ")
    |> String.split(~r/\s+/, trim: true)
    |> Enum.map_join(" ", fn
      <<first::utf8, rest::binary>> ->
        String.upcase(<<first::utf8>>) <> String.downcase(rest)

      other ->
        other
    end)
  end

  defp normalize_id(id) do
    id
    |> to_string()
    |> split_camel_case()
    |> String.downcase()
    |> String.replace(~r/[^a-z0-9]+/, "-")
    |> String.trim("-")
  end
end
