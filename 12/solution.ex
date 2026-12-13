import ExUnit.Assertions

defmodule Day12 do
  def parse_input(input) do
    input
    |> String.split("\n\n\n")
    |> Enum.map(&parse_room/1)
    |> Enum.reduce(%{}, fn {name, recursive, mundane}, room_map ->
      Map.put(room_map, name, {recursive, mundane})
    end)
  end

  def parse_room(room_str) do
    [name_str, recursive_str, mundane_str] = String.split(room_str, "\n\n")

    <<"Room \"", name::binary-size(1), _rest::binary>> = name_str
    recursive = str_to_grid(recursive_str)
    mundane = str_to_grid(mundane_str)

    {name, recursive, mundane}
  end

  def grid_size(%{} = grid) do
    {max_row, _max_col} = Map.keys(grid) |> Enum.max()
    # as grid is a square, return single number
    max_row + 1
  end

  def str_to_grid(input) do
    for {line, row} <- String.split(input, "\n") |> Enum.with_index(),
        line != "",
        col <- 0..(byte_size(line) - 1),
        char = binary_part(line, col, 1),
        reduce: %{} do
      acc ->
        Map.put(acc, {row, col}, char)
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
        into: "" do
      if col == width + 1 do
        "\n"
      else
        Map.fetch!(grid, {row, col})
      end
    end
  end

  def rooms_n(%{} = rooms) do
    Map.fetch!(rooms, "T") |> elem(0) |> grid_size()
  end

  def expand(%{} = input, %{} = rooms, :recursive) do
    expand(input, rooms, 0)
  end

  def expand(%{} = input, %{} = rooms, :mundane) do
    expand(input, rooms, 1)
  end

  def expand(%{} = input, %{} = rooms, room_elem_idx) do
    n = rooms_n(rooms)

    for {{row, col}, tile} <- input,
        grid = Map.fetch!(rooms, tile) |> elem(room_elem_idx),
        {{rrow, rcol}, rtile} <- grid,
        reduce: %{} do
      acc ->
        Map.put(acc, {rrow + row * n, rcol + col * n}, rtile)
    end
  end

  def cost_map(%{} = dp, %{} = rooms, n, room_name, expansions) when expansions == 0 do
    find_entrence = fn side ->
      case side do
        :left -> {div(n, 2), 0}
        :right -> {div(n, 2), n - 1}
        :up -> {0, div(n, 2)}
        :down -> {n - 1, div(n, 2)}
      end
    end

    map =
      for start_side <- [:left, :right, :up, :down],
          target_side <- [:left, :right, :up, :down],
          {_recursive, mundane} = Map.get(rooms, room_name),
          start_side != target_side,
          start = find_entrence.(start_side),
          target = find_entrence.(target_side),
          reduce: %{} do
        acc ->
          neighbors_fn = fn {row, col} ->
            positions = [
              {row, col - 1},
              {row, col + 1},
              {row - 1, col},
              {row + 1, col}
            ]

            Enum.reduce(positions, [], fn pos, acc ->
              case Map.get(mundane, pos) do
                "." -> [pos | acc]
                _ -> acc
              end
            end)
          end

          dist =
            bfs(
              :queue.from_list([{start, [start]}]),
              MapSet.new([start]),
              target,
              neighbors_fn
            )
            |> case do
              :not_found -> :infinity
              path -> length(path) - 1
            end

          Map.put(acc, {start_side, target_side}, dist)
      end

    {map, Map.put(dp, {room_name, expansions}, map)}
  end

  def cost_map(%{} = dp, %{} = rooms, n, room_name, expansions) do
    {recursive, _mundane} = Map.get(rooms, room_name)

    {expanded_cost_map, new_dp} =
      for {pos, name} <- recursive, reduce: {%{}, dp} do
        {map, dp_acc} ->
          case Map.get(dp_acc, {name, expansions - 1}) do
            nil ->
              {room_cost_map, new_dp} = cost_map(dp_acc, rooms, n, name, expansions - 1)
              new_map = Map.put(map, pos, room_cost_map)
              {new_map, new_dp}

            cached_map ->
              {Map.put(map, pos, cached_map), dp_acc}
          end
      end

    nodes_from_side = fn side ->
      case side do
        :left ->
          for row <- 0..(n - 1) do
            {row, 0}
          end

        :right ->
          for row <- 0..(n - 1) do
            {row, n - 1}
          end

        :up ->
          for col <- 0..(n - 1) do
            {0, col}
          end

        :down ->
          for col <- 0..(n - 1) do
            {n - 1, col}
          end
      end
      |> Enum.map(fn pos -> {pos, side} end)
    end

    new_map =
      for start_side <- [:left, :up, :down, :right],
          target_side <- [:right, :up, :down, :left],
          start_side != target_side,
          reduce: %{} do
        acc ->
          target_nodes = nodes_from_side.(target_side)

          dist_fn = fn
            {node, side}, {neighbor, nside} ->
              # assumptions are made because of neighbors_fn
              case {node == neighbor, side, nside} do
                {false, :up, :down} ->
                  1

                {false, :right, :left} ->
                  1

                {false, :left, :right} ->
                  1

                {false, :down, :up} ->
                  1

                {true, _, _} ->
                  case Map.get(expanded_cost_map, node) do
                    nil -> :infinity
                    side_cost_map -> Map.get(side_cost_map, {side, nside})
                  end
              end
          end

          neighbors_fn = fn
            {pos = {row, col}, side} ->
              case side do
                :left -> [{{row, col - 1}, :right}, {pos, :up}, {pos, :right}, {pos, :down}]
                :right -> [{{row, col + 1}, :left}, {pos, :up}, {pos, :left}, {pos, :down}]
                :up -> [{{row - 1, col}, :down}, {pos, :down}, {pos, :right}, {pos, :left}]
                :down -> [{{row + 1, col}, :up}, {pos, :up}, {pos, :right}, {pos, :left}]
              end
          end

          is_target? = fn node -> node in target_nodes end

          start_nodes =
            nodes_from_side.(start_side)
            |> Enum.map(fn node ->
              # add dist cost
              {0, node}
            end)

          cost =
            dijkstra(
              MapSet.new(),
              %{},
              :gb_sets.from_list(start_nodes),
              neighbors_fn,
              dist_fn,
              is_target?
            )

          Map.put(acc, {start_side, target_side}, cost)
      end

    {new_map, Map.put(new_dp, {room_name, expansions}, new_map)}
  end

  def dijkstra(visited, distances, pqueue, neighbors_fn, dist_fn, is_target?) do
    if :gb_sets.is_empty(pqueue) do
      :infinity
    else
      {{curr_dist, node}, poped_pqueue} = :gb_sets.take_smallest(pqueue)

      cond do
        is_target?.(node) ->
          curr_dist

        MapSet.member?(visited, node) ->
          dijkstra(visited, distances, poped_pqueue, neighbors_fn, dist_fn, is_target?)

        true ->
          new_visited = MapSet.put(visited, node)

          {new_pqueue, new_distances} =
            for neighbor <- neighbors_fn.(node),
                dist2neigh = dist_fn.(node, neighbor),
                dist2neigh != :infinity,
                dist = curr_dist + dist2neigh,
                not MapSet.member?(new_visited, neighbor),
                reduce: {poped_pqueue, distances} do
              {pq, d} ->
                if dist < Map.get(d, neighbor, :infinity) do
                  new_d = Map.put(d, neighbor, dist)
                  new_pq = :gb_sets.add({dist, neighbor}, pq)
                  {new_pq, new_d}
                else
                  {pq, d}
                end
            end

          dijkstra(new_visited, new_distances, new_pqueue, neighbors_fn, dist_fn, is_target?)
      end
    end
  end

  def bfs(queue, visited, target, neighbors) do
    case :queue.out(queue) do
      {:empty, _} ->
        :not_found

      {{:value, {node, path}}, old_queue} ->
        if(node == target) do
          Enum.reverse(path)
        else
          {new_queue, new_visited} =
            for neighbor <- neighbors.(node),
                reduce: {old_queue, visited} do
              {q, v} ->
                if not MapSet.member?(v, neighbor) do
                  {
                    :queue.in({neighbor, [neighbor | path]}, q),
                    MapSet.put(v, neighbor)
                  }
                else
                  {q, v}
                end
            end

          bfs(new_queue, MapSet.put(new_visited, node), target, neighbors)
        end
    end
  end
end

example_rooms =
  File.read!("example.txt")
  |> Day12.parse_input()

example_n = Day12.rooms_n(example_rooms)

assert Map.has_key?(example_rooms, "T")
assert Map.has_key?(example_rooms, "t")
assert Map.has_key?(example_rooms, "9")
assert Map.has_key?(example_rooms, "2")

assert Day12.expand(%{{0, 0} => "T"}, example_rooms, :recursive)
       |> Day12.grid_to_str() == """
       92tt9
       2929t
       TTt2T
       ttt29
       99t9t
       """

assert Day12.expand(%{{0, 0} => "T"}, example_rooms, :recursive)
       |> Day12.expand(example_rooms, :mundane)
       |> Day12.grid_to_str() == """
       ##.####.####.####.####.##
       ###.##..####..###..####.#
       ..#....#....#....#....#..
       #.#####..##..###..###.###
       ##.####.####.####.####.##
       ##.####.####.####.####.##
       #..#####.##..#####.###..#
       ..#....#....#....#....#..
       ##..##.#####..##.####..##
       ##.####.####.####.####.##
       ##.####.####.####.####.##
       ##..###..###..##..####..#
       ..#....#....#....#....#..
       #...##...##..####..##...#
       ##.####.####.####.####.##
       ##.####.####.####.####.##
       ##..###..###..##..#####.#
       ..#....#....#....#....#..
       #..###..###..####..##.###
       ##.####.####.####.####.##
       ##.####.####.####.####.##
       ###.####.###..####.###..#
       ..#....#....#....#....#..
       #.####.####..###.####..##
       ##.####.####.####.####.##
       """

assert Day12.cost_map(%{}, example_rooms, example_n, "T", 1)
       |> elem(0)
       |> Map.get({:left, :right}) == 40

assert Day12.cost_map(%{}, example_rooms, example_n, "T", 9)
       |> elem(0)
       |> Map.get({:left, :right}) == 19_472_200

rooms =
  File.read!("input.txt")
  |> Day12.parse_input()

n = Day12.rooms_n(rooms)

Day12.cost_map(%{}, rooms, n, "T", 9)
|> elem(0)
|> Map.get({:left, :right})
|> IO.inspect(label: "solution part 1")

# assert Day12.shortest_path(example_rooms, 1) == 40

# Day12.expand(%{{0, 0} => "T"}, example_rooms, :recursive)
# |> Day12.expand(example_rooms, :recursive)
# |> Day12.expand(example_rooms, :recursive)
# |> Day12.expand(example_rooms, :recursive)
# |> Day12.expand(example_rooms, :recursive)
# |> Day12.expand(example_rooms, :recursive)
# |> Day12.expand(example_rooms, :recursive)
# |> Day12.expand(example_rooms, :recursive) |> Day12.expand(example_rooms, :mundane)
