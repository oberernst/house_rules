defmodule HouseRules.MoxVerifyOnExitTest do
  use Credo.Test.Case

  alias HouseRules.MoxVerifyOnExit

  test "a support file that uses Mox is clean" do
    """
    defmodule Sample.Mocks do
      Mox.defmock(Sample.HTTPMock, for: Sample.HTTP)
    end
    """
    |> to_source_file("test/support/mocks.ex")
    |> run_check(MoxVerifyOnExit)
    |> refute_issues()
  end

  test "a module importing Mox without verify_on_exit! is an issue" do
    """
    defmodule SampleTest do
      use ExUnit.Case, async: true
      import Mox

      test "x", do: expect(HTTPMock, :request, 1, fn _ -> :ok end)
    end
    """
    |> to_source_file("test/sample_test.exs")
    |> run_check(MoxVerifyOnExit)
    |> assert_issue(%{line_no: 3, trigger: "Mox"})
  end

  test "a module calling Mox remotely without verify_on_exit! is an issue" do
    """
    defmodule SampleTest do
      use ExUnit.Case, async: true

      test "x", do: Mox.expect(HTTPMock, :request, 1, fn _ -> :ok end)
    end
    """
    |> to_source_file("test/sample_test.exs")
    |> run_check(MoxVerifyOnExit)
    |> assert_issue(%{line_no: 4, trigger: "Mox"})
  end

  test "a Mox module with setup :verify_on_exit! is clean" do
    """
    defmodule SampleTest do
      use ExUnit.Case, async: true
      import Mox

      setup :verify_on_exit!

      test "x", do: expect(HTTPMock, :request, 1, fn _ -> :ok end)
    end
    """
    |> to_source_file("test/sample_test.exs")
    |> run_check(MoxVerifyOnExit)
    |> refute_issues()
  end

  test "a module without Mox is clean" do
    """
    defmodule SampleTest do
      use ExUnit.Case, async: true

      test "x", do: assert(true)
    end
    """
    |> to_source_file("test/sample_test.exs")
    |> run_check(MoxVerifyOnExit)
    |> refute_issues()
  end
end
