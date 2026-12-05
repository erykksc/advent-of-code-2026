import ExUnit.Assertions

defmodule Day05 do
  def parse(input) do
    input
    |> String.split()
    |> Enum.map(fn btn_str ->
      btn_str
      |> String.replace(["[", "]"], "")
      |> parse_button()
    end)
  end

  defp parse_button("bksp"), do: {:bksp, fn curr -> div(curr, 10) end}
  defp parse_button(<<"*", a>>), do: {:multiply, fn curr -> curr * (a - ?0) end}
  defp parse_button(<<"/", a>>), do: {:divide, fn curr -> div(curr, a - ?0) end}
  defp parse_button(<<a>>), do: {:append, fn curr -> curr * 10 + (a - ?0) end}

  defp parse_button("oct") do
    {
      :oct,
      fn curr ->
        Integer.to_string(curr, 8)
        |> String.to_integer()
      end
    }
  end

  defp parse_button(<<a::binary-size(1), "->", b::binary-size(1)>>) do
    {
      :replace,
      fn curr ->
        Integer.to_string(curr)
        |> String.replace(a, b)
        |> String.to_integer()
      end
    }
  end

  def solve_part_1(buttons) do
    for {_, a_fn} <- buttons,
        {_, b_fn} <- buttons,
        {_, c_fn} <- buttons,
        reduce: MapSet.new() do
      acc ->
        result = 0 |> a_fn.() |> b_fn.() |> c_fn.()

        MapSet.put(acc, result)
    end
    |> Enum.sum()
  end

  def solve_part_2(buttons) do
    seen = MapSet.new([0])
    frontier = MapSet.new([0])

    seen = reachable(buttons, seen, frontier)

    Enum.sum(seen)
  end

  defp reachable(buttons, seen, frontier) do
    next_frontier =
      for n <- frontier,
          {_, btn_fn} <- buttons,
          result = btn_fn.(n),
          result < 10_000,
          not MapSet.member?(seen, result),
          into: MapSet.new() do
        result
      end

    seen = MapSet.union(seen, next_frontier)

    if MapSet.size(next_frontier) == 0 do
      seen
    else
      reachable(buttons, seen, next_frontier)
    end
  end
end

example = "[9] [*9] [/2] [1->9] [oct] [bksp]"
example_buttons = Day05.parse(example)
assert Day05.solve_part_1(example_buttons) == 4268

input = "[1] [*6] [8] [0->5] [/3] [oct] [bksp] [1->9] [*7]"
buttons = Day05.parse(input)
IO.inspect(Day05.solve_part_1(buttons), label: "solution part 1")

assert Day05.solve_part_2(example_buttons) == 35_332_647
IO.inspect(Day05.solve_part_2(buttons), label: "solution part 2")
