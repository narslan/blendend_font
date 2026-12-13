defmodule BlendendFontTest do
  use ExUnit.Case, async: false

  alias BlendendFont.{Face, Family}

  setup do
    tmp_dir =
      Path.join(
        System.tmp_dir!(),
        "blendend_font_test_#{System.unique_integer([:positive])}"
      )

    File.mkdir_p!(tmp_dir)

    files = [
      "AlegreyaSans-Regular.ttf",
      "AlegreyaSans-Bold.ttf",
      "AlegreyaSans-Light.otf",
      "MapleMono.ttf",
      "IBM_Plex_Mono-SemiBold.otf",
      "ignore_me.txt"
    ]

    for file <- files do
      File.write!(Path.join(tmp_dir, file), "dummy font bytes")
    end

    prev_paths = Application.get_env(:blendend_font, :font_paths)
    prev_sys = Application.get_env(:blendend_font, :include_system_fonts)

    Application.put_env(:blendend_font, :include_system_fonts, false)
    Application.put_env(:blendend_font, :font_paths, [tmp_dir])
    :ok = BlendendFont.refresh()

    on_exit(fn ->
      File.rm_rf!(tmp_dir)
      Application.put_env(:blendend_font, :font_paths, prev_paths || [])
      Application.put_env(:blendend_font, :include_system_fonts, prev_sys || false)
      BlendendFont.refresh()
    end)

    %{tmp_dir: tmp_dir}
  end

  describe "families/0 and family_names/0" do
    test "lists discovered families sorted alphabetically, ignoring non-font files" do
      names = BlendendFont.family_names()
      assert names == ["Alegreya Sans", "Ibm Plex Mono", "Maple Mono"]

      families = BlendendFont.families()
      assert length(families) == 3
      assert Enum.all?(families, &match?(%Family{}, &1))
    end

    test "sorts variations within a family by weight" do
      {:ok, %Family{variations: variations}} = BlendendFont.fetch("Alegreya Sans")

      assert Enum.map(variations, & &1.style) == ["Light", "Regular", "Bold"]
      assert Enum.map(variations, & &1.weight) == [300, 400, 700]
    end
  end

  describe "fetch/1 and fetch/2" do
    test "fetches a family by slug, CamelCase, or human-readable name" do
      assert {:ok, %Family{id: "ibm-plex-mono", family: "Ibm Plex Mono"}} =
               BlendendFont.fetch("IBM Plex Mono")

      assert {:ok, %Family{id: "alegreya-sans"}} = BlendendFont.fetch("AlegreyaSans")
      assert {:ok, %Family{id: "alegreya-sans"}} = BlendendFont.fetch("alegreya-sans")
    end

    test "returns {:error, :not_found} for unknown family" do
      assert {:error, :not_found} = BlendendFont.fetch("NonExistentFont")
    end

    test "fetches default Regular variation when style is nil" do
      assert {:ok, %Face{style: "Regular", weight: 400}} =
               BlendendFont.fetch("Alegreya Sans", nil)
    end

    test "fetches specific style case-insensitively" do
      assert {:ok, %Face{style: "Bold", weight: 700, path: path}} =
               BlendendFont.fetch("alegreya-sans", "bold")

      assert String.ends_with?(path, "AlegreyaSans-Bold.ttf")
    end

    test "returns {:error, :not_found} when requested style does not exist in family" do
      assert {:error, :not_found} = BlendendFont.fetch("Maple Mono", "Bold")
    end
  end

  describe "fetch_face/1" do
    test "looks up a specific face by normalized filename slug" do
      assert {:ok, %Face{id: "ibm-plex-mono-semi-bold", style: "Semi Bold", weight: 600}} =
               BlendendFont.fetch_face("IBM_Plex_Mono-SemiBold")

      assert {:ok, %Face{id: "maple-mono", style: "Regular"}} =
               BlendendFont.fetch_face("maple-mono")
    end

    test "returns {:error, :not_found} for unknown face ID" do
      assert {:error, :not_found} = BlendendFont.fetch_face("missing-face")
    end
  end

  describe "refresh/0" do
    test "picks up newly added font files on disk", %{tmp_dir: tmp_dir} do
      assert {:error, :not_found} = BlendendFont.fetch("NewFont")

      File.write!(Path.join(tmp_dir, "NewFont-Italic.ttf"), "dummy")
      assert :ok = BlendendFont.refresh()

      assert {:ok, %Face{family: "New Font", style: "Italic"}} =
               BlendendFont.fetch("NewFont", "Italic")
    end
  end

  describe "macro path resolution helpers" do
    test "__font_path__/2 resolves existing family and raises ArgumentError when missing", %{
      tmp_dir: tmp_dir
    } do
      assert BlendendFont.__font_path__("Maple Mono", nil) == Path.join(tmp_dir, "MapleMono.ttf")
      assert BlendendFont.__font_path__("MapleMono", nil) == Path.join(tmp_dir, "MapleMono.ttf")

      assert_raise ArgumentError, ~r/unknown font family/, fn ->
        BlendendFont.__font_path__("UnknownFamily", "Regular")
      end
    end

    test "__face_path__/1 resolves existing face and raises ArgumentError when missing", %{
      tmp_dir: tmp_dir
    } do
      assert BlendendFont.__face_path__("alegreya-sans-light") ==
               Path.join(tmp_dir, "AlegreyaSans-Light.otf")

      assert_raise ArgumentError, ~r/unknown font face/, fn ->
        BlendendFont.__face_path__("unknown-face")
      end
    end
  end
end
