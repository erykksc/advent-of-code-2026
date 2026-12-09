import ExUnit.Assertions

defmodule Day09 do
  def to_lines(input) do
    input
    |> String.split("\n")
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end

  def str_to_grid(input) do
    # create a map {row, col} => symbol
    lines =
      input
      |> to_lines()
      |> Enum.with_index()

    {first_line, _idx} = Enum.at(lines, 0)

    for {line, row} <- lines,
        col <- 0..(byte_size(first_line) - 1),
        tile = String.at(line, col),
        reduce: %{} do
      acc ->
        Map.put(acc, {row, col}, tile)
    end
  end

  def grid_to_str(%{} = grid) do
    {height, _col} =
      grid
      |> Map.keys()
      |> Enum.max_by(fn {row, _col} -> row end)

    {_row, width} =
      grid
      |> Map.keys()
      |> Enum.max_by(fn {_row, col} -> col end)

    for row <- 0..height,
        col <- 0..(width + 1),
        reduce: "" do
      str ->
        char =
          if col == width + 1 do
            "\n"
          else
            Map.get(grid, {row, col})
          end

        str <> char
    end
  end

  defp can_connect?("|", :up), do: true
  defp can_connect?("|", :down), do: true
  defp can_connect?("|", _tile_direction), do: false

  defp can_connect?("-", :left), do: true
  defp can_connect?("-", :right), do: true
  defp can_connect?("-", _tile_direction), do: false

  defp can_connect?("F", :left), do: true
  defp can_connect?("F", :up), do: true
  defp can_connect?("F", _tile_direction), do: false

  defp can_connect?("7", :right), do: true
  defp can_connect?("7", :up), do: true
  defp can_connect?("7", _tile_direction), do: false

  defp can_connect?("L", :left), do: true
  defp can_connect?("L", :down), do: true
  defp can_connect?("L", _tile_direction), do: false

  defp can_connect?("J", :right), do: true
  defp can_connect?("J", :down), do: true
  defp can_connect?("J", _tile_direction), do: false

  defp can_connect?("#", _tile_direction), do: false

  defp can_connect?(".", _tile_direction), do: true

  defp deduce_trace(%{left: _, up: _}), do: "J"
  defp deduce_trace(%{left: _, right: _}), do: "-"
  defp deduce_trace(%{left: _, down: _}), do: "7"
  defp deduce_trace(%{up: _, right: _}), do: "L"
  defp deduce_trace(%{up: _, down: _}), do: "|"
  defp deduce_trace(%{right: _, down: _}), do: "F"

  def deduce(%{} = grid) do
    # neighbor: {left, right, up, down}
    # eliminate neighbors cells can't connect to
    deduced_cells =
      for {{row, col}, tile} <- grid,
          tile == ".",
          {direction_id, row_offset, col_offset} <-
            [
              {:left, 0, -1},
              {:right, 0, 1},
              {:up, -1, 0},
              {:down, 1, 0}
            ],
          neighbor_key = {row + row_offset, col + col_offset},
          Map.has_key?(grid, neighbor_key),
          neighbor_tile = Map.get(grid, neighbor_key),
          can_connect?(neighbor_tile, direction_id),
          neighbor_map = %{direction_id => neighbor_tile},
          reduce: %{} do
        acc ->
          Map.update(acc, {row, col}, neighbor_map, fn existing ->
            Map.merge(existing, neighbor_map)
          end)
      end
      |> Enum.reduce(%{}, fn {key, neighbors}, acc ->
        specified_neighbors = Map.reject(neighbors, fn {_key, val} -> val == "." end)

        if map_size(specified_neighbors) == 2 do
          Map.put(acc, key, specified_neighbors)
        else
          Map.put(acc, key, neighbors)
        end
      end)
      |> Map.filter(fn {_key, val} -> map_size(val) == 2 end)
      |> Enum.reduce(%{}, fn {key, neighbors}, acc ->
        Map.put(acc, key, deduce_trace(neighbors))
      end)
      |> IO.inspect(label: "deduce")

    if map_size(deduced_cells) > 0 do
      new_grid = Map.merge(grid, deduced_cells)
      deduce(new_grid)
    else
      grid
    end
  end

  defp base_price("|"), do: 2
  defp base_price("-"), do: 3
  defp base_price("F"), do: 5
  defp base_price("7"), do: 7
  defp base_price("L"), do: 11
  defp base_price("J"), do: 13
  defp base_price("#"), do: 0
  defp base_price("."), do: 0

  def cost(input) do
    lines =
      input
      |> to_lines()
      |> Enum.with_index()

    {first_line, _idx} = Enum.at(lines, 0)

    grid_width = byte_size(first_line)

    for {line, row} <- lines,
        col <- 0..(grid_width - 1),
        tile = String.at(line, col),
        reduce: 0 do
      total_cost ->
        total_cost +
          base_price(tile) * (1 + row + 1000 * col)
    end
  end
end

tiny_example = """
F-7
|#|
L-J
"""

assert Day09.cost(tiny_example) == 50104

assert tiny_example
       |> Day09.str_to_grid()
       |> Day09.grid_to_str() == tiny_example

larger_example = """
..........
.|.F..|...
..|....-..
...L.F-..J
L...#...-.
.....-...|
..7#L..|..
|.........
..||..-.-.
..........
"""

larger_example_deduced = """
F7F-.....7
|||F..|L..
..||FJL-..
...LJF-..J
L..7#L..-7
F..JF-.F7|
|F7#L..|||
|||F...JLJ
||||..---7
LJLJL----J
"""

assert Day09.cost(larger_example_deduced) == 1_853_455

solution =
  larger_example
  |> Day09.str_to_grid()
  |> Day09.deduce()
  |> Day09.grid_to_str()

IO.puts(solution)

assert solution == larger_example_deduced

solution =
  File.read!("input.txt")
  |> Day09.str_to_grid()
  |> Day09.deduce()

solution
|> Day09.grid_to_str()
|> Day09.cost()
|> IO.inspect(label: "solution part 1")

solution
|> Day09.grid_to_str()
|> IO.puts()
