import ExUnit.Assertions

defmodule Day06 do
  def parse(input) do
    input
    |> String.split("\n")
    |> Enum.filter(&(&1 != ""))
    |> IO.inspect()
    |> Enum.reduce([], fn line, acc ->
      [id_str | [rest]] = String.split(line, "-", parts: 2)
      connected_strs = String.split(rest, ",")
      id = String.to_integer(id_str)
      connected = Enum.map(connected_strs, &String.to_integer/1)

      [[id] ++ connected] ++ acc
    end)
    |> IO.inspect()
    |> Enum.reduce(%{}, fn [id | connected], acc ->
      with_id_set =
        Map.update(acc, id, MapSet.new(connected), fn existing ->
          MapSet.union(existing, MapSet.new(connected))
        end)

      Enum.reduce(connected, with_id_set, fn connected_id, acc_map ->
        Map.update(acc_map, connected_id, MapSet.new([id]), fn existing ->
          MapSet.put(existing, id)
        end)
      end)
    end)
    |> IO.inspect()
  end

  def solve_part_1(connections) do
    corners =
      Map.filter(connections, fn {_key, values} -> MapSet.size(values) == 2 end)
      |> Map.keys()
      |> IO.inspect(label: "corners")

    get_middle(connections, MapSet.new(corners), corners)
  end

  defp get_middle(_connections, _seen, [middle]), do: middle

  defp get_middle(connections, seen, front) do
    # IO.inspect(seen, label: "seen")

    new_front =
      for a <- front,
          new <- Map.get(connections, a),
          not MapSet.member?(seen, new),
          into: MapSet.new() do
        new
      end

    new_seen = MapSet.union(seen, new_front)

    # IO.inspect(new_front, label: "new front")
    get_middle(connections, new_seen, MapSet.to_list(new_front))
  end

  def solve_part_2(_connections, _dists, known_points, discovered_points, _search_for)
      when map_size(discovered_points) == 0,
      do: {nil, known_points}

  def solve_part_2(connections, dists, known_points, discovered_points, search_for) do
    # spread the distant to this point to every unknown point
    new_dists =
      for {id, {_x, _y}} <- discovered_points,
          reduce: dists do
        acc ->
          spread_dist(connections, known_points, acc, id, 0, MapSet.new([id]), [id])
      end

    # find new points by checking every unknown point
    # whether it can be solved using the new info
    new_discovered_points =
      new_dists
      |> Enum.reject(fn {{src, _dst}, _distance} -> Map.has_key?(known_points, src) end)
      |> Enum.group_by(
        fn {{src, _dst}, _distance} -> src end,
        fn {{_src, dst}, distance} -> {dst, distance} end
      )
      |> Enum.reduce(%{}, fn {src, dst_distances}, acc ->
        points =
          for {dst, distance} <- dst_distances,
              {x, y} = Map.get(known_points, dst) do
            # u, v, d
            {x + y, x - y, distance}
          end

        umin = points |> Enum.map(fn {u, v, d} -> u - d end) |> Enum.max()
        umax = points |> Enum.map(fn {u, v, d} -> u + d end) |> Enum.min()
        vmin = points |> Enum.map(fn {u, v, d} -> v - d end) |> Enum.max()
        vmax = points |> Enum.map(fn {u, v, d} -> v + d end) |> Enum.min()

        valid =
          for u <- MapSet.new([umin, umax]),
              v <- MapSet.new([vmin, vmax]),
              reduce: [] do
            acc ->
              Enum.all?(points, fn {ui, vi, di} ->
                max(abs(u - ui), abs(v - vi)) == di
              end)
              |> case do
                true -> [{u, v} | acc]
                false -> acc
              end
          end

        if length(valid) == 1 do
          [{u, v}] = valid

          x = div(u + v, 2)
          y = div(u - v, 2)
          Map.put(acc, src, {x, y})
        else
          acc
        end
      end)
      |> IO.inspect(label: "new_discovered_points")

    new_known_points = Map.merge(known_points, new_discovered_points)

    if Map.has_key?(new_known_points, search_for) do
      Map.get(new_known_points, search_for)
    else
      # recursive
      solve_part_2(connections, new_dists, new_known_points, new_discovered_points, search_for)
    end
  end

  defp spread_dist(connections, known_points, dists, id, dist, seen, []), do: dists

  defp spread_dist(connections, known_points, dists, id, dist, seen, front) do
    new_dists =
      for src <- front,
          not Map.has_key?(known_points, src),
          reduce: dists do
        acc -> Map.put(acc, {src, id}, dist)
      end

    new_front =
      for a <- front,
          new <- Map.get(connections, a),
          not MapSet.member?(seen, new),
          into: MapSet.new() do
        new
      end

    new_seen = MapSet.union(seen, new_front)

    spread_dist(
      connections,
      known_points,
      new_dists,
      id,
      dist + 1,
      new_seen,
      MapSet.to_list(new_front)
    )
  end
end

example = """
7-8
6-9,8
1-4,6
5-7,6,2
9-2,4
3-1
8-3
"""

example_connections = Day06.parse(example)
assert Day06.solve_part_1(example_connections) == 6

connections =
  File.read!("input.txt")
  |> Day06.parse()

Day06.solve_part_1(connections)
|> IO.inspect(label: "solution part 1")

# part 2
example_coords = %{
  1 => {11, 20},
  2 => {10, 22},
  3 => {12, 20}
}

assert Day06.solve_part_2(example_connections, %{}, example_coords, example_coords, 7)
       |> IO.inspect(label: "answer") == {12, 22}

coords = %{
  1 => {47, 30},
  2 => {29, 59},
  3 => {56, 35}
}

Day06.solve_part_2(connections, %{}, coords, coords, 2026)
|> IO.inspect(label: "solution part 2")
