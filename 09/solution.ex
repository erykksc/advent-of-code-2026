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

  defp connectable_directions("|"), do: [:up, :down]
  defp connectable_directions("-"), do: [:left, :right]
  defp connectable_directions("F"), do: [:down, :right]
  defp connectable_directions("7"), do: [:left, :down]
  defp connectable_directions("L"), do: [:up, :right]
  defp connectable_directions("J"), do: [:left, :up]
  defp connectable_directions("."), do: [:left, :up, :right, :down]
  defp connectable_directions("#"), do: []
  defp connectable_directions(_), do: []

  defp reverse(:left), do: :right
  defp reverse(:right), do: :left
  defp reverse(:up), do: :down
  defp reverse(:down), do: :up

  @doc """
  Returns possible traces in a specific cell
  """
  def possible_traces(grid, {row, col}) do
    tile = Map.get(grid, {row, col})
    traces = if tile == ".", do: ["|", "-", "F", "7", "L", "J"], else: []

    neighbors =
      %{
        :left => {row, col - 1},
        :up => {row - 1, col},
        :right => {row, col + 1},
        :down => {row + 1, col}
      }

    connectable_traces =
      Enum.reduce(traces, [], fn trace, acc ->
        is_possible? =
          trace
          |> connectable_directions()
          |> Enum.all?(fn direction ->
            # for every direction this trace would connect
            # check if the neighbors would allow it
            neighbor_pos = Map.get(neighbors, direction)
            neighbor = Map.get(grid, neighbor_pos)
            reverse(direction) in connectable_directions(neighbor)
          end)

        if is_possible? do
          [trace | acc]
        else
          acc
        end
      end)

    required_directions = required_directions(grid, {row, col})

    Enum.filter(connectable_traces, fn trace ->
      Enum.all?(required_directions, fn dir -> dir in connectable_directions(trace) end)
    end)
  end

  @doc """
  Returns a list of required connections for a specific cell
  """
  def required_directions(grid, {row, col}) do
    neighbors =
      %{
        :left => {row, col - 1},
        :up => {row - 1, col},
        :right => {row, col + 1},
        :down => {row + 1, col}
      }

    Enum.reduce(neighbors, [], fn {direction, neighbor_pos}, acc ->
      neighbor_tile = Map.get(grid, neighbor_pos)

      # check if it is a specific trace
      if neighbor_tile && neighbor_tile != "." &&
           reverse(direction) in connectable_directions(neighbor_tile) do
        [direction | acc]
      else
        acc
      end
    end)
  end

  def deduce(%{} = grid) do
    deduced_cells =
      for {pos, tile} <- grid,
          tile == ".",
          reduce: %{} do
        acc ->
          traces = possible_traces(grid, pos)
          Map.put(acc, pos, traces)
      end
      |> IO.inspect()
      |> Map.filter(fn {_pos, possibilities} -> length(possibilities) == 1 end)
      |> Enum.reduce(%{}, fn {pos, possibilities}, acc ->
        Map.put(acc, pos, Enum.at(possibilities, 0))
      end)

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

  def cost(%{} = grid) do
    Enum.reduce(grid, 0, fn {{row, col}, tile}, total_cost ->
      total_cost +
        base_price(tile) * (1 + row + 1000 * col)
    end)
  end

  def cost(input) do
    input |> str_to_grid() |> cost()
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
|> IO.puts()

solution
|> Day09.cost()
|> IO.inspect(label: "solution part 1")

# all_options 
# filter out those that can't connect
# ensure that those who are left over connect with the must connect fields
