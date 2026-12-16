defmodule BlendendFont.SystemTest do
  use ExUnit.Case, async: false

  @moduletag :system_fonts

  import BlendendFont
  alias BlendendFont.{Face, Family}

  setup do
    prev_paths = Application.get_env(:blendend_font, :font_paths)
    prev_sys = Application.get_env(:blendend_font, :include_system_fonts)

    Application.put_env(:blendend_font, :font_paths, [])
    Application.put_env(:blendend_font, :include_system_fonts, true)
    :ok = BlendendFont.refresh()

    on_exit(fn ->
      Application.put_env(:blendend_font, :font_paths, prev_paths || [])
      Application.put_env(:blendend_font, :include_system_fonts, prev_sys || false)
      BlendendFont.refresh()
    end)

    :ok
  end

  test "discovers real font families on the host filesystem" do
    families = BlendendFont.families()
    assert families != []

    for %Family{id: id, family: name, variations: variations} <- families do
      assert is_binary(id) and id != ""
      assert is_binary(name) and name != ""
      assert variations != []

      for %Face{path: path} <- variations do
        assert File.regular?(path)
        assert String.downcase(Path.extname(path)) in ~w(.otf .ttf)
      end
    end
  end

  test "loads discovered real fonts into Blendend NIF via font/3 and face/2 macros" do
    [%Family{family: family_name, variations: [%Face{id: face_id, style: style} | _]} | _] =
      BlendendFont.families()

    # Verify macro loading by family + style
    loaded_font = font(family_name, 24.0, style)
    assert is_reference(loaded_font) or is_struct(loaded_font)

    # Verify macro loading by face ID
    loaded_by_id = font_face(face_id, 18.0)
    assert is_reference(loaded_by_id) or is_struct(loaded_by_id)

    # Verify raw Blendend.Text.Face loading via face/2 macro
    raw_face = face(family_name, style)
    assert is_reference(raw_face) or is_struct(raw_face)
  end
end
