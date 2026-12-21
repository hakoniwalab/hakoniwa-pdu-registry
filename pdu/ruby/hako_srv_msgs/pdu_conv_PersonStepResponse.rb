require_relative 'pdu_type_PersonStepResponse'
require_relative '../geometry_msgs/pdu_type_Transform'
require_relative '../geometry_msgs/pdu_conv_Transform'
require_relative '../geometry_msgs/pdu_type_Twist'
require_relative '../geometry_msgs/pdu_conv_Twist'
require_relative '../sensor_msgs/pdu_type_JointState'
require_relative '../sensor_msgs/pdu_conv_JointState'


module HakoPdu::HakoSrvMsgs::PersonStepResponseConverter
  PDU_META_DATA_SIZE = 24
  PDU_META_DATA_MAGICNO = 0x12345678
  PDU_META_DATA_VERSION = 1

  def self.pdu_to_ruby_person_step_response(binary_data)
    meta = load_pdu_meta(binary_data)
    obj = HakoPdu::HakoSrvMsgs::PersonStepResponse.new
    binary_read_recursive_person_step_response(meta, binary_data.b, obj, meta[:base_off])
    obj
  end

  def self.ruby_to_pdu_person_step_response(obj)
    base_data = ''.b
    heap_data = ''.b
    binary_write_recursive_person_step_response(0, heap_data, base_data, obj)
    fixed_base_size = 296
    raise ArgumentError, 'BaseData exceeds its aligned fixed size' if base_data.bytesize > fixed_base_size
    base_data = base_data.ljust(fixed_base_size, "\x00".b)
    heap_data = heap_data.ljust((heap_data.bytesize + 7) & ~7, "\x00".b)
    heap_off = PDU_META_DATA_SIZE + base_data.bytesize
    total_size = heap_off + heap_data.bytesize
    metadata = [PDU_META_DATA_MAGICNO, PDU_META_DATA_VERSION, PDU_META_DATA_SIZE, heap_off, total_size, 0].pack('V6')
    metadata + base_data + heap_data
  end

  def self.binary_read_recursive_person_step_response(meta, binary_data, obj, base_off)
    # member: step, type: uint64 (primitive), offset: 0, size: 8
    obj.step = read_primitive('uint64', binary_data.byteslice(base_off + 0, 8))

    # member: result_code, type: uint32 (primitive), offset: 8, size: 4
    obj.result_code = read_primitive('uint32', binary_data.byteslice(base_off + 8, 4))

    # member: sim_time_usec, type: uint64 (primitive), offset: 16, size: 8
    obj.sim_time_usec = read_primitive('uint64', binary_data.byteslice(base_off + 16, 8))

    # member: pose, type: geometry_msgs/Transform (struct), offset: 24, size: 56
    obj.pose = HakoPdu::GeometryMsgs::Transform.new
    HakoPdu::GeometryMsgs::TransformConverter.binary_read_recursive_transform(meta, binary_data, obj.pose, base_off + 24)

    # member: twist, type: geometry_msgs/Twist (struct), offset: 80, size: 48
    obj.twist = HakoPdu::GeometryMsgs::Twist.new
    HakoPdu::GeometryMsgs::TwistConverter.binary_read_recursive_twist(meta, binary_data, obj.twist, base_off + 80)

    # member: joints, type: sensor_msgs/JointState (struct), offset: 128, size: 168
    obj.joints = HakoPdu::SensorMsgs::JointState.new
    HakoPdu::SensorMsgs::JointStateConverter.binary_read_recursive_joint_state(meta, binary_data, obj.joints, base_off + 128)

    obj
  end

  def self.binary_write_recursive_person_step_response(parent_off, heap_data, allocator, obj)
    # member: step, type: uint64 (primitive), offset: 0, size: 8
    add_binary(allocator, parent_off + 0, primitive_to_bin('uint64', obj.step, 8))

    # member: result_code, type: uint32 (primitive), offset: 8, size: 4
    add_binary(allocator, parent_off + 8, primitive_to_bin('uint32', obj.result_code, 4))

    # member: sim_time_usec, type: uint64 (primitive), offset: 16, size: 8
    add_binary(allocator, parent_off + 16, primitive_to_bin('uint64', obj.sim_time_usec, 8))

    # member: pose, type: geometry_msgs/Transform (struct), offset: 24, size: 56
    HakoPdu::GeometryMsgs::TransformConverter.binary_write_recursive_transform(parent_off + 24, heap_data, allocator, obj.pose)

    # member: twist, type: geometry_msgs/Twist (struct), offset: 80, size: 48
    HakoPdu::GeometryMsgs::TwistConverter.binary_write_recursive_twist(parent_off + 80, heap_data, allocator, obj.twist)

    # member: joints, type: sensor_msgs/JointState (struct), offset: 128, size: 168
    HakoPdu::SensorMsgs::JointStateConverter.binary_write_recursive_joint_state(parent_off + 128, heap_data, allocator, obj.joints)

    obj
  end

  def self.load_pdu_meta(binary_data)
    bytes = binary_data.b
    raise ArgumentError, 'PDU is too small for metadata' if bytes.bytesize < PDU_META_DATA_SIZE
    magic, version, base_off, heap_off, total_size = bytes.unpack('V5')
    if magic != PDU_META_DATA_MAGICNO || version != PDU_META_DATA_VERSION
      raise ArgumentError, "Invalid PDU metadata: magic=#{magic.to_s(16)}, version=#{version}"
    end
    { magic: magic, version: version, base_off: base_off, heap_off: heap_off, total_size: total_size }
  end

  def self.add_binary(buffer, offset, data)
    data = data.b
    return offset if data.bytesize == 0
    if buffer.bytesize < offset
      buffer << "\x00".b * (offset - buffer.bytesize)
    end
    end_offset = offset + data.bytesize
    if buffer.bytesize < end_offset
      buffer << "\x00".b * (end_offset - buffer.bytesize)
    end
    buffer[offset, data.bytesize] = data
    offset
  end

  def self.read_primitive(type, bytes)
    case type
    when 'bool'
      bytes.unpack1('L<') != 0
    when 'byte', 'char', 'uint8'
      bytes.unpack1('C')
    when 'int8'
      bytes.unpack1('c')
    when 'int16'
      bytes.unpack1('s<')
    when 'uint16'
      bytes.unpack1('S<')
    when 'int32'
      bytes.unpack1('l<')
    when 'uint32'
      bytes.unpack1('L<')
    when 'int64'
      bytes.unpack1('q<')
    when 'uint64'
      bytes.unpack1('Q<')
    when 'float32'
      bytes.unpack1('e')
    when 'float64'
      bytes.unpack1('E')
    when 'string'
      bytes.split("\x00".b, 2).first.force_encoding('UTF-8')
    else
      raise ArgumentError, "Unsupported primitive type: #{type}"
    end
  end

  def self.primitive_to_bin(type, value, size = nil)
    bytes = case type
            when 'bool'
              [value ? 1 : 0].pack('L<')
            when 'byte', 'char', 'uint8'
              [value].pack('C')
            when 'int8'
              [value].pack('c')
            when 'int16'
              [value].pack('s<')
            when 'uint16'
              [value].pack('S<')
            when 'int32'
              [value].pack('l<')
            when 'uint32'
              [value].pack('L<')
            when 'int64'
              [value].pack('q<')
            when 'uint64'
              [value].pack('Q<')
            when 'float32'
              [value].pack('e')
            when 'float64'
              [value].pack('E')
            when 'string'
              value.to_s.b + "\x00".b
            else
              raise ArgumentError, "Unsupported primitive type: #{type}"
            end
    return bytes unless size
    bytes = bytes.byteslice(0, size) if bytes.bytesize > size
    bytes + ("\x00".b * [size - bytes.bytesize, 0].max)
  end

  def self.read_primitive_array(type, bytes, count, element_size)
    count.times.map do |i|
      read_primitive(type, bytes.byteslice(i * element_size, element_size))
    end
  end

  def self.primitive_array_to_bin(type, values, element_size = nil)
    (values || []).map { |value| primitive_to_bin(type, value, element_size) }.join.b
  end
end
