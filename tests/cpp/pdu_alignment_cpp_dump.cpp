#include <filesystem>
#include <fstream>
#include <iostream>

#include "hako_msgs/pdu_cpptype_conv_DroneVisualStateArray.hpp"
#include "hako_srv_msgs/pdu_cpptype_conv_AckEventRequestPacket.hpp"
#include "hako_srv_msgs/pdu_cpptype_conv_ServiceRequestHeader.hpp"
#include "std_msgs/pdu_cpptype_conv_Empty.hpp"
#include "std_msgs/pdu_cpptype_conv_UInt8.hpp"
#include "std_msgs/pdu_cpptype_conv_UInt8MultiArray.hpp"

namespace {

template <typename Cpp, typename C>
bool dump(const std::filesystem::path& directory, const char* name, Cpp& source,
          int (*convert)(Cpp&, C**))
{
    C* base = nullptr;
    const int size = convert(source, &base);
    if (size <= 0 || base == nullptr) {
        std::cerr << "PDU conversion failed: " << name << std::endl;
        return false;
    }
    const auto* top = static_cast<const char*>(hako_get_top_ptr_pdu(base));
    std::ofstream output(directory / (std::string(name) + ".bin"), std::ios::binary);
    if (top != nullptr) {
        output.write(top, size);
    }
    output.close();
    hako_destroy_pdu(base);
    return top != nullptr && output.good();
}

} // namespace

int main(int argc, char** argv)
{
    if (argc != 2) {
        std::cerr << "usage: pdu_alignment_cpp_dump <output_directory>" << std::endl;
        return 1;
    }
    const std::filesystem::path directory(argv[1]);

    HakoCpp_UInt8 octet{};
    octet.data = 171;
    HakoCpp_Empty empty{};
    HakoCpp_ServiceRequestHeader header{};
    header.request_id = 0x10203040;
    header.service_name = "alignment-service";
    header.client_name = "client";
    header.opcode = 3;
    header.status_poll_interval_msec = 100;
    HakoCpp_AckEventRequestPacket packet{};
    packet.header = header;
    packet.body.name = "ready";
    packet.body.event_code = 12;
    packet.body.result_code = 34;

    if (!dump(directory, "uint8", octet, hako_convert_cpp2pdu_UInt8) ||
        !dump(directory, "empty", empty, hako_convert_cpp2pdu_Empty) ||
        !dump(directory, "service_header", header, hako_convert_cpp2pdu_ServiceRequestHeader) ||
        !dump(directory, "service_packet", packet, hako_convert_cpp2pdu_AckEventRequestPacket)) {
        return 1;
    }

    HakoCpp_UInt8MultiArray array{};
    array.layout.data_offset = 5;
    if (!dump(directory, "uint8_array_0", array, hako_convert_cpp2pdu_UInt8MultiArray)) {
        return 1;
    }
    HakoCpp_MultiArrayDimension dimension{};
    dimension.label = "x";
    dimension.size = 2;
    dimension.stride = 2;
    array.layout.dim.push_back(dimension);
    array.data = {17};
    if (!dump(directory, "uint8_array_1", array, hako_convert_cpp2pdu_UInt8MultiArray)) {
        return 1;
    }
    dimension.label = "y";
    dimension.size = 3;
    dimension.stride = 6;
    array.layout.dim.push_back(dimension);
    array.data = {17, 34};
    if (!dump(directory, "uint8_array_2", array, hako_convert_cpp2pdu_UInt8MultiArray)) {
        return 1;
    }
    array.layout.dim.clear();
    array.data = {1, 2, 3, 4, 5, 6, 7, 8};
    if (!dump(directory, "uint8_array_8", array, hako_convert_cpp2pdu_UInt8MultiArray)) {
        return 1;
    }
    array.data.push_back(9);
    if (!dump(directory, "uint8_array_9", array, hako_convert_cpp2pdu_UInt8MultiArray)) {
        return 1;
    }

    HakoCpp_DroneVisualStateArray drones{};
    drones.sequence_id = 42;
    drones.chunk_count = 1;
    if (!dump(directory, "drones_0", drones, hako_convert_cpp2pdu_DroneVisualStateArray)) {
        return 1;
    }
    HakoCpp_DroneVisualState first{};
    first.x = 1.0F;
    first.pwm_duty = {0.25F};
    HakoCpp_DroneVisualState second{};
    second.x = 2.0F;
    second.yaw = -0.5F;
    second.pwm_duty = {0.5F, 0.75F};
    drones.valid_count = 2;
    drones.drones = {first, second};
    return dump(directory, "drones_2", drones, hako_convert_cpp2pdu_DroneVisualStateArray) ? 0 : 1;
}
