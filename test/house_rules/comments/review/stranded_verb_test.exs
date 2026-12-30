defmodule HouseRules.Comments.Review.StrandedVerbTest do
  use ExUnit.Case, async: true

  alias HouseRules.Comments.Review
  alias HouseRules.Comments.Review.StrandedVerb

  @flags [
    {"a fronted object and a pronoun", "The device's profile says which features it uses.",
     "which features it uses"},
    {"a wh-word and a pronoun", "The guide explains how it works.", "how it works"},
    {"a short noun subject", "Logs what the person asked.", "what the person asked"},
    {"a place asked about", "The index records where the file lives.", "where the file lives"},
    {"a plural noun subject", "The table lists what the workers need.", "what the workers need"},
    {"inline code as the subject", "Returns the rows, which `_` reads.", "which `_` reads"},
    {"a passive verb", "The log shows why the request was rejected.",
     "why the request was rejected"},
    {"a modal verb", "The schema lists what the field can take.", "what the field can take"},
    {"a degree and a noun subject", "Measures how fast a node responds.",
     "how fast a node responds"},
    {"a wh-word as the subject", "Here's what's happening.", "what's happening"},
    {"a causative after the wh-word", "That's what makes it work.", "what makes it work"},
    {"a generic head", "The retry count is the part that matters.", "part that matters"},
    {"a relative clause on a pronoun", "The worker closes the file it opened.",
     "the file it opened"},
    {"a relative clause with its relativizer", "Returns the features that it uses.",
     "the features that it uses"},
    {"a relative clause on a longer head", "Removes every stale lock they hold.",
     "every stale lock they hold"},
    {"a clause that closes a first sentence", "Reports what it produced. The caller retries.",
     "what it produced"},
    {"a clause without a full stop", "resumes where it stopped", "where it stopped"}
  ]

  @passes [
    {"an intransitive verb", "The server crashed."},
    {"a content noun", "The profile lists the device's features."},
    {"a clause that continues", "The profile says which features it uses on a shared channel."},
    {"a condition", "Returns `:error` when it fails."},
    {"a predicate adjective", "Keeps the row where the count is zero."},
    {"a located head", "Reports the line where the error occurred."},
    {"a located head of two words", "Names the file system where the file is located."},
    {"a head of order", "Callbacks run in the order they were registered."},
    {"a relative pronoun as the subject", "The plug halts the conn, which closes the socket."},
    {"a pronoun as the object", "Runs after the caller marked it unused."},
    {"a pronoun as the object of a relative clause",
     "The plug halts the conn, which gives it priority."},
    {"a preposition before the relative pronoun",
     "Returns the module in which they are defined."},
    {"a verbless concession", "Sorts the rows whatever the column order."},
    {"a question", "How does it work?"}
  ]

  for {shape, sentence, clause} <- @flags do
    test "finds #{shape}" do
      assert StrandedVerb.find(unquote(sentence)) == unquote(clause)
    end
  end

  for {shape, sentence} <- @passes do
    test "passes #{shape}" do
      assert StrandedVerb.find(unquote(sentence)) == nil
    end
  end

  test "a review reports the clause under the convention, on the comment's line" do
    source = """
    defmodule Example do
      # The profile lists which features it uses.
      defp row, do: 1
    end
    """

    assert [%{check: :stranded_verb, line: 2, message: "a stranded verb: which features it uses"}] =
             Review.review("lib/example.ex", source)
  end

  test "a quoted clause passes" do
    source = """
    defmodule Example do
      @moduledoc "Reports a sentence such as \\"which features it uses\\"."
    end
    """

    assert Review.review("lib/example.ex", source) == []
  end
end
