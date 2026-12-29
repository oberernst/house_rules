defmodule HouseRules.Comments.Review.Cache do
  @moduledoc """
  Keeps one review of each file for the length of a Credo run.

  Credo runs every check over every file, and the comment checks of one file
  read the same review. The reviews live in an unlinked agent, which outlasts
  the task that starts it.
  """

  alias HouseRules.Comments.Review
  alias HouseRules.Comments.Review.Offense

  @doc "The offenses of `source`, reviewed once per file and content."
  @spec offenses(String.t(), String.t()) :: [Offense.t()]
  def offenses(file, source) do
    key = {file, :erlang.phash2(source)}

    Agent.get_and_update(agent(), __MODULE__, :fetch, [key, file, source], :infinity)
  end

  @doc false
  @spec fetch(map(), term(), String.t(), String.t()) :: {[Offense.t()], map()}
  def fetch(reviews, key, file, source) do
    case reviews do
      %{^key => offenses} ->
        {offenses, reviews}

      _missing ->
        offenses = Review.review(file, source)

        {offenses, Map.put(reviews, key, offenses)}
    end
  end

  defp agent do
    case Agent.start(fn -> %{} end, name: __MODULE__) do
      {:ok, pid} -> pid
      {:error, {:already_started, pid}} -> pid
    end
  end
end
