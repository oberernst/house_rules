defmodule HouseRules.Comments.TemplatesTest do
  use ExUnit.Case, async: true

  alias HouseRules.Comments.Templates

  test "a template comment that breaks a convention is an issue naming the convention" do
    source = "<div>\n  <%!-- TODO: total. --%>\n</div>\n"

    assert [%Credo.Issue{line_no: 2, filename: "lib/show.html.heex", message: message}] =
             Templates.issues("lib/show.html.heex", source)

    assert message =~ "(marker)"
  end

  @tag :tmp_dir
  test "templates under a root are found at any depth, and other files are left out", %{
    tmp_dir: dir
  } do
    nested = Path.join(dir, "lib/app_web/live")
    File.mkdir_p!(nested)
    template = Path.join(nested, "show.html.heex")
    File.write!(template, "<div></div>\n")

    nested
    |> Path.join("show.ex")
    |> File.write!("defmodule Show do\nend\n")

    assert Templates.templates(dir, ["lib"]) == [Path.relative_to_cwd(template)]
  end

  test "a template without comments is clean" do
    assert Templates.issues("lib/show.html.heex", "<div>{@total}</div>\n") == []
  end
end
