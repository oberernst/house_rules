defmodule HouseRules.NoSleepInTestsTest do
  use Credo.Test.Case

  alias HouseRules.NoSleepInTests

  test "Process.sleep and :timer.sleep in a test file are issues" do
    """
    defmodule SampleTest do
      test "waits" do
        Process.sleep(50)
        :timer.sleep(50)
      end
    end
    """
    |> to_source_file("test/sample_test.exs")
    |> run_check(NoSleepInTests)
    |> assert_issues_match([
      %{line_no: 3, trigger: "Process.sleep"},
      %{line_no: 4, trigger: ":timer.sleep"}
    ])
  end

  test "a stand-in process parked forever is clean" do
    """
    defmodule SampleTest do
      test "the monitor fires" do
        pid = spawn(fn -> Process.sleep(:infinity) end)
        assert Process.alive?(pid)
      end
    end
    """
    |> to_source_file("test/sample_test.exs")
    |> run_check(NoSleepInTests)
    |> refute_issues()
  end

  test "a sleep outside the covered paths is clean" do
    """
    defmodule Sample do
      def wait, do: Process.sleep(50)
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(NoSleepInTests)
    |> refute_issues()
  end

  test "the paths param moves the scope" do
    """
    defmodule Sample do
      def wait, do: Process.sleep(50)
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(NoSleepInTests, paths: ["lib/"])
    |> assert_issue(%{line_no: 2})
  end

  test "assert_receive and a monitor are clean" do
    """
    defmodule SampleTest do
      test "waits" do
        ref = Process.monitor(pid())
        assert_receive {:DOWN, ^ref, :process, _pid, :normal}
      end
    end
    """
    |> to_source_file("test/sample_test.exs")
    |> run_check(NoSleepInTests)
    |> refute_issues()
  end
end
