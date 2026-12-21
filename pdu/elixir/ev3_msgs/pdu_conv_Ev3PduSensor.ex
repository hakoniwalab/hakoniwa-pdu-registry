defmodule HakoPdu.Ev3Msgs.Ev3PduSensorConverter do
  @pdu_meta_data_size 24
  @pdu_meta_data_magicno 0x12345678
  @pdu_meta_data_version 1

  def pdu_to_elixir_ev3_pdu_sensor(binary_data) when is_binary(binary_data) do
    meta = load_pdu_meta(binary_data)
    obj = HakoPdu.Ev3Msgs.Ev3PduSensor.new()
    binary_read_recursive_ev3_pdu_sensor(meta, binary_data, obj, meta.base_off)
  end

  def elixir_to_pdu_ev3_pdu_sensor(obj) do
    {base_data, heap_data} = binary_write_recursive_ev3_pdu_sensor(0, "", "", obj)
    fixed_base_size = 248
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

  def binary_read_recursive_ev3_pdu_sensor(meta, binary_data, obj, base_off) do
    # member: head, type: Ev3PduSensorHeader (struct), offset: 0, size: 152
    head =
      HakoPdu.Ev3Msgs.Ev3PduSensorHeaderConverter.binary_read_recursive_ev3_pdu_sensor_header(
        meta,
        binary_data,
        HakoPdu.Ev3Msgs.Ev3PduSensorHeader.new(),
        base_off + 0
      )

    # member: buttons, type: uint8 (primitive), offset: 152, size: 1
    buttons = read_primitive_array("uint8", binary_part(binary_data, base_off + 152, 1), 1, div(1, 1))

    # member: color_sensors, type: Ev3PduColorSensor (struct), offset: 156, size: 40
    color_sensors =
      Enum.map(0..(2 - 1), fn i ->
        HakoPdu.Ev3Msgs.Ev3PduColorSensorConverter.binary_read_recursive_ev3_pdu_color_sensor(
          meta,
          binary_data,
          HakoPdu.Ev3Msgs.Ev3PduColorSensor.new(),
          base_off + 156 + i * div(40, 2)
        )
      end)

    # member: touch_sensors, type: Ev3PduTouchSensor (struct), offset: 196, size: 8
    touch_sensors =
      Enum.map(0..(2 - 1), fn i ->
        HakoPdu.Ev3Msgs.Ev3PduTouchSensorConverter.binary_read_recursive_ev3_pdu_touch_sensor(
          meta,
          binary_data,
          HakoPdu.Ev3Msgs.Ev3PduTouchSensor.new(),
          base_off + 196 + i * div(8, 2)
        )
      end)

    # member: motor_angle, type: uint32 (primitive), offset: 204, size: 12
    motor_angle = read_primitive_array("uint32", binary_part(binary_data, base_off + 204, 12), 3, div(12, 3))

    # member: gyro_degree, type: int32 (primitive), offset: 216, size: 4
    gyro_degree = read_primitive("int32", binary_part(binary_data, base_off + 216, 4))

    # member: gyro_degree_rate, type: int32 (primitive), offset: 220, size: 4
    gyro_degree_rate = read_primitive("int32", binary_part(binary_data, base_off + 220, 4))

    # member: sensor_ultrasonic, type: uint32 (primitive), offset: 224, size: 4
    sensor_ultrasonic = read_primitive("uint32", binary_part(binary_data, base_off + 224, 4))

    # member: gps_lat, type: float64 (primitive), offset: 232, size: 8
    gps_lat = read_primitive("float64", binary_part(binary_data, base_off + 232, 8))

    # member: gps_lon, type: float64 (primitive), offset: 240, size: 8
    gps_lon = read_primitive("float64", binary_part(binary_data, base_off + 240, 8))

    struct(obj, %{

      head: head,

      buttons: buttons,

      color_sensors: color_sensors,

      touch_sensors: touch_sensors,

      motor_angle: motor_angle,

      gyro_degree: gyro_degree,

      gyro_degree_rate: gyro_degree_rate,

      sensor_ultrasonic: sensor_ultrasonic,

      gps_lat: gps_lat,

      gps_lon: gps_lon

    })
  end

  def binary_write_recursive_ev3_pdu_sensor(parent_off, heap_data, allocator, obj) do
    # member: head, type: Ev3PduSensorHeader (struct), offset: 0, size: 152
    {allocator, heap_data} =
      HakoPdu.Ev3Msgs.Ev3PduSensorHeaderConverter.binary_write_recursive_ev3_pdu_sensor_header(
        parent_off + 0,
        heap_data,
        allocator,
        obj.head
      )

    # member: buttons, type: uint8 (primitive), offset: 152, size: 1
    allocator = add_binary(allocator, parent_off + 152, primitive_array_to_bin("uint8", obj.buttons, div(1, 1)))

    # member: color_sensors, type: Ev3PduColorSensor (struct), offset: 156, size: 40
    {allocator, heap_data} =
      (obj.color_sensors || [])
      |> Enum.with_index()
      |> Enum.reduce({allocator, heap_data}, fn {child, i}, {acc_allocator, acc_heap} ->
        HakoPdu.Ev3Msgs.Ev3PduColorSensorConverter.binary_write_recursive_ev3_pdu_color_sensor(
          parent_off + 156 + i * div(40, 2),
          acc_heap,
          acc_allocator,
          child
        )
      end)

    # member: touch_sensors, type: Ev3PduTouchSensor (struct), offset: 196, size: 8
    {allocator, heap_data} =
      (obj.touch_sensors || [])
      |> Enum.with_index()
      |> Enum.reduce({allocator, heap_data}, fn {child, i}, {acc_allocator, acc_heap} ->
        HakoPdu.Ev3Msgs.Ev3PduTouchSensorConverter.binary_write_recursive_ev3_pdu_touch_sensor(
          parent_off + 196 + i * div(8, 2),
          acc_heap,
          acc_allocator,
          child
        )
      end)

    # member: motor_angle, type: uint32 (primitive), offset: 204, size: 12
    allocator = add_binary(allocator, parent_off + 204, primitive_array_to_bin("uint32", obj.motor_angle, div(12, 3)))

    # member: gyro_degree, type: int32 (primitive), offset: 216, size: 4
    allocator = add_binary(allocator, parent_off + 216, primitive_to_bin("int32", obj.gyro_degree, 4))

    # member: gyro_degree_rate, type: int32 (primitive), offset: 220, size: 4
    allocator = add_binary(allocator, parent_off + 220, primitive_to_bin("int32", obj.gyro_degree_rate, 4))

    # member: sensor_ultrasonic, type: uint32 (primitive), offset: 224, size: 4
    allocator = add_binary(allocator, parent_off + 224, primitive_to_bin("uint32", obj.sensor_ultrasonic, 4))

    # member: gps_lat, type: float64 (primitive), offset: 232, size: 8
    allocator = add_binary(allocator, parent_off + 232, primitive_to_bin("float64", obj.gps_lat, 8))

    # member: gps_lon, type: float64 (primitive), offset: 240, size: 8
    allocator = add_binary(allocator, parent_off + 240, primitive_to_bin("float64", obj.gps_lon, 8))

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
