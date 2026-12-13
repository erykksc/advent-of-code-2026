import ExUnit.Assertions

defmodule Day11 do
  defp range_above(_range = {start, stop}, x) do
    if x >= stop do
      :empty_range
    else
      {max(x + 1, start), stop}
    end
  end

  defp range_under(_range = {start, stop}, x) do
    if x <= start do
      :empty_range
    else
      {start, min(x - 1, stop)}
    end
  end

  def range_to_list(_range = {start, stop}) do
    Enum.to_list(start..stop)
  end

  def range_count(_range = {start, stop}) do
    stop - start + 1
  end

  defp parse_line(["acc", "+", x]), do: fn acc -> acc + String.to_integer(x) end

  defp parse_line(["acc", "+", x, "if", "acc", ">", y]) do
    x_int = String.to_integer(x)
    y_int = String.to_integer(y)
    fn acc -> if acc > y_int, do: acc + x_int, else: acc end
  end

  defp parse_line(["acc", "+", x, "if", "acc", "<", y]) do
    x_int = String.to_integer(x)
    y_int = String.to_integer(y)
    fn acc -> if acc < y_int, do: acc + x_int, else: acc end
  end

  defp parse_line([x, "-", "acc"]), do: fn acc -> String.to_integer(x) - acc end

  defp parse_line([x, "-", "acc", "if", "acc", "<", y]) do
    x_int = String.to_integer(x)
    y_int = String.to_integer(y)
    fn acc -> if acc < y_int, do: x_int - acc, else: acc end
  end

  defp parse_line([x, "-", "acc", "if", "acc", ">", y]) do
    x_int = String.to_integer(x)
    y_int = String.to_integer(y)
    fn acc -> if acc > y_int, do: x_int - acc, else: acc end
  end

  defp parse_line_inverse(["acc", "+", x_str]) do
    x = String.to_integer(x_str)
    fn {start, stop} -> [{start - x, stop - x}] end
  end

  defp parse_line_inverse(["acc", "+", x_str, "if", "acc", ">", y_str]) do
    x = String.to_integer(x_str)
    y = String.to_integer(y_str)

    fn {start, stop} ->
      [range_above({start - x, stop - x}, y), range_under({start, stop}, y + 1)]
    end
  end

  defp parse_line_inverse(["acc", "+", x_str, "if", "acc", "<", y_str]) do
    x = String.to_integer(x_str)
    y = String.to_integer(y_str)

    fn {start, stop} ->
      [range_under({start - x, stop - x}, y), range_above({start, stop}, y - 1)]
    end
  end

  defp parse_line_inverse([x_str, "-", "acc"]) do
    x = String.to_integer(x_str)

    fn {start, stop} ->
      translated = {min(x - start, x - stop), max(x - start, x - stop)}
      [translated]
    end
  end

  defp parse_line_inverse([x_str, "-", "acc", "if", "acc", "<", y_str]) do
    x = String.to_integer(x_str)
    y = String.to_integer(y_str)

    fn {start, stop} ->
      translated = {min(x - start, x - stop), max(x - start, x - stop)}
      [range_under(translated, y), range_above({start, stop}, y - 1)]
    end
  end

  defp parse_line_inverse([x_str, "-", "acc", "if", "acc", ">", y_str]) do
    x = String.to_integer(x_str)
    y = String.to_integer(y_str)

    fn {start, stop} ->
      translated = {min(x - start, x - stop), max(x - start, x - stop)}
      [range_above(translated, y), range_under({start, stop}, y + 1)]
    end
  end

  def parse(input) do
    instructions =
      input
      |> String.split("\n")
      |> Enum.reject(&(&1 == ""))
      |> Enum.map(fn line -> String.replace_prefix(line, "acc = ", "") end)
      |> Enum.map(&String.split/1)
      |> Enum.map(&parse_line/1)

    fn item ->
      Enum.reduce(instructions, item, fn instruction, acc ->
        instruction.(acc)
      end)
    end
  end

  @doc """
  To drastically speed up computation, parse_inverse operates on ranges instead of integers
  """
  def parse_inverse(input) do
    instructions =
      input
      |> String.split("\n")
      |> Enum.reject(&(&1 == ""))
      |> Enum.map(fn line -> String.replace_prefix(line, "acc = ", "") end)
      |> Enum.map(&String.split/1)
      |> Enum.map(&parse_line_inverse/1)

    instructions = Enum.reverse(instructions)

    fn location_id ->
      instructions
      |> Enum.reduce(
        MapSet.new([{location_id, location_id}]),
        fn instruction, candidate_ranges ->
          candidate_ranges
          |> Enum.flat_map(instruction)
          |> Enum.reject(fn range -> range == :empty_range end)
          |> Enum.map(fn {start, stop} -> {min(start, stop), max(start, stop)} end)
          # sort in tuples check in elem order thus it will sort by starts 
          |> Enum.sort()
          |> Enum.reduce([], fn
            {start, stop}, [{last_start, last_stop} | rest] when last_stop + 1 >= start ->
              [{last_start, max(stop, last_stop)} | rest]

            range, rest ->
              [range | rest]
          end)
        end
      )
      |> Enum.sort()
    end
  end
end

example = """
acc = acc + 48 if acc < 460
acc = 1538 - acc
acc = 2109 - acc if acc > 1055
acc = acc + 513
acc = acc + -8 if acc > 1554
acc = 3937 - acc
acc = 4773 - acc if acc > 2385
acc = acc + 1 if acc > 2380
acc = 4765 - acc if acc < 2382
acc = acc + -1 if acc < 2384
acc = 4769 - acc if acc < 2385
acc = acc + -359
"""

compute_example = Day11.parse(example)

assert compute_example.(2026) == 3545

input = File.read!("input.txt")
compute = Day11.parse(input)
compute.(2026) |> IO.inspect(label: "solution part 1")

compute_inverse_example = Day11.parse_inverse(example)

assert compute_inverse_example.(2026) |> Enum.flat_map(&Day11.range_to_list/1) ==
         [
           412,
           415,
           416,
           421,
           422,
           423,
           424,
           429,
           430,
           433,
           438,
           441,
           442,
           447,
           448,
           449,
           450,
           455,
           456,
           459,
           460,
           463,
           464,
           469,
           470,
           471,
           472,
           477,
           478,
           481,
           486,
           489,
           490,
           495,
           496,
           497,
           498,
           503,
           504,
           507
         ]

compute_inverse = Day11.parse_inverse(input)

compute_inverse.(2026)
|> Enum.map(&Day11.range_count/1)
|> Enum.sum()
|> IO.inspect(label: "solution part 2")
