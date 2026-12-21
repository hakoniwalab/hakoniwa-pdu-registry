defmodule HakoPdu.TrajectoryMsgs.JointTrajectoryPointConverter do
  @pdu_meta_data_size 24
  @pdu_meta_data_magicno 0x12345678
  @pdu_meta_data_version 1

  def pdu_to_elixir_joint_trajectory_point(binary_data) when is_binary(binary_data) do
    meta = load_pdu_meta(binary_data)
    obj = HakoPdu.TrajectoryMsgs.JointTrajectoryPoint.new()
    binary_read_recursive_joint_trajectory_point(meta, binary_data, obj, meta.base_off)
  end

  def elixir_to_pdu_joint_trajectory_point(obj) do
    {base_data, heap_data} = binary_write_recursive_joint_trajectory_point(0, "", "", obj)
    fixed_base_size = 40
    if byte_size(base_data) > fixed_base_size do
      raise ArgumentError, "BaseData exceeds its aligned fixed size"
    end
    base_data = base_data <> :binary.copy(<<0>>, fixed_base_size - byte_size(base_data))
    heap_data = heap_data <> :binary.copy(<<0>>, rem(8 - rem(byte_size(heap_data), 8), 8))
    heap_off = @pdu_meta_data_size + byte_size(base_data)
    total_size = heap_off + byte_size(heap_data)
    metadata = <<
      @pdu_meta_data_magicno::little-unsigned-integer-size(32),
      @pdu_meta_data_version::little-unsigned-integer-size(32),
      @pdu_meta_data_size::little-unsigned-integer-size(32),
      heap_off::little-unsigned-integer-size(32),
      total_size::little-unsigned-integer-size(32),
      0::little-unsigned-integer-size(32)
    >>
    metadata <> base_data <> heap_data
  end

  def binary_read_recursive_joint_trajectory_point(meta, binary_data, obj, base_off) do
    # member: positions, type: float64 (primitive), offset: 0, size: 8
    array_size = read_primitive("int32", binary_part(binary_data, base_off + 0, 4))
    offset_from_heap = read_primitive("int32", binary_part(binary_data, base_off + 0 + 4, 4))
    positions = read_primitive_array("float64", binary_part(binary_data, meta.heap_off + offset_from_heap, 8 * array_size), array_size, 8)

    # member: velocities, type: float64 (primitive), offset: 8, size: 8
    array_size = read_primitive("int32", binary_part(binary_data, base_off + 8, 4))
    offset_from_heap = read_primitive("int32", binary_part(binary_data, base_off + 8 + 4, 4))
    velocities = read_primitive_array("float64", binary_part(binary_data, meta.heap_off + offset_from_heap, 8 * array_size), array_size, 8)

    # member: accelerations, type: float64 (primitive), offset: 16, size: 8
    array_size = read_primitive("int32", binary_part(binary_data, base_off + 16, 4))
    offset_from_heap = read_primitive("int32", binary_part(binary_data, base_off + 16 + 4, 4))
    accelerations = read_primitive_array("float64", binary_part(binary_data, meta.heap_off + offset_from_heap, 8 * array_size), array_size, 8)

    # member: effort, type: float64 (primitive), offset: 24, size: 8
    array_size = read_primitive("int32", binary_part(binary_data, base_off + 24, 4))
    offset_from_heap = read_primitive("int32", binary_part(binary_data, base_off + 24 + 4, 4))
    effort = read_primitive_array("float64", binary_part(binary_data, meta.heap_off + offset_from_heap, 8 * array_size), array_size, 8)

    # member: time_from_start, type: builtin_interfaces/Duration (struct), offset: 32, size: 8
    time_from_start =
      HakoPdu.BuiltinInterfaces.DurationConverter.binary_read_recursive_duration(
        meta,
        binary_data,
        HakoPdu.BuiltinInterfaces.Duration.new(),
        base_off + 32
      )

    struct(obj, %{

      positions: positions,

      velocities: velocities,

      accelerations: accelerations,

      effort: effort,

      time_from_start: time_from_start

    })
  end

  def binary_write_recursive_joint_trajectory_point(parent_off, heap_data, allocator, obj) do
    # member: positions, type: float64 (primitive), offset: 0, size: 8
    offset_from_heap = byte_size(heap_data)
    values = obj.positions || []
    allocator = add_binary(allocator, parent_off + 0, <<length(values)::little-signed-integer-size(32), offset_from_heap::little-signed-integer-size(32)>>)
    heap_data = add_binary(heap_data, offset_from_heap, primitive_array_to_bin("float64", values, 8))

    # member: velocities, type: float64 (primitive), offset: 8, size: 8
    offset_from_heap = byte_size(heap_data)
    values = obj.velocities || []
    allocator = add_binary(allocator, parent_off + 8, <<length(values)::little-signed-integer-size(32), offset_from_heap::little-signed-integer-size(32)>>)
    heap_data = add_binary(heap_data, offset_from_heap, primitive_array_to_bin("float64", values, 8))

    # member: accelerations, type: float64 (primitive), offset: 16, size: 8
    offset_from_heap = byte_size(heap_data)
    values = obj.accelerations || []
    allocator = add_binary(allocator, parent_off + 16, <<length(values)::little-signed-integer-size(32), offset_from_heap::little-signed-integer-size(32)>>)
    heap_data = add_binary(heap_data, offset_from_heap, primitive_array_to_bin("float64", values, 8))

    # member: effort, type: float64 (primitive), offset: 24, size: 8
    offset_from_heap = byte_size(heap_data)
    values = obj.effort || []
    allocator = add_binary(allocator, parent_off + 24, <<length(values)::little-signed-integer-size(32), offset_from_heap::little-signed-integer-size(32)>>)
    heap_data = add_binary(heap_data, offset_from_heap, primitive_array_to_bin("float64", values, 8))

    # member: time_from_start, type: builtin_interfaces/Duration (struct), offset: 32, size: 8
    {allocator, heap_data} =
      HakoPdu.BuiltinInterfaces.DurationConverter.binary_write_recursive_duration(
        parent_off + 32,
        heap_data,
        allocator,
        obj.time_from_start
      )

    {allocator, heap_data}
  end

  def load_pdu_meta(binary_data) when is_binary(binary_data) do
    if byte_size(binary_data) < @pdu_meta_data_size do
      raise ArgumentError, "PDU is too small for metadata"
    end

    <<
      magic::little-unsigned-integer-size(32),
      version::little-unsigned-integer-size(32),
      base_off::little-unsigned-integer-size(32),
      heap_off::little-unsigned-integer-size(32),
      total_size::little-unsigned-integer-size(32),
      _reserved::little-unsigned-integer-size(32),
      _rest::binary
    >> = binary_data

    if magic != @pdu_meta_data_magicno or version != @pdu_meta_data_version do
      raise ArgumentError, "Invalid PDU metadata"
    end

    %{magic: magic, version: version, base_off: base_off, heap_off: heap_off, total_size: total_size}
  end

  defp add_binary(buffer, offset, data) do
    buffer = if byte_size(buffer) < offset do
      buffer <> :binary.copy(<<0>>, offset - byte_size(buffer))
    else
      buffer
    end

    end_offset = offset + byte_size(data)
    buffer = if byte_size(buffer) < end_offset do
      buffer <> :binary.copy(<<0>>, end_offset - byte_size(buffer))
    else
      buffer
    end

    prefix = binary_part(buffer, 0, offset)
    suffix_offset = offset + byte_size(data)
    suffix_size = byte_size(buffer) - suffix_offset
    suffix = if suffix_size > 0, do: binary_part(buffer, suffix_offset, suffix_size), else: ""
    prefix <> data <> suffix
  end

  defp read_primitive(type, bytes) do
    case type do
      "bool" ->
        <<value::little-unsigned-integer-size(32)>> = bytes
        value != 0
      "byte" ->
        <<value::unsigned-integer-size(8)>> = bytes
        value
      "uint8" ->
        <<value::unsigned-integer-size(8)>> = bytes
        value
      "char" ->
        <<value::unsigned-integer-size(8)>> = bytes
        value
      "int8" ->
        <<value::signed-integer-size(8)>> = bytes
        value
      "int16" ->
        <<value::little-signed-integer-size(16)>> = bytes
        value
      "uint16" ->
        <<value::little-unsigned-integer-size(16)>> = bytes
        value
      "int32" ->
        <<value::little-signed-integer-size(32)>> = bytes
        value
      "uint32" ->
        <<value::little-unsigned-integer-size(32)>> = bytes
        value
      "int64" ->
        <<value::little-signed-integer-size(64)>> = bytes
        value
      "uint64" ->
        <<value::little-unsigned-integer-size(64)>> = bytes
        value
      "float32" ->
        <<value::little-float-size(32)>> = bytes
        value
      "float64" ->
        <<value::little-float-size(64)>> = bytes
        value
      "string" ->
        bytes |> :binary.split(<<0>>) |> List.first()
      _ ->
        raise ArgumentError, "Unsupported primitive type: #{type}"
    end
  end

  defp primitive_to_bin(type, value, size \\ nil) do
    bytes =
      case type do
        "bool" -> <<if(value, do: 1, else: 0)::little-unsigned-integer-size(32)>>
        "byte" -> <<value::unsigned-integer-size(8)>>
        "uint8" -> <<value::unsigned-integer-size(8)>>
        "char" -> <<value::unsigned-integer-size(8)>>
        "int8" -> <<value::signed-integer-size(8)>>
        "int16" -> <<value::little-signed-integer-size(16)>>
        "uint16" -> <<value::little-unsigned-integer-size(16)>>
        "int32" -> <<value::little-signed-integer-size(32)>>
        "uint32" -> <<value::little-unsigned-integer-size(32)>>
        "int64" -> <<value::little-signed-integer-size(64)>>
        "uint64" -> <<value::little-unsigned-integer-size(64)>>
        "float32" -> <<value::little-float-size(32)>>
        "float64" -> <<value::little-float-size(64)>>
        "string" -> to_string(value) <> <<0>>
        _ -> raise ArgumentError, "Unsupported primitive type: #{type}"
      end

    pad_or_trim(bytes, size)
  end

  defp read_primitive_array(_type, _bytes, 0, _element_size), do: []
  defp read_primitive_array(type, bytes, count, element_size) do
    count
    |> range_indices()
    |> Enum.map(fn i ->
      read_primitive(type, binary_part(bytes, i * element_size, element_size))
    end)
  end

  defp primitive_array_to_bin(type, values, element_size \\ nil) do
    (values || [])
    |> Enum.map_join("", &primitive_to_bin(type, &1, element_size))
  end

  defp range_indices(count) when count <= 0, do: []
  defp range_indices(count), do: 0..(count - 1)

  defp pad_or_trim(bytes, nil), do: bytes
  defp pad_or_trim(bytes, size) when byte_size(bytes) > size, do: binary_part(bytes, 0, size)
  defp pad_or_trim(bytes, size), do: bytes <> :binary.copy(<<0>>, size - byte_size(bytes))
end
