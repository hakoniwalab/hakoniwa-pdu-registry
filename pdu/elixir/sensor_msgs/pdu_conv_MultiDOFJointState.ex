defmodule HakoPdu.SensorMsgs.MultiDOFJointStateConverter do
  @pdu_meta_data_size 24
  @pdu_meta_data_magicno 0x12345678
  @pdu_meta_data_version 1

  def pdu_to_elixir_multi_d_o_f_joint_state(binary_data) when is_binary(binary_data) do
    meta = load_pdu_meta(binary_data)
    obj = HakoPdu.SensorMsgs.MultiDOFJointState.new()
    binary_read_recursive_multi_d_o_f_joint_state(meta, binary_data, obj, meta.base_off)
  end

  def elixir_to_pdu_multi_d_o_f_joint_state(obj) do
    {base_data, heap_data} = binary_write_recursive_multi_d_o_f_joint_state(0, "", "", obj)
    fixed_base_size = 168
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

  def binary_read_recursive_multi_d_o_f_joint_state(meta, binary_data, obj, base_off) do
    # member: header, type: std_msgs/Header (struct), offset: 0, size: 136
    header =
      HakoPdu.StdMsgs.HeaderConverter.binary_read_recursive_header(
        meta,
        binary_data,
        HakoPdu.StdMsgs.Header.new(),
        base_off + 0
      )

    # member: joint_names, type: string (primitive), offset: 136, size: 128
    array_size = read_primitive("int32", binary_part(binary_data, base_off + 136, 4))
    offset_from_heap = read_primitive("int32", binary_part(binary_data, base_off + 136 + 4, 4))
    joint_names = read_primitive_array("string", binary_part(binary_data, meta.heap_off + offset_from_heap, 128 * array_size), array_size, 128)

    # member: transforms, type: geometry_msgs/Transform (struct), offset: 144, size: 56
    array_size = read_primitive("int32", binary_part(binary_data, base_off + 144, 4))
    offset_from_heap = read_primitive("int32", binary_part(binary_data, base_off + 144 + 4, 4))
    transforms =
      range_indices(array_size)
      |> Enum.map(fn i ->
        HakoPdu.GeometryMsgs.TransformConverter.binary_read_recursive_transform(
          meta,
          binary_data,
          HakoPdu.GeometryMsgs.Transform.new(),
          meta.heap_off + offset_from_heap + i * 56
        )
      end)

    # member: twist, type: geometry_msgs/Twist (struct), offset: 152, size: 48
    array_size = read_primitive("int32", binary_part(binary_data, base_off + 152, 4))
    offset_from_heap = read_primitive("int32", binary_part(binary_data, base_off + 152 + 4, 4))
    twist =
      range_indices(array_size)
      |> Enum.map(fn i ->
        HakoPdu.GeometryMsgs.TwistConverter.binary_read_recursive_twist(
          meta,
          binary_data,
          HakoPdu.GeometryMsgs.Twist.new(),
          meta.heap_off + offset_from_heap + i * 48
        )
      end)

    # member: wrench, type: geometry_msgs/Wrench (struct), offset: 160, size: 48
    array_size = read_primitive("int32", binary_part(binary_data, base_off + 160, 4))
    offset_from_heap = read_primitive("int32", binary_part(binary_data, base_off + 160 + 4, 4))
    wrench =
      range_indices(array_size)
      |> Enum.map(fn i ->
        HakoPdu.GeometryMsgs.WrenchConverter.binary_read_recursive_wrench(
          meta,
          binary_data,
          HakoPdu.GeometryMsgs.Wrench.new(),
          meta.heap_off + offset_from_heap + i * 48
        )
      end)

    struct(obj, %{

      header: header,

      joint_names: joint_names,

      transforms: transforms,

      twist: twist,

      wrench: wrench

    })
  end

  def binary_write_recursive_multi_d_o_f_joint_state(parent_off, heap_data, allocator, obj) do
    # member: header, type: std_msgs/Header (struct), offset: 0, size: 136
    {allocator, heap_data} =
      HakoPdu.StdMsgs.HeaderConverter.binary_write_recursive_header(
        parent_off + 0,
        heap_data,
        allocator,
        obj.header
      )

    # member: joint_names, type: string (primitive), offset: 136, size: 128
    offset_from_heap = byte_size(heap_data)
    values = obj.joint_names || []
    allocator = add_binary(allocator, parent_off + 136, <<length(values)::little-signed-integer-size(32), offset_from_heap::little-signed-integer-size(32)>>)
    heap_data = add_binary(heap_data, offset_from_heap, primitive_array_to_bin("string", values, 128))

    # member: transforms, type: geometry_msgs/Transform (struct), offset: 144, size: 56
    offset_from_heap = byte_size(heap_data)
    values = obj.transforms || []
    allocator = add_binary(allocator, parent_off + 144, <<length(values)::little-signed-integer-size(32), offset_from_heap::little-signed-integer-size(32)>>)
    heap_data = add_binary(heap_data, offset_from_heap, :binary.copy(<<0>>, length(values) * 56))
    heap_data =
      values
      |> Enum.with_index()
      |> Enum.reduce(heap_data, fn {child, i}, acc_heap ->
        {new_heap_allocator, new_heap_data} =
          HakoPdu.GeometryMsgs.TransformConverter.binary_write_recursive_transform(
            offset_from_heap + i * 56,
            acc_heap,
            acc_heap,
            child
          )
        add_binary(new_heap_data, 0, new_heap_allocator)
      end)

    # member: twist, type: geometry_msgs/Twist (struct), offset: 152, size: 48
    offset_from_heap = byte_size(heap_data)
    values = obj.twist || []
    allocator = add_binary(allocator, parent_off + 152, <<length(values)::little-signed-integer-size(32), offset_from_heap::little-signed-integer-size(32)>>)
    heap_data = add_binary(heap_data, offset_from_heap, :binary.copy(<<0>>, length(values) * 48))
    heap_data =
      values
      |> Enum.with_index()
      |> Enum.reduce(heap_data, fn {child, i}, acc_heap ->
        {new_heap_allocator, new_heap_data} =
          HakoPdu.GeometryMsgs.TwistConverter.binary_write_recursive_twist(
            offset_from_heap + i * 48,
            acc_heap,
            acc_heap,
            child
          )
        add_binary(new_heap_data, 0, new_heap_allocator)
      end)

    # member: wrench, type: geometry_msgs/Wrench (struct), offset: 160, size: 48
    offset_from_heap = byte_size(heap_data)
    values = obj.wrench || []
    allocator = add_binary(allocator, parent_off + 160, <<length(values)::little-signed-integer-size(32), offset_from_heap::little-signed-integer-size(32)>>)
    heap_data = add_binary(heap_data, offset_from_heap, :binary.copy(<<0>>, length(values) * 48))
    heap_data =
      values
      |> Enum.with_index()
      |> Enum.reduce(heap_data, fn {child, i}, acc_heap ->
        {new_heap_allocator, new_heap_data} =
          HakoPdu.GeometryMsgs.WrenchConverter.binary_write_recursive_wrench(
            offset_from_heap + i * 48,
            acc_heap,
            acc_heap,
            child
          )
        add_binary(new_heap_data, 0, new_heap_allocator)
      end)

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
