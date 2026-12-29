defmodule HouseRules.Paths do
  @moduledoc """
  The scope of a check, as path prefixes under its `paths` param.

  Credo's `files` param is left for a project's exceptions. A project that sets
  `files: %{excluded: [...]}` on a check replaces the check's default `files`.
  """

  @doc """
  True when `filename` starts with one of `prefixes`.

  Credo names a file relative to the directory it runs in. A file outside that
  directory has an absolute name, which matches a prefix at any depth.
  """
  @spec under?(String.t(), [String.t()]) :: boolean()
  def under?(filename, prefixes) do
    Enum.any?(prefixes, &under_one?(filename, &1))
  end

  defp under_one?(filename, prefix) do
    case Path.type(filename) do
      :relative -> filename |> String.trim_leading("./") |> String.starts_with?(prefix)
      _absolute -> String.contains?(filename, "/" <> prefix)
    end
  end
end
