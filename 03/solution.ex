import ExUnit.Assertions

defmodule Day03 do
  def parse(input) do
    lines =
      String.split(input, "\n")
      |> Enum.map(&String.trim/1)
      |> Enum.filter(&(&1 != ""))

    # IO.inspect(lines, label: "lines")

    grid =
      for {line_chars, y} <-
            lines
            |> Enum.map(&String.graphemes/1)
            |> Enum.with_index(),
          {char, x} <- Enum.with_index(line_chars),
          into: %{} do
        {{y, x}, char}
      end

    n =
      input
      |> String.split("\n", parts: 2)
      |> hd()
      |> String.length()

    {grid, n}
  end

  @doc """
  Check all squares with different size
  sand count the valid ones
  """
  def solve_1({grid, n}) do
    for y <- 0..(n - 1),
        x <- 0..(n - 1),
        s <- 1..(n - 1),
        reduce: 0 do
      acc ->
        c1 = grid[{y, x}]
        c2 = grid[{y, x + s}]
        c3 = grid[{y + s, x}]
        c4 = grid[{y + s, x + s}]

        if c1 == "#" and
             c2 == "#" and
             c3 == "#" and
             c4 == "#" do
          # IO.inspect({y, x, s}, label: "valid square")
          acc + 1
        else
          acc
        end
    end
  end

  @doc """
  Check all squares with different sizes and rotations
  and count the valid ones
  """
  def solve_2({grid, n}) do
    for y <- 0..(n - 1),
        x <- 0..(n - 1),
        s <- 1..(n - 1),
        r <- 0..(s - 1),
        reduce: 0 do
      acc ->
        c1 = grid[{y, x}]
        c2 = grid[{y + r, x + s - r}]
        c3 = grid[{y + s, x + s - 2 * r}]
        c4 = grid[{y + s - r, x - r}]

        # IO.inspect({y, x, s, r}, label: "new square")
        # IO.inspect({{y, x}, c1})
        # IO.inspect({{y + r, x + s - r}, c2})
        # IO.inspect({{y + s, x - r}, c3})
        # IO.inspect({{y + s, x + s - r}, c4})

        if c1 == "#" and
             c2 == "#" and
             c3 == "#" and
             c4 == "#" do
          # IO.inspect({y, x, s}, label: "valid square")
          acc + 1
        else
          acc
        end
    end
  end
end

input = """
#...#
.....
.....
.....
#...#
"""

assert Day03.solve_2(Day03.parse(input)) == 1

input = """
.#...
....#
.....
#....
...#.
"""

assert Day03.solve_2(Day03.parse(input)) == 1

input = """
..#....
....#..
.#....#
...#...
#....#.
..#....
....#..
"""

assert Day03.solve_2(Day03.parse(input)) == 6

input = """
#######
#######
#######
#######
#######
#######
#######
"""

assert Day03.solve_2(Day03.parse(input)) == 196

parsed_input = File.read!("input.txt") |> Day03.parse()
IO.inspect(Day03.solve_1(parsed_input), label: "solution part 1")
IO.inspect(Day03.solve_2(parsed_input), label: "solution part 2")
