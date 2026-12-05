import ExUnit.Assertions

defmodule Day05 do
  def parse(input) do
    input
    |> String.split()
    |> Enum.map(fn btnStr ->
      case String.replace(btnStr, ["[", "]"], "") do
        "oct" ->
          {
            :oct,
            fn curr ->
              Integer.to_string(curr, 8)
              |> String.to_integer()
            end
          }

        "bksp" ->
          {:bksp, fn curr -> div(curr, 10) end}

        <<"*", a>> ->
          {:multiply, fn curr -> curr * (a - ?0) end}

        <<"/", a>> ->
          {:divide, fn curr -> div(curr, a - ?0) end}

        <<a::binary-size(1), "->", b::binary-size(1)>> ->
          {
            :replace,
            fn curr ->
              Integer.to_string(curr)
              |> String.replace(a, b)
              |> String.to_integer()
            end
          }

        <<a>> ->
          {
            :append,
            fn curr ->
              curr * 10 + (a - ?0)
            end
          }
      end
    end)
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
    new = MapSet.new([0])

    {seen, _} = solve_part_2(buttons, seen, new)

    Enum.sum(seen)
  end

  def solve_part_2(buttons, seen, new) do
    transformed =
      Enum.flat_map(new, fn n ->
        buttons
        |> Enum.map(fn {_, btn_fn} -> btn_fn.(n) end)
      end)

    new =
      Enum.reduce(transformed, MapSet.new(), fn n, acc ->
        if MapSet.member?(seen, n) or n >= 10000 do
          acc
        else
          MapSet.put(acc, n)
        end
      end)

    seen =
      Enum.reduce(new, seen, fn n, acc -> MapSet.put(acc, n) end)

    if MapSet.size(new) == 0 do
      {seen, new}
    else
      solve_part_2(buttons, seen, new)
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
