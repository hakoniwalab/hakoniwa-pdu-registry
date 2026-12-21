require_relative 'pdu_type_RenderCameraFrameRequest'
require_relative '../geometry_msgs/pdu_type_Pose'
require_relative '../geometry_msgs/pdu_conv_Pose'
require_relative 'pdu_type_RenderObject'
require_relative 'pdu_conv_RenderObject'


module HakoPdu::HakoSrvMsgs::RenderCameraFrameRequestConverter
  PDU_META_DATA_SIZE = 24
  PDU_META_DATA_MAGICNO = 0x12345678
  PDU_META_DATA_VERSION = 1

  def self.pdu_to_ruby_render_camera_frame_request(binary_data)
    meta = load_pdu_meta(binary_data)
    obj = HakoPdu::HakoSrvMsgs::RenderCameraFrameRequest.new
    binary_read_recursive_render_camera_frame_request(meta, binary_data.b, obj, meta[:base_off])
    obj
  end

  def self.ruby_to_pdu_render_camera_frame_request(obj)
    base_data = ''.b
    heap_data = ''.b
    binary_write_recursive_render_camera_frame_request(0, heap_data, base_data, obj)
    fixed_base_size = 208
    raise ArgumentError, 'BaseData exceeds its aligned fixed size' if base_data.bytesize > fixed_base_size
    base_data = base_data.ljust(fixed_base_size, "\x00".b)
    heap_data = heap_data.ljust((heap_data.bytesize + 7) & ~7, "\x00".b)
    heap_off = PDU_META_DATA_SIZE + base_data.bytesize
    total_size = heap_off + heap_data.bytesize
    metadata = [PDU_META_DATA_MAGICNO, PDU_META_DATA_VERSION, PDU_META_DATA_SIZE, heap_off, total_size, 0].pack('V6')
    metadata + base_data + heap_data
  end

  def self.binary_read_recursive_render_camera_frame_request(meta, binary_data, obj, base_off)
    # member: camera_name, type: string (primitive), offset: 0, size: 128
    obj.camera_name = read_primitive('string', binary_data.byteslice(base_off + 0, 128))

    # member: sim_time_usec, type: uint64 (primitive), offset: 128, size: 8
    obj.sim_time_usec = read_primitive('uint64', binary_data.byteslice(base_off + 128, 8))

    # member: camera_pose, type: geometry_msgs/Pose (struct), offset: 136, size: 56
    obj.camera_pose = HakoPdu::GeometryMsgs::Pose.new
    HakoPdu::GeometryMsgs::PoseConverter.binary_read_recursive_pose(meta, binary_data, obj.camera_pose, base_off + 136)

    # member: outputs, type: uint8 (primitive), offset: 192, size: 1
    obj.outputs = read_primitive('uint8', binary_data.byteslice(base_off + 192, 1))

    # member: objects, type: RenderObject (struct), offset: 196, size: 312
    array_size = read_primitive('int32', binary_data.byteslice(base_off + 196, 4))
    offset_from_heap = read_primitive('int32', binary_data.byteslice(base_off + 196 + 4, 4))
    obj.objects = []
    array_size.times do |i|
      child = HakoPdu::HakoSrvMsgs::RenderObject.new
      HakoPdu::HakoSrvMsgs::RenderObjectConverter.binary_read_recursive_render_object(meta, binary_data, child, meta[:heap_off] + offset_from_heap + i * 312)
      obj.objects << child
    end

    obj
  end

  def self.binary_write_recursive_render_camera_frame_request(parent_off, heap_data, allocator, obj)
    # member: camera_name, type: string (primitive), offset: 0, size: 128
    add_binary(allocator, parent_off + 0, primitive_to_bin('string', obj.camera_name, 128))

    # member: sim_time_usec, type: uint64 (primitive), offset: 128, size: 8
    add_binary(allocator, parent_off + 128, primitive_to_bin('uint64', obj.sim_time_usec, 8))

    # member: camera_pose, type: geometry_msgs/Pose (struct), offset: 136, size: 56
    HakoPdu::GeometryMsgs::PoseConverter.binary_write_recursive_pose(parent_off + 136, heap_data, allocator, obj.camera_pose)

    # member: outputs, type: uint8 (primitive), offset: 192, size: 1
    add_binary(allocator, parent_off + 192, primitive_to_bin('uint8', obj.outputs, 1))

    # member: objects, type: RenderObject (struct), offset: 196, size: 312
    offset_from_heap = heap_data.bytesize
    values = obj.objects || []
    add_binary(allocator, parent_off + 196, [values.length, offset_from_heap].pack('l<l<'))
    add_binary(heap_data, offset_from_heap, "\x00".b * (values.length * 312))
    values.each_with_index do |child, i|
      HakoPdu::HakoSrvMsgs::RenderObjectConverter.binary_write_recursive_render_object(offset_from_heap + i * 312, heap_data, heap_data, child)
    end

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
