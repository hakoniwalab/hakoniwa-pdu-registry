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
#include "geometry_msgs/pdu_conv_Pose.hpp"

namespace hako::godot_pdu::hako_srv_msgs {

inline void binary_read_recursive_RenderObject(
    const hako::godot_runtime::PduMetaData &meta,
    const godot::PackedByteArray &binary_data,
    godot::Dictionary &obj,
    int32_t base_off)
{
    obj["name"] = hako::godot_runtime::read_string(
        binary_data, base_off + 0, 128);
    obj["model"] = hako::godot_runtime::read_string(
        binary_data, base_off + 128, 128);
    {
        godot::Dictionary child;
        hako::godot_pdu::geometry_msgs::binary_read_recursive_Pose(
            meta, binary_data, child, base_off + 256);
        obj["pose"] = child;
    }
}

inline godot::Dictionary pdu_to_godot_RenderObject(const godot::PackedByteArray &binary_data)
{
    godot::Dictionary obj;
    hako::godot_runtime::PduMetaData meta;
    if (!hako::godot_runtime::PduMetaData::parse(binary_data, meta)) {
        return obj;
    }
    binary_read_recursive_RenderObject(meta, binary_data, obj, hako::godot_runtime::PduMetaData::PDU_META_DATA_SIZE);
    return obj;
}

inline void binary_write_recursive_RenderObject(
    int32_t parent_off,
    hako::godot_runtime::BinaryWriterContainer &writer,
    hako::godot_runtime::DynamicAllocator &allocator,
    const godot::Dictionary &obj)
{
    allocator.ensure_size(parent_off + 312);
    if (obj.has("name")) {
        allocator.add(
            hako::godot_runtime::get_binary_for_string(
                hako::godot_runtime::variant_to_string(obj["name"]), 128),
            parent_off + 0);
    }
    if (obj.has("model")) {
        allocator.add(
            hako::godot_runtime::get_binary_for_string(
                hako::godot_runtime::variant_to_string(obj["model"]), 128),
            parent_off + 128);
    }
    if (obj.has("pose")) {
        hako::godot_pdu::geometry_msgs::binary_write_recursive_Pose(
            parent_off + 256,
            writer,
            allocator,
            hako::godot_runtime::variant_to_dictionary(obj["pose"]));
    }
}

inline godot::PackedByteArray godot_to_pdu_RenderObject(const godot::Dictionary &obj)
{
    hako::godot_runtime::DynamicAllocator base_allocator;
    hako::godot_runtime::BinaryWriterContainer writer;
    binary_write_recursive_RenderObject(0, writer, base_allocator, obj);
    return hako::godot_runtime::build_pdu(base_allocator, writer, 312);
}

} // namespace hako::godot_pdu::hako_srv_msgs
