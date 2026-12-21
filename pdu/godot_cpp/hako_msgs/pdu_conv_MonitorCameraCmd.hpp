#pragma once

#include <algorithm>

#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_int64_array.hpp>

#include "godot_cpp_runtime/PduRuntime.hpp"
#include "hako_msgs/pdu_conv_HakoCmdHeader.hpp"

namespace hako::godot_pdu::hako_msgs {

inline void binary_read_recursive_MonitorCameraCmd(
    const hako::godot_runtime::PduMetaData &meta,
    const godot::PackedByteArray &binary_data,
    godot::Dictionary &obj,
    int32_t base_off)
{
    {
        godot::Dictionary child;
        hako::godot_pdu::hako_msgs::binary_read_recursive_HakoCmdHeader(
            meta, binary_data, child, base_off + 0);
        obj["header"] = child;
    }
    obj["request_id"] = hako::godot_runtime::read_int32(
        binary_data, base_off + 12);
    obj["encode_type"] = hako::godot_runtime::read_int32(
        binary_data, base_off + 16);
    obj["request_type"] = hako::godot_runtime::read_int32(
        binary_data, base_off + 20);
}

inline godot::Dictionary pdu_to_godot_MonitorCameraCmd(const godot::PackedByteArray &binary_data)
{
    godot::Dictionary obj;
    hako::godot_runtime::PduMetaData meta;
    if (!hako::godot_runtime::PduMetaData::parse(binary_data, meta)) {
        return obj;
    }
    binary_read_recursive_MonitorCameraCmd(meta, binary_data, obj, hako::godot_runtime::PduMetaData::PDU_META_DATA_SIZE);
    return obj;
}

inline void binary_write_recursive_MonitorCameraCmd(
    int32_t parent_off,
    hako::godot_runtime::BinaryWriterContainer &writer,
    hako::godot_runtime::DynamicAllocator &allocator,
    const godot::Dictionary &obj)
{
    allocator.ensure_size(parent_off + 24);
    if (obj.has("header")) {
        hako::godot_pdu::hako_msgs::binary_write_recursive_HakoCmdHeader(
            parent_off + 0,
            writer,
            allocator,
            hako::godot_runtime::variant_to_dictionary(obj["header"]));
    }
    if (obj.has("request_id")) {
        allocator.add(
            hako::godot_runtime::get_binary_for_int32(
                hako::godot_runtime::variant_to_int32(obj["request_id"])),
            parent_off + 12);
    }
    if (obj.has("encode_type")) {
        allocator.add(
            hako::godot_runtime::get_binary_for_int32(
                hako::godot_runtime::variant_to_int32(obj["encode_type"])),
            parent_off + 16);
    }
    if (obj.has("request_type")) {
        allocator.add(
            hako::godot_runtime::get_binary_for_int32(
                hako::godot_runtime::variant_to_int32(obj["request_type"])),
            parent_off + 20);
    }
}

inline godot::PackedByteArray godot_to_pdu_MonitorCameraCmd(const godot::Dictionary &obj)
{
    hako::godot_runtime::DynamicAllocator base_allocator;
    hako::godot_runtime::BinaryWriterContainer writer;
    binary_write_recursive_MonitorCameraCmd(0, writer, base_allocator, obj);
    return hako::godot_runtime::build_pdu(base_allocator, writer, 24);
}

} // namespace hako::godot_pdu::hako_msgs
